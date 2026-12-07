import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/config/app_settings_state.dart';
import 'package:wyrm/features/clock/clock_provider.dart';
import 'package:wyrm/features/reminder/reminders_notifier.dart';
import 'package:wyrm/features/reminder/widgets/reminder_card_list.dart';
import 'package:wyrm/routing/app_routes.dart';
import 'package:wyrm/services/clock_provider.dart';
import 'package:wyrm/theme/theme.dart';
import 'package:wyrm/widgets/dusk_glass_button.dart';
import 'package:wyrm/widgets/dusk_glass_panel.dart';

/// Remote "Reminders" tab: the shared reminder list with permission state,
/// filters, snooze/dismiss banners and the same editor as the desk.
class RemoteRemindersView extends ConsumerWidget {
  /// Creates a [RemoteRemindersView].
  const RemoteRemindersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(remindersProvider);
    final settings = ref.watch(appSettingsProvider);
    final now =
        ref.watch(clockTimeProvider).value ?? ref.watch(clockProvider).now();
    final nextItem = state.nextUpcoming(now);
    final nextFireAt = nextItem == null
        ? null
        : state.nextFireAtFor(nextItem, now);

    void openEditor([Object? reminder]) {
      context.push<void>(AppRoutes.reminderEditor, extra: reminder);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: DuskGlassPanel(
            tone: AppColors.plum,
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
                    state.items.isEmpty
                        ? 'No alarms set'
                        : '${state.enabledItems.length} active of '
                              '${state.items.length}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12.5,
                    ),
                  ),
                ),
                DuskGlassButton(
                  onPressed: () => openEditor(),
                  isPrimary: true,
                  height: 34.0,
                  label: const Text('New reminder'),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: ReminderCardList(
              state: state,
              settings: settings,
              now: now,
              nextItem: nextItem,
              nextFireAt: nextFireAt,
              compact: false,
              showDelete: true,
              onOpenEditor: openEditor,
            ),
          ),
        ),
      ],
    );
  }
}
