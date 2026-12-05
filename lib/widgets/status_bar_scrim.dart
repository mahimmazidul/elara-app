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
      height: inset,
      child: IgnorePointer(child: Container(color: tokens.bgPrimary)),
    );
  }
}
