import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/remote/remote_connection.dart';
import 'package:wyrm/theme/theme.dart';
import 'package:wyrm/widgets/dusk_glass_button.dart';
import 'package:wyrm/widgets/dusk_glass_panel.dart';

/// Remote "Deck" tab: the same card-size controls as the tablet dashboard.
class RemoteDeckView extends ConsumerWidget {
  /// Creates a [RemoteDeckView].
  const RemoteDeckView({super.key});

  static const List<_DeckCardSpec> _cards = <_DeckCardSpec>[
    _DeckCardSpec(
      type: DashboardCardType.clock,
      label: 'Clock',
      hint: 'Time and date',
      icon: Icons.schedule_rounded,
      tone: AppColors.slate,
      includeNightstand: true,
    ),
    _DeckCardSpec(
      type: DashboardCardType.habits,
      label: 'Habits',
      hint: "Today's progress",
      icon: Icons.eco_rounded,
      tone: AppColors.teal,
    ),
    _DeckCardSpec(
      type: DashboardCardType.calendar,
      label: 'Calendar',
      hint: 'Month and milestones',
      icon: Icons.calendar_today_rounded,
      tone: AppColors.gold,
    ),
    _DeckCardSpec(
      type: DashboardCardType.tasks,
      label: 'Tasks',
      hint: 'Your open list',
      icon: Icons.check_box_outlined,
      tone: AppColors.rust,
    ),
    _DeckCardSpec(
      type: DashboardCardType.reminder,
      label: 'Reminders',
      hint: 'Timed and recurring alarms',
      icon: Icons.notifications_active_rounded,
      tone: AppColors.plum,
    ),
    _DeckCardSpec(
      type: DashboardCardType.sharing,
      label: 'Sharing',
      hint: 'LAN file transfer',
      icon: Icons.swap_horiz_rounded,
      tone: AppColors.cobalt,
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(cardLayoutProvider);
    final store = ref.read(remoteDeskStoreProvider);

    void showOnDesk(DashboardCardType type) {
      store.send(<String, dynamic>{
        'type': 'scroll_to_card',
        'card': type.name,
      });
    }

    void setSize(DashboardCardType type, CardSize size) {
      ref.read(cardLayoutProvider.notifier).setCardSize(type, size);
    }

    final allSame = _cards.every(
      (card) => layout.sizeFor(card.type) == layout.sizeFor(_cards.first.type),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 800 ? 2 : 1;
        final tileWidth = columns == 1
            ? constraints.maxWidth
            : (constraints.maxWidth - 12.0) / 2;
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12.0,
            children: [
              DuskGlassPanel(
                tone: AppColors.glacier,
                borderRadius: 22.0,
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12.0,
                  children: [
                    const Text(
                      'All cards',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      allSame
                          ? 'Every card is ${layout.sizeFor(_cards.first.type).label.toLowerCase()}.'
                          : 'Cards use different sizes.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    Wrap(
                      spacing: 8.0,
                      runSpacing: 8.0,
                      children: [
                        for (final size in const [
                          CardSize.small,
                          CardSize.medium,
                          CardSize.fullscreen,
                        ])
                          DuskGlassButton(
                            onPressed: () {
                              for (final card in _cards) {
                                setSize(card.type, size);
                              }
                            },
                            height: 34.0,
                            isActive:
                                allSame &&
                                layout.sizeFor(_cards.first.type) == size,
                            label: Text(size.label),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 12.0,
                runSpacing: 12.0,
                children: [
                  for (final card in _cards)
                    SizedBox(
                      width: tileWidth,
                      child: _DeckTile(
                        spec: card,
                        currentSize: layout.sizeFor(card.type),
                        onSelectSize: (size) => setSize(card.type, size),
                        onShowOnDesk: () => showOnDesk(card.type),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DeckCardSpec {
  const _DeckCardSpec({
    required this.type,
    required this.label,
    required this.hint,
    required this.icon,
    required this.tone,
    this.includeNightstand = false,
  });

  final DashboardCardType type;
  final String label;
  final String hint;
  final IconData icon;
  final DuskTone tone;
  final bool includeNightstand;

  List<CardSize> get sizes => includeNightstand
      ? const [
          CardSize.small,
          CardSize.medium,
          CardSize.fullscreen,
          CardSize.nightstand,
        ]
      : const [CardSize.small, CardSize.medium, CardSize.fullscreen];
}

class _DeckTile extends StatelessWidget {
  const _DeckTile({
    required this.spec,
    required this.currentSize,
    required this.onSelectSize,
    required this.onShowOnDesk,
  });

  final _DeckCardSpec spec;
  final CardSize currentSize;
  final ValueChanged<CardSize> onSelectSize;
  final VoidCallback onShowOnDesk;

  @override
  Widget build(BuildContext context) {
    return DuskGlassPanel(
      tone: spec.tone,
      borderRadius: 22.0,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12.0,
        children: [
          Row(
            spacing: 10.0,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: spec.tone.accent.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: spec.tone.accent.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(spec.icon, size: 20, color: spec.tone.accent),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2.0,
                  children: [
                    Text(
                      spec.label,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      spec.hint,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12.0,
                      ),
                    ),
                  ],
                ),
              ),
              DuskGlassButton.icon(
                onPressed: onShowOnDesk,
                icon: const Icon(
                  Icons.my_location_rounded,
                  size: 16,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: [
              for (final size in spec.sizes)
                DuskGlassButton(
                  onPressed: () => onSelectSize(size),
                  height: 34.0,
                  isActive: currentSize == size,
                  label: Text(size.label),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
