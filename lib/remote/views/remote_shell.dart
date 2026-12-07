import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/remote/views/remote_calendar_view.dart';
import 'package:wyrm/remote/views/remote_deck_view.dart';
import 'package:wyrm/remote/views/remote_habits_view.dart';
import 'package:wyrm/remote/views/remote_reminders_view.dart';
import 'package:wyrm/remote/views/remote_sharing_view.dart';
import 'package:wyrm/remote/views/remote_tasks_view.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/theme/theme.dart';

/// Connected remote experience: the channel tabs and a status header.
class RemoteShell extends StatefulWidget {
  /// Creates a [RemoteShell].
  const RemoteShell({super.key});

  @override
  State<RemoteShell> createState() => _RemoteShellState();
}

class _RemoteShellState extends State<RemoteShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const _RemoteAppBar(),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _index,
          children: const [
            RemoteDeckView(),
            RemoteTasksView(),
            RemoteHabitsView(),
            RemoteCalendarView(),
            RemoteRemindersView(),
            RemoteSharingView(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        backgroundColor: AppColors.surface,
        indicatorColor: AppColors.glacier.fill,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Deck',
          ),
          NavigationDestination(
            icon: Icon(Icons.check_box_outlined),
            label: 'Tasks',
          ),
          NavigationDestination(icon: Icon(Icons.eco_rounded), label: 'Habits'),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.notifications_active_rounded),
            label: 'Reminders',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_shared_rounded),
            label: 'Sharing',
          ),
        ],
      ),
    );
  }
}

class _RemoteAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const _RemoteAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.watch(remoteConnectionProvider);
    return AppBar(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      titleSpacing: 16,
      title: Row(
        spacing: 10.0,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.tealAccent,
              shape: BoxShape.circle,
            ),
          ),
          const Text(
            'WYRM REMOTE',
            style: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            connection.latencyMs == null
                ? 'LIVE'
                : 'LIVE • ${connection.latencyMs}ms',
            style: const TextStyle(
              fontSize: 11.0,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Settings',
          onPressed: () => context.push<void>(AppRoutes.settings),
          icon: const Icon(Icons.settings_rounded),
        ),
        PopupMenuButton<String>(
          tooltip: 'Connection',
          onSelected: (value) {
            if (value == 'disconnect') {
              ref.read(remoteConnectionProvider.notifier).disconnect();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              enabled: false,
              child: Text(
                connection.serverUrl ?? 'Desk connected',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
            const PopupMenuItem(value: 'disconnect', child: Text('Disconnect')),
          ],
        ),
      ],
    );
  }
}
