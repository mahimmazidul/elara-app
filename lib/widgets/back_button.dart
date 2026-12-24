import 'package:material_ui/material_ui.dart';

import '../theme/elara_theme.dart';
import 'icons.dart';

/// The floating Back affordance shared by pushed pages.
///
/// Keeping the tooltip and the navigation action here means a page cannot have
/// a visible chevron with no accessible name, or a Back button which calls a
/// different navigator from the rest of the shell.
class ElaraBackButton extends StatelessWidget {
  const ElaraBackButton({
    super.key,
    this.size = 44,
    this.opacity = 1,
    this.onPressed,
  });

  final double size;
  final double opacity;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.bgCard.withValues(alpha: 0.8 * opacity),
        shape: BoxShape.circle,
        boxShadow: ElaraShadows.card,
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: IconButton(
          onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
          icon: Icon(
            ElaraIcons.previous,
            size: 22,
            color: tokens.textPrimary.withValues(alpha: opacity),
          ),
          tooltip: 'Back',
        ),
      ),
    );
  }
}
