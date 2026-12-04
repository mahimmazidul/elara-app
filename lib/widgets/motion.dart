import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';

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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        if (_controller.isDismissed) {
          return widget.builder(context, widget.value);
        }
        final t = ElaraMotion.curve.transform(_controller.value);
        final current = _from + (widget.value - _from) * t;
        return widget.builder(context, current);
      },
    );
  }
}

class ElaraPressable extends StatefulWidget {
  const ElaraPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.97,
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
    if (ElaraMotion.reduceMotion(context)) {
      return GestureDetector(
        behavior: widget.behaviour,
        onTapDown: interactive ? (_) => _set(true) : null,
        onTapCancel: interactive ? () => _set(false) : null,
        onTapUp: interactive ? (_) => _set(false) : null,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: surface,
      );
    }
    return GestureDetector(
      behavior: widget.behaviour,
      onTapDown: interactive ? (_) => _set(true) : null,
      onTapCancel: interactive ? () => _set(false) : null,
      onTapUp: interactive ? (_) => _set(false) : null,
      onTap: widget.onTap,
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
