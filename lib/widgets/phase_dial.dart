import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import '../utils/moon_phase.dart';
import '../utils/phase_timeline.dart';
import 'moon_glyph.dart';

/// The wheel: one tick per day of the cycle. Ticks in today's phase are
/// long; elapsed ticks are bright; the dot is today and it travels to its
/// place when the screen opens. Content (moon, phase name, "Day X of Y")
/// is centred on top. This matches the redesign's PhaseDial tick-wheel.
class PhaseDial extends StatefulWidget {
  const PhaseDial({
    super.key,
    required this.label,
    required this.fill,
    this.cycleDay,
    this.cycleLength,
    this.phaseKey = 'unknown',
    this.diameter = 292,
    this.onHero = false,
    this.bleedDays = 5,
  });

  final String label;

  final Color fill;

  final int? cycleDay;

  final int? cycleLength;

  final String phaseKey;

  final bool onHero;

  final double diameter;

  final int bleedDays;

  /// The fraction drawn inside the dial.
  ///
  /// This is the **real Moon**, from `MoonPhase.forDate`, not the cycle
  /// position. The wheel around it already encodes the cycle — one tick per
  /// day, elapsed ticks bright, the dot on today. Putting a second, different
  /// cycle reading in the middle made the dial contradict the lunar strip
  /// further down the same screen, which shows the true phase.
  ///
  /// It briefly used `(day - 1) / cycleLength` to match the prototype's
  /// `fraction` prop. That read as wrong on a phone: at cycle day 14 the dial
  /// showed a full moon whenever the strip underneath agreed, and a different
  /// moon when it did not.
  ///
  /// [phaseKey] and the cycle day are kept as a fallback for callers that have
  /// no clock yet (tests, previews) — a phase key alone still yields a sensible
  /// shape.
  static double moonFractionFor(
    String phaseKey, {
    int? cycleDay,
    int? cycleLength,
    DateTime? on,
  }) {
    final date = on ?? DateTime.now();
    if (_moonOverride == null) {
      return MoonPhase.forDate(date).phaseFraction;
    }
    return _moonOverride!;
  }

  /// Test seam: lets a widget test pin the moon without waiting on the clock.
  static double? _moonOverride;

  @visibleForTesting
  static set moonOverride(double? value) => _moonOverride = value;

  /// The redesign's phaseForDay: which phase a given day of the cycle falls
  /// in, so ticks in today's phase can be drawn long.
  static String phaseForDay(int day, int cycleLength, int bleed) {
    final ov = math.max(bleed + 4, cycleLength - 14);
    if (day <= bleed) return 'menstrual';
    if (day < ov - 5) return 'follicular';
    if (day <= ov + 1) return 'ovulatory';
    return 'luteal';
  }

  @override
  State<PhaseDial> createState() => _PhaseDialState();
}

