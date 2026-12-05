/// App-wide typed route names and paths shared by the desk and remote routers.
///
/// This file is intentionally import-free so widgets can reference a route
/// without pulling the router (and, transitively, the desk-only server graph)
/// into the web remote build.
abstract final class AppRoutes {
  /// Ambient dashboard home / deck.
  static const home = '/';

  /// Full-screen settings page.
  static const settings = '/settings';

  /// Task create/edit screen.
  static const taskEditor = '/tasks/editor';

  /// Habit create/edit screen.
  static const habitEditor = '/habits/editor';

  /// Calendar milestone create/edit screen.
  static const milestoneEditor = '/calendar/milestones/editor';

  /// Reminder create/edit screen.
  static const reminderEditor = '/reminder/editor';
}
