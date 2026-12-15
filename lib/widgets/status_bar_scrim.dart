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
  const ElaraNavBarScrim({super.key, required this.barTop});

  /// Distance from the bottom of this stack to the top of the capsule.
  ///
  /// Supplied by the shell rather than measured here, because this widget
  /// lives inside `Scaffold(extendBody: true)`'s body and the body's
  /// `MediaQuery.padding` has been rewritten there to the bottom bar's whole
  /// reserve - `max(system inset, bar height)` - instead of the system inset.
  /// Reading any padding field from inside produced a `barTop` one bar-height
  /// too tall: the ramp went opaque ~88dp above the capsule and painted a
  /// solid sheet of page colour over the bottom of every page, which is the
  /// band of blank space above the bar. The shell sits above the Scaffold, so
  /// the inset it reads is the real one, and it is the same number the bar
  /// itself lays out with.
  final double barTop;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final media = MediaQuery.of(context);
    // A wide window navigates with a side rail and has nothing floating over
    // the bottom of the page.
    if (media.size.width >= 720 && media.size.height >= 520) {
      return const SizedBox.shrink();
    }
    // Below the ramp's opaque end nothing should be legible at all - that is
    // the strip the report called blank space, and the honest fix is to *have*
    // something there rather than let a card show through half-faded. The
    // opaque end lands exactly on the capsule's top edge, because `barTop` is
    // measured to it; see the field for why it cannot be measured from here.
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
