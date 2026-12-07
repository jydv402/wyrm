import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:wyrm/data/remote/remote_sharing_client.dart';
import 'package:wyrm/features/sharing/sharing_entry.dart';
import 'package:wyrm/remote/remote_connection.dart';

/// A file chosen on the remote, ready to upload to the desk.
class RemoteUploadFile {
  /// Base name sent to the desk.
  final String name;

  /// Raw file contents.
  final Uint8List bytes;

  /// Creates a [RemoteUploadFile].
  const RemoteUploadFile({required this.name, required this.bytes});
}

/// State of the remote's authenticated file browser.
class RemoteSharingState {
  /// Bearer token for the desk's sharing endpoints, or `''` when locked.
  final String token;

  /// Folder currently listed, relative to the desk's sharing root.
  final String currentPath;

  /// Entries in [currentPath].
  final List<SharedFileEntry> entries;

  /// Sum of every file size in [currentPath].
  final int totalBytes;

  /// Whether a request is in flight.
  final bool isLoading;

  /// Last failure, safe to show on screen.
  final String? error;

  /// Field the desk sorted by.
  final String sortBy;

  /// Whether the desk sorted ascending.
  final bool sortAscending;

  /// Creates a [RemoteSharingState].
  const RemoteSharingState({
    this.token = '',
    this.currentPath = '',
    this.entries = const <SharedFileEntry>[],
    this.totalBytes = 0,
    this.isLoading = false,
    this.error,
    this.sortBy = 'name',
    this.sortAscending = true,
  });

  /// Whether a sharing session is open.
  bool get isUnlocked => token.isNotEmpty;

  /// Returns a copy with the given overrides.
  RemoteSharingState copyWith({
    String? token,
    String? currentPath,
    List<SharedFileEntry>? entries,
    int? totalBytes,
    bool? isLoading,
    String? error,
    bool clearError = false,
    String? sortBy,
    bool? sortAscending,
  }) {
    return RemoteSharingState(
      token: token ?? this.token,
      currentPath: currentPath ?? this.currentPath,
      entries: entries ?? this.entries,
      totalBytes: totalBytes ?? this.totalBytes,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      sortBy: sortBy ?? this.sortBy,
      sortAscending: sortAscending ?? this.sortAscending,
    );
  }
}

/// Drives the remote's file browser against the desk's sharing endpoints.
///
/// The token is kept in memory only: leaving the app or reloading the page
/// requires the sharing password again, matching the legacy web remote.
class RemoteSharingNotifier extends Notifier<RemoteSharingState> {
  final http.Client _http = http.Client();
  RemoteSharingClient? _client;
  Uri? _clientEndpoint;
  int _seenRevision = -1;

  @override
  RemoteSharingState build() {
    ref.onDispose(_http.close);
    ref.listen<RemoteConnectionState>(remoteConnectionProvider, (_, next) {
      if (!next.isReady) return;
      final revision = ref.read(remoteDeskStoreProvider).sharing.revision;
      if (revision == _seenRevision) return;
      _seenRevision = revision;
      if (state.token.isNotEmpty) unawaited(refresh());
    });
    return const RemoteSharingState();
  }

