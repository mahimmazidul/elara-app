import 'package:material_ui/material_ui.dart';
import '../theme/elara_theme.dart';

/// The strip behind the status bar.
///
/// It used to be solid `bgPrimary` for the height of the inset. That kept the
/// clock legible, but it also meant every page had a hard edge across it at
/// exactly the height of the status bar: content scrolling up stopped dead
/// against a line, and the strip above it read as a separate bar rather than
/// as the top of the page.
///
/// It is a fade now. Opaque for most of the inset - the clock and the battery
/// need that - then off, so text dissolves as it goes up instead of being cut
/// off by a rule. The fade finishes just above the inset's own edge, which is
/// where the platform stops drawing anyway.
class ElaraStatusBarScrim extends StatelessWidget {
  const ElaraStatusBarScrim({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final inset = MediaQuery.paddingOf(context).top;
    if (inset <= 0) return const SizedBox.shrink();
    // A little past the inset, so the ramp is not squeezed into the last few
    // pixels and the edge cannot land on the status bar's own baseline.
    final height = inset + 16;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: height,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tokens.bgPrimary,
                tokens.bgPrimary,
                tokens.bgPrimary.withValues(alpha: 0),
              ],
              stops: [0, inset / height, 1],
            ),
          ),
        ),
      ),
    );
  }
}
