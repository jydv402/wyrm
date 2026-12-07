import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';
import 'package:wyrm/data/remote/remote_endpoint_store.dart';
import 'package:wyrm/data/remote/remote_snapshot.dart';
import 'package:wyrm/data/remote/remote_transport.dart';
import 'package:wyrm/features/calendar/calendar_state.dart';
import 'package:wyrm/features/display/display_state.dart';
import 'package:wyrm/features/habits/habits_state.dart';
import 'package:wyrm/features/reminder/active_alarm_provider.dart';
import 'package:wyrm/features/reminder/reminders_notifier.dart';
import 'package:wyrm/features/tasks/tasks_state.dart';
import 'package:wyrm/services/ports/network_status_repository.dart';

/// Shared desk mirror for the running remote app. The composition root
/// overrides this with one instance so every repository and the socket agree.
final remoteDeskStoreProvider = Provider<RemoteDeskStore>((ref) {
  throw UnimplementedError(
    'remoteDeskStoreProvider must be overridden by the remote composition root.',
  );
});

/// State of the remote's link to the desk.
class RemoteConnectionState {
  /// Socket lifecycle.
  final RemoteLinkStatus status;

  /// Desk origin currently targeted, if one has been chosen.
  final Uri? endpoint;

  /// Desk-reported server URL.
  final String? serverUrl;

  /// Desk-reported LAN IP address.
  final String? ipAddress;

  /// Latest file-sharing metadata reported by the desk.
  final RemoteSharingSnapshot sharing;

  /// Latest ping round-trip time in milliseconds.
  final int? latencyMs;

  /// Last connection error, if any.
  final String? error;

  /// Whether at least one full snapshot has been applied.
  final bool hasSnapshot;

  /// How many snapshots have been received this session.
  final int snapshotsReceived;

  /// Creates a [RemoteConnectionState].
  const RemoteConnectionState({
    this.status = RemoteLinkStatus.idle,
    this.endpoint,
    this.serverUrl,
    this.ipAddress,
    this.latencyMs,
    this.error,
    this.hasSnapshot = false,
    this.snapshotsReceived = 0,
    this.sharing = RemoteSharingSnapshot.empty,
  });

  /// Whether the socket is open and the desk state is hydrated.
  bool get isReady => status == RemoteLinkStatus.connected && hasSnapshot;

  /// Returns a copy with the given overrides.
  RemoteConnectionState copyWith({
    RemoteLinkStatus? status,
    Uri? endpoint,
    String? serverUrl,
    String? ipAddress,
    int? latencyMs,
    String? error,
    bool clearError = false,
    bool clearLatency = false,
    bool? hasSnapshot,
    int? snapshotsReceived,
    RemoteSharingSnapshot? sharing,
  }) {
    return RemoteConnectionState(
      status: status ?? this.status,
      endpoint: endpoint ?? this.endpoint,
      serverUrl: serverUrl ?? this.serverUrl,
      ipAddress: ipAddress ?? this.ipAddress,
      latencyMs: clearLatency ? null : (latencyMs ?? this.latencyMs),
      error: clearError ? null : (error ?? this.error),
      hasSnapshot: hasSnapshot ?? this.hasSnapshot,
      snapshotsReceived: snapshotsReceived ?? this.snapshotsReceived,
      sharing: sharing ?? this.sharing,
    );
  }
}

/// Owns the WebSocket link, pushes snapshots into the shared store and every
/// desk-backed provider, and exposes connect/reconnect actions.
class RemoteConnectionNotifier extends Notifier<RemoteConnectionState> {
  RemoteTransport? _transport;

  RemoteDeskStore get _store => ref.read(remoteDeskStoreProvider);

  @override
  RemoteConnectionState build() {
    final store = _store;
    ref.onDispose(() {
      store.bindCommandSink(null);
      unawaited(_transport?.close());
      _transport = null;
    });
    unawaited(_bootstrap(store));
    return const RemoteConnectionState();
  }

  Future<void> _bootstrap(RemoteDeskStore store) async {
    final endpoint = await loadRemoteEndpoint();
    if (!ref.mounted) return;
    if (endpoint == null) {
      state = state.copyWith(status: RemoteLinkStatus.idle);
      return;
    }
    await _start(store, endpoint);
  }