  /// Exchanges [password] for a session and lists the sharing root.
  Future<bool> authenticate(String password) async {
    final client = _resolveClient();
    if (client == null) {
      state = state.copyWith(error: 'Connect to the desk first.');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final session = await client.authenticate(password.trim());
      state = RemoteSharingState(token: session.token);
      _seenRevision = -1;
      await refresh();
      return state.isUnlocked && state.error == null;
    } on RemoteSharingException catch (failure) {
      state = state.copyWith(isLoading: false, error: failure.message);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Could not reach the desk server.',
      );
      return false;
    }
  }

  /// Re-fetches the current folder.
  Future<void> refresh() async {
    final token = state.token;
    if (token.isEmpty) return;
    final client = _resolveClient();
    if (client == null) {
      state = state.copyWith(
        isLoading: false,
        error: 'Connect to the desk first.',
      );
      return;
    }
    state = state.copyWith(isLoading: true);
    try {
      final page = await client.list(
        token: token,
        path: state.currentPath,
        sort: state.sortBy,
        ascending: state.sortAscending,
      );
      state = state.copyWith(
        currentPath: page.path,
        entries: page.entries,
        totalBytes: page.totalBytes,
        isLoading: false,
        clearError: true,
      );
    } on RemoteSharingException catch (failure) {
      _handleFailure(failure);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Network error loading shared files.',
      );
    }
  }

  /// Opens [path] (relative to the sharing root) and lists it.
  Future<void> openDirectory(String path) async {
    state = state.copyWith(
      currentPath: path,
      entries: const <SharedFileEntry>[],
      totalBytes: 0,
      clearError: true,
    );
    await refresh();
  }

  /// Navigates to the parent folder.
  Future<void> goUp() async {
    final path = state.currentPath;
    if (path.isEmpty) return;
    final index = path.lastIndexOf('/');
    await openDirectory(index <= 0 ? '' : path.substring(0, index));
  }

  /// Changes the desk-side sort and reloads.
  Future<void> setSort(String field) async {
    final ascending = state.sortBy == field ? !state.sortAscending : true;
    state = state.copyWith(sortBy: field, sortAscending: ascending);
    await refresh();
  }

  /// Creates [name] inside the current folder.
  Future<bool> createFolder(String name) async {
    return _mutate(
      (client, token) => client.createFolder(
        token: token,
        path: state.currentPath,
        name: name,
      ),
    );
  }

  /// Renames [path] to [newName].
  Future<bool> rename(String path, String newName) async {
    return _mutate(
      (client, token) =>
          client.rename(token: token, path: path, newName: newName),
    );
  }

  /// Moves [path] into [targetDir].
  Future<bool> move(String path, String targetDir) async {
    return _mutate(
      (client, token) =>
          client.move(token: token, path: path, targetDir: targetDir),
    );
  }

  /// Permanently deletes [path].
  Future<bool> delete(String path) async {
    return _mutate((client, token) => client.delete(token: token, path: path));
  }

  /// Uploads every file into the current folder.
  Future<bool> uploadFiles(List<RemoteUploadFile> files) async {
    if (files.isEmpty) return true;
    return _mutate((client, token) async {
      for (final file in files) {
        await client.upload(
          token: token,
          path: state.currentPath,
          name: file.name,
          bytes: file.bytes,
        );
      }
    });
  }

  /// Forgets the session token and every listing.
  void lock() {
    state = const RemoteSharingState();
    _seenRevision = -1;
  }

  Future<bool> _mutate(
    Future<void> Function(RemoteSharingClient client, String token) action,
  ) async {
    final token = state.token;
    if (token.isEmpty) return false;
    final client = _resolveClient();
    if (client == null) {
      state = state.copyWith(error: 'Connect to the desk first.');
      return false;
    }
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await action(client, token);
      await refresh();
      return state.error == null;
    } on RemoteSharingException catch (failure) {
      _handleFailure(failure);
      return false;
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Network error communicating with the desk.',
      );
      return false;
    }
  }

  void _handleFailure(RemoteSharingException failure) {
    if (failure.unauthorized) {
      state = const RemoteSharingState(
        error: 'Session expired or the password changed on the tablet.',
      );
      return;
    }
    state = state.copyWith(isLoading: false, error: failure.message);
  }

  RemoteSharingClient? _resolveClient() {
    final endpoint = ref.read(remoteConnectionProvider).endpoint;
    if (endpoint == null) return null;
    if (_client == null || _clientEndpoint != endpoint) {
      _client = RemoteSharingClient(endpoint: endpoint, httpClient: _http);
      _clientEndpoint = endpoint;
    }
    return _client;
  }
}

/// Riverpod provider exposing the remote's file browser.
final remoteSharingProvider =
    NotifierProvider<RemoteSharingNotifier, RemoteSharingState>(
      RemoteSharingNotifier.new,
    );
