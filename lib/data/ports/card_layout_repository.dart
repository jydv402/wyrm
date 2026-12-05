import 'package:wyrm/config/card_layout_state.dart';

/// Single write path and data source for the dashboard card layout.
abstract interface class CardLayoutRepository {
  /// Loads the card layout configuration.
  Future<CardLayoutConfig> loadLayout();

  /// Persists the updated card layout configuration.
  Future<void> saveLayout(CardLayoutConfig config);
}
