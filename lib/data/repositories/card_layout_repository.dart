import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/card_layout_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/card_layout_repository.dart';

/// Provider exposing the [CardLayoutRepository] for the active app role.
final cardLayoutRepositoryProvider = Provider<CardLayoutRepository>(
  (ref) => createDefaultCardLayoutRepository(),
);
