import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';

/// The redesign's `AutoHeight`: animates its own height to fit changing
/// content, so a calendar day-panel or sheet body settles smoothly instead
/// of jumping. The inner content measures itself with a LayoutBuilder and the
/// height eases to the new value.
class ElaraAutoHeight extends StatefulWidget {
  const ElaraAutoHeight({
    super.key,
    required this.child,
    this.duration,
    this.curve,
  });

  final Widget child;
  final Duration? duration;
  final Curve? curve;

  @override
  State<ElaraAutoHeight> createState() => _ElaraAutoHeightState();
}

class _ElaraAutoHeightState extends State<ElaraAutoHeight> {
  double? _height;

  @override
  Widget build(BuildContext context) {
    final duration = widget.duration ?? const Duration(milliseconds: 380);
    final curve = widget.curve ?? ElaraMotion.curve;
    return LayoutBuilder(builder: (context, constraints) {
      final child = widget.child;
      return AnimatedContainer(
        duration: ElaraMotion.reduceMotion(context) ? Duration.zero : duration,
        curve: curve,
        height: _height,
        decoration: const BoxDecoration(),
        child: _Measured(
          onMeasured: (h) {
            if ((_height ?? -1) != h.round()) {
              setState(() => _height = h.round().toDouble());
            }
          },
          child: child,
        ),
      );
    });
  }
}

class _Measured extends StatefulWidget {
  const _Measured({required this.child, required this.onMeasured});
  final Widget child;
  final void Function(double height) onMeasured;

  @override
  State<_Measured> createState() => _MeasuredState();
}

class _MeasuredState extends State<_Measured> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _report();
    });
  }

  @override
  void didUpdateWidget(covariant _Measured oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _report();
    });
  }

  void _report() {
    final render = context.findRenderObject() as RenderBox?;
    if (render == null) return;
    widget.onMeasured(render.size.height);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class ElaraAnimatedColor extends StatelessWidget {
  const ElaraAnimatedColor({
    super.key,
    required this.color,
    required this.child,
    this.borderRadius,
    this.duration,
    this.curve,
  });

  final Color color;

  final Widget child;

  final double? borderRadius;

  final Duration? duration;

  final Curve? curve;
  @override
  Widget build(BuildContext context) {
    final resolved = duration ?? ElaraMotion.fast;
    final decoration = BoxDecoration(
      color: color,
      borderRadius: borderRadius == null
          ? null
          : BorderRadius.circular(borderRadius!),
    );
    if (ElaraMotion.reduceMotion(context)) {
      return DecoratedBox(decoration: decoration, child: child);
    }
    return AnimatedContainer(
      duration: resolved,
      curve: curve ?? ElaraMotion.curve,
      decoration: decoration,
      child: child,
    );
  }
}

class ElaraFadeIn extends StatefulWidget {
  const ElaraFadeIn({
    super.key,
    required this.child,
    this.duration,
    this.delay = Duration.zero,
  });

  final Widget child;

  final Duration? duration;

  final Duration delay;
  @override
  State<ElaraFadeIn> createState() => _ElaraFadeInState();
}

class _ElaraFadeInState extends State<ElaraFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration ?? ElaraMotion.medium,
  );
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_started) return;
    _started = true;
    if (ElaraMotion.reduceMotion(context)) return;
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ElaraMotion.reduceMotion(context)) {
      return widget.child;
    }
    return FadeTransition(opacity: _controller, child: widget.child);
  }
}

class ElaraCountUp extends StatefulWidget {
  const ElaraCountUp({
    super.key,
    required this.value,
    required this.builder,
    this.duration,
    this.decimals = 0,
  });

  final double value;

  final Widget Function(BuildContext context, double value) builder;

  final Duration? duration;

  final int decimals;
  @override
  State<ElaraCountUp> createState() => _ElaraCountUpState();
}

