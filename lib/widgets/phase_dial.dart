import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import 'moon_glyph.dart';

class PhaseDial extends StatelessWidget {
  const PhaseDial({
    super.key,
    required this.label,
    required this.fill,
    this.cycleDay,
    this.cycleLength,
    this.phaseKey = 'unknown',
    this.diameter = 168,
    this.onHero = false,
  });

  final String label;

  final Color fill;

  final int? cycleDay;

  final int? cycleLength;

  final String phaseKey;

  final bool onHero;

  final double diameter;

  static double moonFractionFor(String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return 0.0;
      case 'follicular':
        return 0.18;
      case 'ovulatory':
        return 0.5;
      case 'luteal':
        return 0.76;
      default:
        return 0.0;
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _build(context, constraints),
  );
  Widget _build(BuildContext context, BoxConstraints constraints) {
    final tokens = context.elara;
    final type = context.type;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final available = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : MediaQuery.sizeOf(context).width - ElaraSpacing.lg * 2;
    final size = (diameter * textScale.clamp(1.0, 1.6))
        .clamp(math.min(diameter, available), available)
        .toDouble();
    final day = cycleDay;
    final length = cycleLength;
    final progress = (day == null || length == null || length < 10)
        ? null
        : (day / length).clamp(0.0, 1.0);
    final inner = size * 0.62;

    return Semantics(
      container: true,
      label: day == null
          ? '$label. No phase for today.'
          : '$label, day $day${length == null ? '' : ' of $length'}',
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress ?? 0),
                  duration: ElaraMotion.reduceMotion(context)
                      ? Duration.zero
                      : ElaraMotion.slow,
                  curve: ElaraMotion.curve,
                  builder: (context, value, _) => CustomPaint(
                    painter: _DialPainter(
                      progress: progress == null ? null : value,
                      colour: onHero ? tokens.onHero : fill,
                      track: onHero
                          ? tokens.onHero.withValues(alpha: 0.22)
                          : tokens.divider,
                      surface: onHero
                          ? tokens.heroFill(phaseKey)
                          : tokens.bgCard,
                      ring: onHero
                          ? tokens.onHero.withValues(alpha: 0.9)
                          : tokens.textSecondaryStrong,
                      stroke: onHero ? 6 : 3.5,
                      ticks: (day == null || length == null || length < 10)
                          ? null
                          : length.clamp(21, 40),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: inner,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MoonGlyph(
                      phaseFraction: moonFractionFor(phaseKey),
                      size: size * 0.20,

                      lit: onHero ? tokens.onHero : fill,
                      shadow: (onHero ? tokens.onHero : fill).withValues(
                        alpha: 0.16,
                      ),
                    ),
                    SizedBox(height: size * 0.03),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type
                          .subtitle(
                            onHero ? tokens.onHero : tokens.textPrimary,
                            size: 17,
                          )
                          .copyWith(height: 1.15),
                    ),
                    if (day != null) ...[
                      SizedBox(height: size * 0.02),
                      Text(
                        length == null ? 'Day $day' : 'Day $day of $length',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type
                            .caption(
                              onHero
                                  ? tokens.onHero.withValues(alpha: 0.72)
                                  : tokens.textSecondaryStrong,
                            )
                            .copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.progress,
    required this.colour,
    required this.track,
    required this.surface,
    required this.ring,
    required this.stroke,
    required this.ticks,
  });

  final double? progress;
  final Color colour;
  final Color track;
  final Color surface;
  final Color ring;
  final double stroke;

  final int? ticks;
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2 - stroke / 2 - 1;
    final centre = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final progress = this.progress;
    final ticks = this.ticks;
    if (ticks == null) {
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = track,
      );
    } else {
      final reached = ((progress ?? 0) * ticks).round();
      final tickLength = stroke * 2.2;
      for (var i = 0; i < ticks; i++) {
        final angle = -math.pi / 2 + (2 * math.pi * i) / ticks;
        final done = i < reached;
        final outer = Offset(
          centre.dx + (radius + tickLength / 2) * math.cos(angle),
          centre.dy + (radius + tickLength / 2) * math.sin(angle),
        );
        final inner = Offset(
          centre.dx + (radius - tickLength / 2) * math.cos(angle),
          centre.dy + (radius - tickLength / 2) * math.sin(angle),
        );
        canvas.drawLine(
          inner,
          outer,
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = done ? stroke * 0.55 : stroke * 0.42
            ..color = done ? colour : track,
        );
      }
    }
    if (progress == null || progress <= 0) return;
    const start = -math.pi / 2;
    final sweep = 2 * math.pi * progress;
    if (ticks != null) {
      final dot = Offset(
        centre.dx + radius * math.cos(start + sweep),
        centre.dy + radius * math.sin(start + sweep),
      );
      canvas.drawCircle(dot, stroke * 0.95, Paint()..color = colour);
      return;
    }
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = colour,
    );

    final dot = Offset(
      centre.dx + radius * math.cos(start + sweep),
      centre.dy + radius * math.sin(start + sweep),
    );
    canvas.drawCircle(dot, stroke * 2.1, Paint()..color = colour);
    canvas.drawCircle(dot, stroke * 1.1, Paint()..color = surface);
    canvas.drawCircle(
      dot,
      stroke * 1.1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = ring.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.progress != progress ||
      old.stroke != stroke ||
      old.ticks != ticks ||
      old.colour != colour ||
      old.track != track ||
      old.surface != surface ||
      old.ring != ring;
}
