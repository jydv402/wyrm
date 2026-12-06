import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/data/ports/card_layout_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';

/// [CardLayoutRepository] backed by the desk's live snapshot and command
/// channel. Every changed card is published as one `set_layout` command.
class RemoteCardLayoutRepository implements CardLayoutRepository {
  /// Creates a [RemoteCardLayoutRepository] over [store].
  const RemoteCardLayoutRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<CardLayoutConfig> loadLayout() async => store.layout;

  @override
  Future<void> saveLayout(CardLayoutConfig config) async {
    for (final card in DashboardCardType.values) {
      final size = config.sizeFor(card);
      if (store.layout.sizeFor(card) != size) {
        store.send({
          'type': 'set_layout',
          'card': card.name,
          'size': size.name,
        });
      }
    }
    store.layout = config;
  }
}
