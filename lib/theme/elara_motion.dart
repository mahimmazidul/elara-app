import 'package:material_ui/material_ui.dart';

class ElaraMotion {
  const ElaraMotion._();

  static const Duration fast = Duration(milliseconds: 120);

  static const Duration medium = Duration(milliseconds: 200);

  static const Duration slow = Duration(milliseconds: 280);

  static const Duration press = Duration(milliseconds: 90);

  static bool reduceMotion(BuildContext context) {
    final data = MediaQuery.maybeOf(context);
    if (data == null) return false;
    return data.disableAnimations || data.accessibleNavigation;
  }

  static Duration duration(BuildContext context, Duration duration) {
    if (reduceMotion(context)) return Duration.zero;
    return duration;
  }

  static const Curve curve = Curves.easeOutCubic;

  static const Curve exitCurve = Curves.easeInCubic;
}
