import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wyrm/data/ports/display_repository.dart';
import 'package:wyrm/data/repositories/default_repositories.dart';

export 'package:wyrm/data/ports/display_repository.dart';

/// Provider exposing the [DisplayRepository] for the active app role.
final displayRepositoryProvider = Provider<DisplayRepository>(
  (ref) => createDefaultDisplayRepository(),
);
