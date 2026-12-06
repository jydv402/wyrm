import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/data/remote/remote_transport.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/theme/theme.dart';

/// Blocks the remote UI until a desk snapshot has arrived, and collects the
/// desk address on native builds. The browser remote is served by the desk, so
/// it connects to its own origin automatically.
class RemoteGate extends ConsumerStatefulWidget {
  /// Creates a [RemoteGate].
  const RemoteGate({super.key});

  @override
  ConsumerState<RemoteGate> createState() => _RemoteGateState();
}

class _RemoteGateState extends ConsumerState<RemoteGate> {
  final TextEditingController _address = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<RemoteConnectionState>(remoteConnectionProvider, (_, next) {
      if (_address.text.isEmpty && next.endpoint != null) {
        _address.text = _format(next.endpoint!);
      }
    });

    final connection = ref.watch(remoteConnectionProvider);
    if (connection.isReady) {
      return _ConnectedView(connection: connection);
    }
    return _ConnectView(
      connection: connection,
      controller: _address,
      onConnect: (value) =>
          ref.read(remoteConnectionProvider.notifier).connectTo(value),
      onRetry: () => ref.read(remoteConnectionProvider.notifier).retry(),
    );
  }

  static String _format(Uri endpoint) {
    final defaultPort =
        (endpoint.scheme == 'https' && endpoint.port == 443) ||
        (endpoint.scheme == 'http' && endpoint.port == 80);
    return defaultPort ? endpoint.host : '${endpoint.host}:${endpoint.port}';
  }
}

class _ConnectView extends StatelessWidget {
  const _ConnectView({
    required this.connection,
    required this.controller,
    required this.onConnect,
    required this.onRetry,
  });

  final RemoteConnectionState connection;
  final TextEditingController controller;
  final ValueChanged<String> onConnect;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final connecting = connection.status == RemoteLinkStatus.connecting;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_tethering_rounded,
                    size: 48,
                    color: AppColors.tealFill,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Connect to your desk',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    kIsWeb
                        ? 'Looking for the tablet that served this page.'
                        : 'Enter the address shown on the tablet.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  if (!kIsWeb) ...[
                    const SizedBox(height: 24),
                    TextField(
                      controller: controller,
                      keyboardType: TextInputType.url,
                      textInputAction: TextInputAction.go,
                      enabled: !connecting,
                      onSubmitted: onConnect,
                      decoration: const InputDecoration(
                        labelText: 'Desk address',
                        hintText: '192.168.1.50:8080',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: connecting
                          ? null
                          : () => onConnect(controller.text),
                      icon: const Icon(Icons.link_rounded),
                      label: Text(connecting ? 'Connecting…' : 'Connect'),
                    ),
                  ] else if (connecting) ...[
                    const SizedBox(height: 24),
                    const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                    ),
                  ],
                  if (connection.error != null) ...[
                    const SizedBox(height: 18),
                    Text(
                      connection.error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.accentRed,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: onRetry,
                      child: const Text('Try again'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConnectedView extends ConsumerWidget {
  const _ConnectedView({required this.connection});

  final RemoteConnectionState connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address =
        connection.serverUrl ?? connection.endpoint?.toString() ?? 'your desk';
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                size: 48,
                color: AppColors.tealFill,
              ),
              const SizedBox(height: 16),
              Text(
                'Connected',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: AppColors.textPrimary),
              ),
              const SizedBox(height: 6),
              Text(
                address,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              if (connection.latencyMs != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${connection.latencyMs} ms',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () =>
                    ref.read(remoteConnectionProvider.notifier).disconnect(),
                child: const Text('Disconnect'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
