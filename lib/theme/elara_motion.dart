import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Scroll physics for every scroll view in the app.
///
/// The default `BouncingScrollPhysics` spring is `mass 0.5, stiffness 100,
/// ratio 1.1` — deliberately heavy, with a sluggish fling settle. This
/// subclass replaces that spring with a tuned one: stiffness 280 (2.8× the
/// default) and damping 34, which settles roughly twice as fast while keeping
/// a light overshoot so a fling feels alive rather than dead. It sits between
/// the platform default and the redesign's "responsive" intent without being
/// springy-bouncy.
class ElaraScrollPhysics extends BouncingScrollPhysics {
  const ElaraScrollPhysics({super.parent});

  @override
  SpringDescription get spring => const SpringDescription(
        mass: 0.5,
        stiffness: 280.0,
        damping: 34.0,
      );
}

class ElaraMotion {
  const ElaraMotion._();

  /// The shared scroll physics. Apply to every `CustomScrollView`, `ListView`
  /// and `SingleChildScrollView` so the whole app scrolls with one feel.
  static const ScrollPhysics scroll = ElaraScrollPhysics();

  static const Duration fast = Duration(milliseconds: 120);

  static const Duration medium = Duration(milliseconds: 200);

  static const Duration slow = Duration(milliseconds: 280);

  /// The month grid's directional slide: the prototype's 0.34s with EASE.
  /// Distinct from [slow] because it is a page-turn, and at 200ms the old
  /// value it was set to the outgoing and incoming grids overlapped visibly
  /// instead of reading as one replacing the other.
  static const Duration grid = Duration(milliseconds: 340);

  /// The prototype's `AutoHeight`: 0.38s with EASE.
  static const Duration height = Duration(milliseconds: 380);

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

  // The prototype's single ease: a quick lift that settles, used for every
  // entrance, sheet and toggle. `ease` is the name screens use; `curve` is
  // the same curve under the name the older widgets reference.
  static const Curve ease = Cubic(0.32, 0.72, 0.0, 1.0);
  static const Curve curve = ease;

  static const Curve exitCurve = Curves.easeInCubic;

  // Press scales, one per control class, straight from the prototype's
  // `whileTap` values. They differ on purpose: a big card barely moves, a
  // small icon button moves a lot, and using one number for all of them makes
  // chips feel sluggish and cards feel jittery.
  /// A whole card that is tappable (`whileTap={{ scale: 0.985 }}`).
  static const double pressCard = 0.985;

  /// A primary/secondary button (`0.96`).
  static const double pressButton = 0.96;

  /// An icon button (`0.9`).
  static const double pressIcon = 0.9;

  /// A chip or a dense control (`0.86`).
  static const double pressChip = 0.86;

  // The prototype's springs, kept as constants so a screen can pick the
  // right feel without re-deriving the numbers. SPRING is a crisp entrance,
  // SOFT a gentle settle, SHEET the heavier motion of a panel sliding up.
  static const double springStiffness = 460;
  static const double springDamping = 38;
  static const double softStiffness = 260;
  static const double softDamping = 30;
  static const double sheetStiffness = 340;
  static const double sheetDamping = 38;

  static SpringSimulation spring(double end, {double velocity = 0}) =>
      SpringSimulation(
        SpringDescription(
          mass: 1.0,
          stiffness: springStiffness,
          damping: springDamping,
        ),
        0,
        end,
        velocity,
      );

  static SpringSimulation softSpring(double end, {double velocity = 0}) =>
      SpringSimulation(
        SpringDescription(
          mass: 1.0,
          stiffness: softStiffness,
          damping: softDamping,
        ),
        0,
        end,
        velocity,
      );

  static SpringSimulation sheetSpring(double end, {double velocity = 0}) =>
      SpringSimulation(
        SpringDescription(
          mass: 1.0,
          stiffness: sheetStiffness,
          damping: sheetDamping,
        ),
        0,
        end,
        velocity,
      );
}

/// A staggered entrance for a block, matching the web prototype's `Rise`:
/// each block lifts and fades in, delayed by its index. The delay is baked
/// into the animation curve as an `Interval`, so the block is invisible
/// during its stagger window and animates in during its own window.
class ElaraRise extends StatefulWidget {
  const ElaraRise({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = const Duration(milliseconds: 60),
  });

  final Widget child;
  final int index;
  final Duration delay;

  @override
  State<ElaraRise> createState() => _ElaraRiseState();
}

class _ElaraRiseState extends State<ElaraRise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    final stagger = widget.delay * widget.index;
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550) + stagger,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ElaraMotion.reduceMotion(context)) return widget.child;
    // Once the entrance has finished, render the child directly. Keeping the
    // FadeTransition and Transform.translate in the tree after the animation
    // completes forces a saveLayer (an offscreen buffer) on every scroll
    // frame for every Rise on the page — with dozens of Rises in a scroll
    // view that is the single biggest source of scroll jank. At value 1.0
    // the transition is a no-op visually, so dropping it costs nothing.
    if (_controller.status == AnimationStatus.completed) {
      return widget.child;
    }
    final total =
        const Duration(milliseconds: 550) + widget.delay * widget.index;
    final stagger = (widget.delay * widget.index).inMilliseconds;
    final curve = Interval(
      total.inMilliseconds == 0 ? 0.0 : stagger / total.inMilliseconds,
      1.0,
      curve: ElaraMotion.curve,
    );
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: curve),
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - curve.transform(_controller.value))),
        child: widget.child,
      ),
    );
  }
}
