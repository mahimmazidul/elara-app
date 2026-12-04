import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';

Route<T> elaraRoute<T>(BuildContext context, Widget page, {String? name}) {
  if (ElaraMotion.reduceMotion(context)) {
    return PageRouteBuilder<T>(
      settings: RouteSettings(name: name),
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (context, animation, secondaryAnimation) => page,
    );
  }
  return PageRouteBuilder<T>(
    settings: RouteSettings(name: name),
    transitionDuration: ElaraMotion.slow,
    reverseTransitionDuration: ElaraMotion.medium,
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: ElaraMotion.curve,
        reverseCurve: ElaraMotion.exitCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