class _PhaseDialState extends State<PhaseDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    // The painter's `reduce` flag collapses the animation to the final state
    // when motion is reduced; otherwise the controller drives the dot's
    // travel to its place.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final length = widget.cycleLength ?? 0;
    final day = widget.cycleDay;
    final cream = widget.onHero ? widget.fill : widget.fill;
    final usable = length >= 10 && day != null;

    // The redesign caps the wheel at 60 ticks for readability.
    final n = usable ? math.min(length, 60) : 0;
    // The redesign draws this wheel at 292pt on a 390pt phone — 75% of the
    // width. It cannot exceed that share, or on a 412pt screen it grows with
    // the phone and the hero swamps the page, which is the "too zoomed in"
    // feeling. Bounded by the screen, not just by a percentage of text size.
    final screen = MediaQuery.sizeOf(context).width;
    final size = (widget.diameter * textScale.clamp(1.0, 1.4))
        .clamp(120.0, screen * 0.75)
        .toDouble();

    final resolvedDay = usable ? day.clamp(1, length) : 1;
    final todayIdx = usable
        ? math.min(n - 1, ((resolvedDay - 1) / length * n).floor())
        : 0;
    final todayPhase = usable
        ? PhaseDial.phaseForDay(resolvedDay, length, widget.bleedDays)
        : '';
    final target = usable ? ((todayIdx + 0.5) / n) * 2 * math.pi : 0.0;

    return Semantics(
      container: true,
      label: day == null
          ? '${widget.label}. No phase for today.'
          : '${widget.label}, day ${cycleCountPhrase(cycleDay: day, cycleLength: length)}',
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _TickWheelPainter(
                    size: size,
                    n: n,
                    length: length,
                    bleed: widget.bleedDays,
                    todayIdx: todayIdx,
                    todayPhase: todayPhase,
                    cream: cream,
                    dotAngle: _controller,
                    targetAngle: target,
                    reduce: ElaraMotion.reduceMotion(context),
                  ),
                ),
              ),
              SizedBox(
                width: size * 0.62,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MoonGlyph(
                      phaseFraction: PhaseDial.moonFractionFor(
                        widget.phaseKey,
                        cycleDay: widget.cycleDay,
                        cycleLength: widget.cycleLength,
                      ),
                      size: size * 0.20,
                      lit: cream,
                      shadow: cream.withValues(alpha: 0.16),
                    ),
                    SizedBox(height: size * 0.03),
                    Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type
                          .display(cream, size: 35)
                          .copyWith(height: 1.0),
                    ),
                    if (day != null) ...[
                      SizedBox(height: size * 0.02),
                      Text(
                        // Not "Day $day of $length": past the estimate the
                        // denominator is the thing that ran out, and the hero
                        // already says how late that left her.
                        'Day ${cycleCountPhrase(cycleDay: day, cycleLength: length)}',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type
                            .caption(cream.withValues(alpha: 0.8))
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

class _TickWheelPainter extends CustomPainter {
  _TickWheelPainter({
    required this.size,
    required this.n,
    required this.length,
    required this.bleed,
    required this.todayIdx,
    required this.todayPhase,
    required this.cream,
    required this.dotAngle,
    required this.targetAngle,
    required this.reduce,
  });

  final double size;
  final int n;
  final int length;
  final int bleed;
  final int todayIdx;
  final String todayPhase;
  final Color cream;
  final Animation<double> dotAngle;
  final double targetAngle;
  final bool reduce;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final c = size / 2;
    final r = c - 22;
    final dotR = r + 17;

    if (n <= 0) return;

    // The dot angle: animate from 0 to the target, so it travels to its
    // place when the screen opens (the redesign's spring-in dot).
    final t = reduce ? 1.0 : dotAngle.value;
    final angle = targetAngle * t;

    for (var i = 0; i < n; i++) {
      final th = ((i + 0.5) / n) * 2 * math.pi;
      final d = (i / n * length).floor() + 1;
      final inPhase = PhaseDial.phaseForDay(d, length, bleed) == todayPhase;
      final elapsed = i <= todayIdx;
      final isToday = i == todayIdx;
      final len = isToday ? 24 : (inPhase ? 17 : 10);
      final r2 = r - len;
      final sx = math.sin(th);
      final sy = -math.cos(th);
      final op = isToday
          ? 1.0
          : elapsed
          ? (inPhase ? 0.95 : 0.62)
          : (inPhase ? 0.5 : 0.24);
      canvas.drawLine(
        Offset(c + r * sx, c + r * sy),
        Offset(c + r2 * sx, c + r2 * sy),
        Paint()
          ..color = cream.withValues(alpha: op)
          ..strokeWidth = isToday ? 4 : (inPhase ? 3.4 : 2.6)
          ..strokeCap = StrokeCap.round,
      );
    }

    // Today's dot: a filled circle plus a faint ring, at the travelled angle.
    final dx = c + dotR * math.sin(angle);
    final dy = c - dotR * math.cos(angle);
    canvas.drawCircle(Offset(dx, dy), 4.5, Paint()..color = cream);
    canvas.drawCircle(
      Offset(dx, dy),
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = cream.withValues(alpha: 0.35),
    );
  }

  @override
  bool shouldRepaint(covariant _TickWheelPainter old) =>
      old.size != size ||
      old.n != n ||
      old.length != length ||
      old.bleed != bleed ||
      old.todayIdx != todayIdx ||
      old.todayPhase != todayPhase ||
      old.cream != cream ||
      old.targetAngle != targetAngle ||
      old.reduce != reduce;
}
