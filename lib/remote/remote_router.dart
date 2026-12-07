import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/features/settings/settings_page.dart';
import 'package:wyrm/remote/remote_gate.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/routing/editor_routes.dart';
import 'package:wyrm/routing/route_transitions.dart';
import 'package:wyrm/theme/theme.dart';

/// Router for the remote app: the connection gate, the shared settings page and
/// the same create/edit screens the desk uses.
final remoteRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Text(
          'Page not found: ${state.uri}',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'remoteHome',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const RemoteGate(),
          transitionsBuilder: fadePageTransition,
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'remoteSettings',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const SettingsPage(),
          transitionsBuilder: fadePageTransition,
        ),
      ),
      ...editorRoutes(),
    ],
  );
});
