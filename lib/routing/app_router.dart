import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/features/home/homepage.dart';
import 'package:wyrm/features/settings/settings_page.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/routing/editor_routes.dart';
import 'package:wyrm/routing/route_transitions.dart';
import 'package:wyrm/theme/theme.dart';

export 'package:wyrm/routing/app_routes.dart';

/// Singleton GoRouter provider for Wyrm Desk.
final routerProvider = Provider<GoRouter>((ref) {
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
        name: 'home',
        pageBuilder: (context, state) => CustomTransitionPage<void>(
          key: state.pageKey,
          child: const HomePage(),
          transitionsBuilder: fadePageTransition,
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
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
