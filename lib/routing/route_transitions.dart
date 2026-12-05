import 'package:material_ui/material_ui.dart';

/// Shared fade page transition that collapses to no animation when the
/// platform requests reduced motion.
Widget fadePageTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (MediaQuery.disableAnimationsOf(context)) return child;
  return FadeTransition(opacity: animation, child: child);
}
