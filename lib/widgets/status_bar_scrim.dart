import 'package:material_ui/material_ui.dart';
import '../theme/elara_theme.dart';

class ElaraStatusBarScrim extends StatelessWidget {
  const ElaraStatusBarScrim({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final inset = MediaQuery.paddingOf(context).top;
    if (inset <= 0) return const SizedBox.shrink();
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: inset + 10,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tokens.bgPrimary.withValues(alpha: 0.94),
                tokens.bgPrimary.withValues(alpha: 0.72),
                tokens.bgPrimary.withValues(alpha: 0.0),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}
