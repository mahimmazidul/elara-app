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

/// The same treatment at the bottom, for the floating navigation bar: the page
/// dissolves into the bar instead of being sliced by it.
///
/// This has to live in the same `Stack` as the page content, above it. A fade
/// painted *inside* the bar's own `bottomNavigationBar` slot cannot cover the
/// content at all, because the scaffold clips the bottom bar's box to its own
/// bounds - which is how an earlier attempt at this ended up doing nothing
/// visible while looking correct in the source.
///
/// What it fixes, from the phone: a card whose body was cut mid-sentence, with
/// the last visible line half-lit and the space between it and the bar reading
/// as blank. Content running under the bar should *fade out* as it goes under,
/// not stop at a rule.
class ElaraNavBarScrim extends StatelessWidget {
  const ElaraNavBarScrim({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final media = MediaQuery.of(context);
    // A wide window navigates with a side rail and has nothing floating over
    // the bottom of the page.
    if (media.size.width >= 720 && media.size.height >= 520) {
      return const SizedBox.shrink();
    }
    final layout = ElaraLayout.of(context);
    // The bar, the system gesture inset under it, and the ramp above it. Below
    // the ramp's opaque end nothing should be legible at all - that is the
    // strip the report called blank space, and the honest fix is to *have*
    // something there rather than let a card show through half-faded.
    //
    // The inset has to come from `viewPadding`, never `padding`. This widget
    // lives in the body Stack, and `Scaffold(extendBody: true)` rewrites the
    // body's `MediaQuery.padding.bottom` to `max(system inset, bar height)` -
    // the bar's *whole* reserve - so reading `padding` here made `barTop` a
    // bar-height too tall. The ramp then went opaque ~88dp above the capsule
    // and painted a solid sheet of page colour over the bottom of every page:
    // on Settings that started at 632dp, which is why the rows under "THE APP"
    // were laid out at y=666 and invisible - a band of blank page, not a
    // spacing decision. `viewPadding` is the one field Scaffold's `_BodyBuilder`
    // leaves alone, so it still holds the real system inset.
    final barTop = layout.navBarHeight + media.viewPadding.bottom;
    final height = barTop + ElaraLayout.navFadeRamp;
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
                tokens.bgPrimary.withValues(alpha: 0.85),
                tokens.bgPrimary,
                tokens.bgPrimary,
              ],
              stops: [
                0,
                ElaraLayout.navFadeRamp / height * 0.55,
                ElaraLayout.navFadeRamp / height,
                1,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
