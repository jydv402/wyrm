import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/features/reminder/widgets/alarm_ring_overlay.dart';
import 'package:wyrm/remote/remote_router.dart';
import 'package:wyrm/theme/theme.dart';

/// Root widget of the WYRM Remote app, which drives a nearby desk over the LAN.
class RemoteApp extends ConsumerWidget {
  /// Creates a [RemoteApp].
  const RemoteApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(remoteRouterProvider);
    final settings = ref.watch(appSettingsProvider);

    return MaterialApp.router(
      title: 'WYRM Remote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: mediaQuery.textScaler.clamp(
              minScaleFactor: settings.minTextScaleFactor,
              maxScaleFactor: settings.maxTextScaleFactor,
            ),
          ),
          child: AlarmRingOverlayHost(child: child),
        );
      },
    );
  }
}
