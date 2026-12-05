import 'package:go_router/go_router.dart';
import 'package:wyrm/core/notifications/reminder_model.dart';
import 'package:wyrm/features/calendar/milestone_editor_screen.dart';
import 'package:wyrm/features/habits/habit_editor_screen.dart';
import 'package:wyrm/features/habits/habit_model.dart';
import 'package:wyrm/features/reminder/reminder_editor_screen.dart';
import 'package:wyrm/features/tasks/task_editor_screen.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/routing/route_transitions.dart';

/// Editor routes shared by the desk and remote routers.
///
/// Kept separate from [AppRoutes] so cards import only the path constants and
/// never the editor screens (which reach the persistence layer).
List<RouteBase> editorRoutes() {
  return [
    GoRoute(
      path: AppRoutes.taskEditor,
      name: 'taskEditor',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: const TaskEditorScreen(),
        transitionsBuilder: fadePageTransition,
      ),
    ),
    GoRoute(
      path: AppRoutes.habitEditor,
      name: 'habitEditor',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: HabitEditorScreen(habitToEdit: state.extra as HabitItem?),
        transitionsBuilder: fadePageTransition,
      ),
    ),
    GoRoute(
      path: AppRoutes.milestoneEditor,
      name: 'milestoneEditor',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: MilestoneEditorScreen(initialDate: state.extra as DateTime?),
        transitionsBuilder: fadePageTransition,
      ),
    ),
    GoRoute(
      path: AppRoutes.reminderEditor,
      name: 'reminderEditor',
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: ReminderEditorScreen(
          reminderToEdit: state.extra as ReminderItem?,
          reminderId: state.uri.queryParameters['id'],
        ),
        transitionsBuilder: fadePageTransition,
      ),
    ),
  ];
}
