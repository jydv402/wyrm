// Default entrypoint so `flutter run --flavor desk` works without --target.
// Builds always pass an explicit --target (see tool/ and .github/workflows).
import 'main_desk.dart' as desk;

void main() => desk.main();