  /// Connects (or reconnects) to [address], which may be `host`, `host:port`,
  /// or a full `http(s)://host:port` URL.
  Future<void> connectTo(String address) async {
    final endpoint = _parseEndpoint(address);
    if (endpoint == null) {
      state = state.copyWith(
        status: RemoteLinkStatus.disconnected,
        error: 'Enter the desk address, for example 192.168.1.50:8080.',
      );
      return;
    }
    await saveRemoteEndpoint(endpoint);
    if (!ref.mounted) return;
    await _start(_store, endpoint);
  }

  /// Retries the current endpoint.
  Future<void> retry() async {
    final endpoint = state.endpoint ?? await loadRemoteEndpoint();
    if (endpoint == null || !ref.mounted) return;
    await _start(_store, endpoint);
  }

  /// Closes the socket without forgetting the saved endpoint.
  Future<void> disconnect() async {
    final transport = _transport;
    _transport = null;
    _store.bindCommandSink(null);
    state = state.copyWith(
      status: RemoteLinkStatus.idle,
      clearError: true,
      clearLatency: true,
    );
    await transport?.close();
  }

  Future<void> _start(RemoteDeskStore store, Uri endpoint) async {
    final previous = _transport;
    _transport = null;
    store.bindCommandSink(null);
    await previous?.close();
    if (!ref.mounted) return;

    final transport = RemoteTransport(
      endpoint: endpoint,
      onSnapshot: _handleSnapshot,
      onStatus: _handleStatus,
      onLatency: _handleLatency,
    );
    _transport = transport;
    store.bindCommandSink(transport.send);
    state = state.copyWith(
      status: RemoteLinkStatus.connecting,
      endpoint: endpoint,
      clearError: true,
      clearLatency: true,
    );
    await transport.connect();
  }

  void _handleSnapshot(RemoteSnapshot snapshot) {
    if (!ref.mounted) return;
    final store = _store;
    final previousUrl = state.serverUrl;
    store.apply(snapshot);
    _applyToProviders(snapshot, store);
    state = state.copyWith(
      hasSnapshot: true,
      serverUrl: store.serverUrl,
      ipAddress: store.ipAddress,
      sharing: store.sharing,
      snapshotsReceived: state.snapshotsReceived + 1,
      clearError: true,
    );
    if (store.serverUrl != null && store.serverUrl != previousUrl) {
      // The settings page reads this one-shot provider; refresh it now that the
      // desk has told us its address.
      ref.invalidate(networkStatusProvider);
    }
  }

  void _applyToProviders(RemoteSnapshot snapshot, RemoteDeskStore store) {
    if (snapshot.layout != null) {
      ref.read(cardLayoutProvider.notifier).applyRemote(store.layout);
    }
    if (snapshot.settings != null) {
      ref.read(appSettingsProvider.notifier).applyRemote(store.settings);
    }
    if (snapshot.tasks != null) {
      ref.read(tasksProvider.notifier).applyRemote(store.tasks);
    }
    if (snapshot.habits != null) {
      ref.read(habitsProvider.notifier).applyRemote(store.habits);
    }
    if (snapshot.reminders != null) {
      ref
          .read(remindersProvider.notifier)
          .applyRemote(
            store.reminders,
            permissions: snapshot.reminderPermissions,
          );
    }
    if (snapshot.brightness != null) {
      ref.read(displayProvider.notifier).applyRemote(store.brightness);
    }
    if (snapshot.hasActiveAlarm) {
      ref.read(activeAlarmProvider.notifier).applyRemote(store.activeAlarm);
    }
    final calendar = snapshot.calendar;
    if (calendar != null) {
      ref
          .read(calendarProvider.notifier)
          .applyRemote(
            milestones: calendar.milestones,
            selectedDate: calendar.selectedDate,
            viewMonth: calendar.viewMonth,
          );
    }
  }

  void _handleStatus(RemoteLinkStatus status, {String? error}) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: status,
      error: error,
      clearError: error == null,
    );
  }

  void _handleLatency(int latencyMs) {
    if (!ref.mounted) return;
    state = state.copyWith(latencyMs: latencyMs);
  }

  static Uri? _parseEndpoint(String address) {
    var value = address.trim();
    if (value.isEmpty) return null;
    if (!value.contains('://')) value = 'http://$value';
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    final scheme = uri.scheme == 'https' ? 'https' : 'http';
    return Uri(
      scheme: scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : 8080,
    );
  }
}

/// Riverpod provider exposing the remote's link state and actions.
final remoteConnectionProvider =
    NotifierProvider<RemoteConnectionNotifier, RemoteConnectionState>(
      RemoteConnectionNotifier.new,
    );