class _ElaraCountUpState extends State<ElaraCountUp>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  double _from = 0;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration ?? ElaraMotion.slow,
    );
    _animation = AlwaysStoppedAnimation<double>(widget.value);
  }

  @override
  void didUpdateWidget(ElaraCountUp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    if (ElaraMotion.reduceMotion(context)) {
      _controller.stop();
      _from = widget.value;
      _animation = AlwaysStoppedAnimation<double>(widget.value);
      return;
    }
    _from = _animation.value;
    _controller
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      // The count repaints a Text every frame for the duration of the
      // animation. Isolating it keeps that repaint off the hero and the
      // surrounding screen, which otherwise re-raster every tick.
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.isDismissed) {
            return widget.builder(context, widget.value);
          }
          final t = ElaraMotion.curve.transform(_controller.value);
          final current = _from + (widget.value - _from) * t;
          return widget.builder(context, current);
        },
      ),
    );
  }
}

class ElaraPressable extends StatefulWidget {
  const ElaraPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    // The prototype's `whileTap` on a whole card is 0.985 — barely a
    // movement, which is right for something the size of a card. 0.97 was
    // close enough in isolation but visibly too much on the Ways cards.
    this.scale = ElaraMotion.pressCard,
    this.behaviour = HitTestBehavior.opaque,
    this.pressedColour,
  });

  final Widget child;

  final VoidCallback? onTap;

  final VoidCallback? onLongPress;

  final double scale;

  final HitTestBehavior behaviour;

  final Color? pressedColour;
  @override
  State<ElaraPressable> createState() => _ElaraPressableState();
}

class _ElaraPressableState extends State<ElaraPressable> {
  bool _down = false;
  void _set(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    final bool interactive = widget.onTap != null || widget.onLongPress != null;
    Widget surface = widget.child;

    if (widget.pressedColour != null) {
      surface = ColoredBox(
        color: _down ? widget.pressedColour! : const Color(0x00000000),
        child: surface,
      );
    }
    // The tap fires on pointer-down, not tap-up. These controls live inside
    // draggable sheets (the log sheet, the date sheet), and on some phones
    // the finger's micro-movement on a tap lets the sheet's drag gesture win
    // the race — `onTap` never fires, the sheet dismisses by drag, and the
    // button looks broken. Reporting the press on pointer-down captures the
    // action before the drag can dismiss the sheet. `onTap` is kept as a
    // no-op fallback so the ripple/feedback still works; the real action
    // already fired on pointer-down.
    final VoidCallback press = widget.onTap ?? (() {});
    final tapDown = interactive
        ? (_) {
            _set(true);
            press();
          }
        : null;
    final tapCancel = interactive ? () => _set(false) : null;
    final tapUp = interactive ? (_) => _set(false) : null;
    if (ElaraMotion.reduceMotion(context)) {
      return GestureDetector(
        behavior: widget.behaviour,
        onTapDown: tapDown,
        onTapCancel: tapCancel,
        onTapUp: tapUp,
        onLongPress: widget.onLongPress,
        child: surface,
      );
    }
    return GestureDetector(
      behavior: widget.behaviour,
      onTapDown: tapDown,
      onTapCancel: tapCancel,
      onTapUp: tapUp,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: ElaraMotion.press,
        curve: ElaraMotion.curve,
        child: surface,
      ),
    );
  }
}

/// Fades and lifts a child in when it scrolls into the viewport.
///
/// Unlike [ElaraRise], which fires once on mount, [ScrollRise] watches the
/// scroll position and runs its fade+translate the moment the child's top
/// crosses a threshold below the viewport's bottom edge. Once revealed it
/// does not re-animate, so ordinary scrolling does not replay the entrance.
///
/// The animation matches [ElaraRise]'s feel: a 550ms lift+fade with the
/// app's shared ease, so a scrolled-to card arrives the same way a mounted
/// one does — it just arrives on demand.
class ScrollRise extends StatefulWidget {
  const ScrollRise({
    super.key,
    required this.child,
    this.offset = 60.0,
    this.delay = const Duration(milliseconds: 40),
  });

  final Widget child;

