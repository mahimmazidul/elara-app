import 'package:material_ui/material_ui.dart';
import '../theme/elara_layout.dart';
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

/// The same treatment at the bottom, for the floating navigation bar.
///
/// The bar is a glass pill that floats over the page, so body text passes
/// *under* it and stays readable through it. That is the "nav bar covers body
/// text" report: the words are not hidden, they are visible and unreadable,
/// which is worse - "People may have to mak[e] conversation e[asier]" cut
/// across the bar's own labels.
///
/// Reserving the bar's whole height would solve it and would also cost a fifth
/// of the screen, so the engine's own answer is used instead: a short ramp of
/// page colour behind the bar, opaque where the bar sits and fading out above
/// it. Content dissolves into the page as it reaches the bar rather than
/// sliding beneath it.
class ElaraNavBarScrim extends StatelessWidget {
  const ElaraNavBarScrim({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final media = MediaQuery.of(context);
    // Nothing to do on a wide window: the navigation is a rail there and the
    // bottom of the page is clear.
    if (media.size.width >= 720 && media.size.height >= 520) {
      return const SizedBox.shrink();
    }
    final clearance = ElaraLayout.of(context).navBarClearance;
    // 28dp of ramp above the bar: enough for the fade to read as a fade and
    // not as a hard edge drawn under the last line of a card.
    const ramp = 28.0;
    final height = clearance + ramp;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: height,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                tokens.bgPrimary.withValues(alpha: 0),
                tokens.bgPrimary,
                tokens.bgPrimary,
              ],
              stops: [0, ramp / height, 1],
            ),
          ),
        ),
      ),
    );
  }
}
