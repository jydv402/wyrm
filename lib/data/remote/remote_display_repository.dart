import 'package:wyrm/data/ports/display_repository.dart';
import 'package:wyrm/data/remote/remote_desk_store.dart';

/// [DisplayRepository] backed by the desk's live snapshot and command channel.
class RemoteDisplayRepository implements DisplayRepository {
  /// Creates a [RemoteDisplayRepository] over [store].
  const RemoteDisplayRepository(this.store);

  /// Shared desk mirror this repository reads from and updates.
  final RemoteDeskStore store;

  @override
  Future<double?> loadBrightness() async => store.brightness;

  @override
  Future<void> saveBrightness(double brightness) async {
    if (store.brightness != brightness) {
      store.send({'type': 'set_display', 'brightness': brightness});
    }
    store.brightness = brightness;
  }
}
