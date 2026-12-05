import 'package:wyrm/data/app_database.dart';
import 'package:wyrm/data/ports/display_repository.dart';

/// Local-storage [DisplayRepository] backed by the JSON document database.
class LocalDisplayRepository implements DisplayRepository {
  /// Creates a [LocalDisplayRepository].
  const LocalDisplayRepository();

  @override
  Future<double?> loadBrightness() async {
    final raw = await AppDatabase.readSection('display');
    if (raw is! Map<String, dynamic>) return null;
    return (raw['brightness'] as num?)?.toDouble();
  }

  @override
  Future<void> saveBrightness(double brightness) async {
    await AppDatabase.writeSection('display', {'brightness': brightness});
  }
}
