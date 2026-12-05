import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/features/settings/widgets/app_updates_section.dart';
import 'package:wyrm/features/settings/widgets/appearance_section.dart';
import 'package:wyrm/features/settings/widgets/clock_calendar_section.dart';
import 'package:wyrm/features/settings/widgets/data_backup_section.dart';
import 'package:wyrm/features/settings/widgets/display_section.dart';
import 'package:wyrm/features/settings/widgets/network_section.dart';
import 'package:wyrm/features/settings/widgets/reminders_section.dart';
import 'package:wyrm/features/settings/widgets/sharing_section.dart';
import 'package:wyrm/services/ports/network_status_repository.dart';

/// Scrollable content pane containing grouped Dusk Glass panels for each category.
class SettingsContentPane extends ConsumerWidget {
  const SettingsContentPane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layoutConfig = ref.watch(cardLayoutProvider);
    final isNightstand = layoutConfig.clock == CardSize.nightstand;

    final statusAsync = ref.watch(networkStatusProvider);
    final serverUrl = statusAsync.value?.serverUrl ?? 'http://127.0.0.1:8081';

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16.0,
        children: [
          DisplaySection(isNightstand: isNightstand),
          const ClockCalendarSection(),
          const RemindersSection(),
          const SharingSection(),
          const AppearanceSection(),
          const NetworkSection(),
          DataBackupSection(serverUrl: serverUrl),
          const AppUpdatesSection(),
        ],
      ),
    );
  }
}