  /// How many pixels into the viewport the child's top must be before the
  /// reveal triggers. 60px means the card is mostly on-screen before it
  /// starts rising.
  final double offset;

  final Duration delay;

  @override
  State<ScrollRise> createState() => _ScrollRiseState();
}

class _ScrollRiseState extends State<ScrollRise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _revealed = false;
  ScrollController? _scrollController;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Find the nearest scroll controller once. It may not exist in test
    // contexts without a scrollable, so guard with maybeOf.
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller != null && controller != _scrollController) {
      _scrollController?.removeListener(_onScroll);
      _scrollController = controller;
      controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    _scrollController?.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    final metrics = controller.position;
    final viewportBottom = metrics.pixels + metrics.viewportDimension;
    final render = context.findRenderObject() as RenderBox?;
    if (render == null) return;
    final globalTop = render.localToGlobal(Offset.zero).dy;
    final childTop = globalTop - metrics.pixels;
    if (childTop <= viewportBottom - widget.offset) {
      _reveal();
    }
  }

  void _reveal() {
    if (_revealed) return;
    _revealed = true;
    if (!mounted) return;
    if (ElaraMotion.reduceMotion(context)) {
      _controller.value = 1;
      return;
    }
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    if (ElaraMotion.reduceMotion(context)) {
      return widget.child;
    }
    // Before the reveal triggers, pass the child through directly — no
    // wrapper widgets — so the layout is identical to the unwrapped child.
    // This matters at large text scales, where an extra RenderFlex layer
    // can push content past the viewport edge.
    if (!_revealed) {
      return widget.child;
    }
    return FadeTransition(
      opacity: _controller,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - _controller.value)),
        child: widget.child,
      ),
    );
  }
}

/// Fades a child out as the user scrolls past it.
///
/// Reads the scroll offset and interpolates opacity across a range of pixels.
/// To avoid a `saveLayer` on every scroll frame (which `Opacity` forces), the
/// opacity is baked into a wrapping `ColoredBox`'s alpha — a plain paint-phase
/// composite, the same technique used for the compact bar in `elara_screen.dart`.
///
/// Use this on the hero so it recedes smoothly as the content below scrolls up,
/// instead of leaving abruptly.
class ScrollFade extends StatefulWidget {
  const ScrollFade({
    super.key,
    required this.child,
    this.fadeStart = 0,
    this.fadeEnd = 120,
    this.backgroundColor,
  });

  final Widget child;

  /// Scroll offset at which the fade begins (opacity 1).
  final double fadeStart;

  /// Scroll offset at which the fade completes (opacity 0).
  final double fadeEnd;

  /// Optional background colour painted behind the child, so the fade to
  /// transparent reveals the page behind rather than the scroll view's
  /// background. Defaults to the theme's primary background.
  final Color? backgroundColor;

  @override
  State<ScrollFade> createState() => _ScrollFadeState();
}

class _ScrollFadeState extends State<ScrollFade> {
  ScrollController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = PrimaryScrollController.maybeOf(context);
    if (controller != null && controller != _controller) {
      _controller?.removeListener(_onScroll);
      _controller = controller;
      controller.addListener(_onScroll);
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final bg = widget.backgroundColor ?? tokens.bgPrimary;
    // No scroll controller (test context, non-scrolling page): pass through.
    final controller = _controller;
    if (controller == null || !controller.hasClients) {
      return widget.child;
    }
    final offset = controller.offset.toDouble();
    final t =
        ((offset - widget.fadeStart) / (widget.fadeEnd - widget.fadeStart))
            .clamp(0.0, 1.0);
    final alpha = 1 - t;
    // At full opacity, pass the child through directly — no ColoredBox
    // wrapper — so the layout is identical to the unwrapped child. This
    // matters at large text scales, where an extra wrapper can push
    // content past the viewport edge.
    if (ElaraMotion.reduceMotion(context) || alpha >= 1) {
      return widget.child;
    }
    return ColoredBox(
      color: bg.withValues(alpha: alpha),
      child: widget.child,
    );
  }
}
