import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/features/clock/clock_provider.dart';
import 'package:wyrm/features/habits/habits_state.dart';
import 'package:wyrm/features/habits/widgets/universal_habit_card.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/theme/theme.dart';
import 'package:wyrm/widgets/dusk_glass_button.dart';
import 'package:wyrm/widgets/dusk_glass_panel.dart';

/// Remote "Habits" tab: tick, step and edit the desk's habits.
class RemoteHabitsView extends ConsumerWidget {
  /// Creates a [RemoteHabitsView].
  const RemoteHabitsView({super.key});

  /// Height needed by [UniversalHabitCard]'s week/month panels.
  static const double _cardHeight = 288.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(habitsProvider);
    final settings = ref.watch(appSettingsProvider);
    final now = ref.watch(clockTimeProvider).value ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final done = state.habits
        .where((habit) => habit.isCompletedOn(today))
        .length;
    final weekStart = _weekStart(today, settings.startWeekOnMonday);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: DuskGlassPanel(
            tone: AppColors.teal,
            borderRadius: 22.0,
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),
            child: Row(
              spacing: 10.0,
              children: [
                Expanded(
                  child: Text(
                    state.habits.isEmpty
                        ? 'Nothing tracked yet'
                        : '$done of ${state.habits.length} done today',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                DuskGlassButton(
                  onPressed: () => context.push<void>(AppRoutes.habitEditor),
                  isPrimary: true,
                  height: 34.0,
                  label: const Text('New habit'),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: state.habits.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Create a habit to start a streak.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13.0,
                        height: 1.4,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: state.habits.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final habit = state.habits[index];
                    return SizedBox(
                      height: _cardHeight,
                      child: UniversalHabitCard(
                        habit: habit,
                        today: today,
                        weekStart: weekStart,
                        startWeekOnMonday: settings.startWeekOnMonday,
                        onEdit: () => context.push<void>(
                          AppRoutes.habitEditor,
                          extra: habit,
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  static DateTime _weekStart(DateTime reference, bool startWeekOnMonday) {
    final daysToSubtract = startWeekOnMonday
        ? reference.weekday - 1
        : reference.weekday % 7;
    return reference.subtract(Duration(days: daysToSubtract));
  }
}
