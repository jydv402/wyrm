import 'package:wyrm/config/card_layout_state.dart';
import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/ports/card_layout_repository.dart';

/// Local-storage [CardLayoutRepository] backed by the JSON document database.
class LocalCardLayoutRepository implements CardLayoutRepository {
  /// Creates a [LocalCardLayoutRepository].
  const LocalCardLayoutRepository();

  @override
  Future<CardLayoutConfig> loadLayout() async {
    final raw = await AppDatabase.readSection('layout');
    return raw is Map<String, dynamic>
        ? CardLayoutConfig.fromJson(raw)
        : const CardLayoutConfig();
  }

  @override
  Future<void> saveLayout(CardLayoutConfig config) async {
    await AppDatabase.writeSection('layout', config.toJson());
  }
}
