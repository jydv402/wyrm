import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/features/calendar/calendar_state.dart';
import 'package:wyrm/features/calendar/widgets/calendar_month_view.dart';
import 'package:wyrm/features/calendar/widgets/milestone_tile.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/theme/theme.dart';
import 'package:wyrm/widgets/dusk_glass_button.dart';
import 'package:wyrm/widgets/dusk_glass_panel.dart';

/// Remote "Calendar" tab: travel the month, pick a day and manage milestones.
class RemoteCalendarView extends ConsumerWidget {
  /// Creates a [RemoteCalendarView].
  const RemoteCalendarView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(calendarProvider);
    final settings = ref.watch(appSettingsProvider);
    final notifier = ref.read(calendarProvider.notifier);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        DuskGlassPanel(
          tone: AppColors.gold,
          borderRadius: 22.0,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12.0,
            children: [
              Row(
                spacing: 6.0,
                children: [
                  DuskGlassButton.icon(
                    onPressed: notifier.prevMonth,
                    icon: const Icon(
                      Icons.chevron_left_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      state.relativeDistanceText,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  DuskGlassButton.icon(
                    onPressed: notifier.nextMonth,
                    icon: const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  DuskGlassButton(
                    onPressed: notifier.resetToToday,
                    height: 32.0,
                    label: const Text('Today'),
                  ),
                ],
              ),
              SizedBox(
                height: 380,
                child: CalendarMonthView(state: state, settings: settings),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        DuskGlassPanel(
          tone: AppColors.slate,
          borderRadius: 22.0,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10.0,
            children: [
              Row(
                spacing: 8.0,
                children: [
                  const Expanded(
                    child: Text(
                      'Milestones',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  DuskGlassButton(
                    onPressed: () => context.push<void>(
                      AppRoutes.milestoneEditor,
                      extra: state.selectedDate,
                    ),
                    isPrimary: true,
                    height: 32.0,
                    label: const Icon(Icons.add_rounded, size: 18),
                  ),
                ],
              ),
              if (state.milestones.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No milestones yet. Add a date worth counting down to.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                )
              else
                for (final milestone in state.milestones)
                  MilestoneTile(milestone: milestone),
            ],
          ),
        ),
      ],
    );
  }
}
