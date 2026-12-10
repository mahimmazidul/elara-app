import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/primitives.dart';

/// The redesign's charts, ported from plain SVG to CustomPainter. They draw
/// the data and nothing else: one lollipop per cycle, the estimators as dots
/// on a shared scale, and the heat line with phase tints behind it.

const double _cw = 340;
const double _lh = 196;
const double _lTop = 30;
const double _lBottom = 34;
const double _lLeft = 6;
const double _lRight = 34;

const double _hw = 340;
const double _hh = 176;
const double _hTop = 14;
const double _hBottom = 26;
const double _hLeft = 4;
const double _hRight = 34;

class LengthChart extends StatelessWidget {
  const LengthChart({
    super.key,
    required this.items,
    required this.mean,
    required this.sd,
    this.phase = 'follicular',
  });
  final List<({String label, int days})> items;
  final double mean;
  final double sd;

  /// Which phase's colour the band and dots take. The prototype uses
  /// `var(--phase)` — today's — so this is not a fixed accent.
  final String phase;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    if (items.length < 2) {
      return const EmptyState(
        title: 'Not enough cycles yet',
        message: 'Two completed cycles are needed before a trend means anything.',
      );
    }
    return SizedBox(
      height: _lh,
      child: LayoutBuilder(builder: (context, constraints) {
        final scale = constraints.maxWidth / _cw;
        // The chart is a CustomPaint that repaints independently of the
        // surrounding card and the scroll view. Without a RepaintBoundary
        // its repaint cascades to the whole scroll subtree on every frame
        // the parent rebuilds — a major source of jank on the Insights
        // scroll. The boundary isolates it to its own raster cache.
        return RepaintBoundary(
          child: CustomPaint(
            size: Size(constraints.maxWidth, _lh),
            painter: _LengthPainter(
              items: items,
              mean: mean,
              sd: sd,
              scale: scale,
              hero: tokens.heroFill(phase),
              ink: tokens.textPrimary,
              ink2: tokens.textSecondaryStrong,
              ink3: tokens.textSecondary,
            phaseTint: tokens.phaseTint(phase, pct: 16),
          ),
        ),
      );
      }),
    );
  }
}

class _LengthPainter extends CustomPainter {
  _LengthPainter({
    required this.items,
    required this.mean,
    required this.sd,
    required this.scale,
    required this.hero,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.phaseTint,
  });
  final List<({String label, int days})> items;
  final double mean;
  final double sd;
  final double scale;
  final Color hero;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color phaseTint;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    final w = _cw * s;
    final h = _lh * s;
    final top = _lTop * s;
    final bottom = _lBottom * s;
    final left = _lLeft * s;
    final right = _lRight * s;
    final devMax = max(
      items.map((i) => (i.days - mean).abs()).reduce(max),
      sd,
    );
    final half = max(3, devMax.ceil() + 1);
    double y(num v) =>
        top + ((mean + half - v) / (2 * half)) * (h - top - bottom);
    double x(int i) => left + ((i + 0.5) / items.length) * (w - left - right);
    final bandTop = y(mean + sd);
    final bandH = y(mean - sd) - bandTop;

    canvas.save();
    canvas.scale(s, s);
    // SD band.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(_lLeft, bandTop / s, _cw - _lLeft - _lRight, bandH / s),
        Radius.circular(10),
      ),
      Paint()..color = phaseTint,
    );
    // Mean line (drawn dashed below).
    final meanPaint = Paint()
      ..color = ink3
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    // A dashed mean line, matching the prototype's 4-4 cap. `drawPath` with a
    // plain Paint draws it solid, so dashes are laid out by hand.
    final dashY = y(mean) / s;
    const dashOn = 4.0;
    const dashOff = 4.0;
    for (var dx = _lLeft; dx < _cw - _lRight; dx += dashOn + dashOff) {
      final end = dx + dashOn;
      canvas.drawLine(
        Offset(dx, dashY),
        Offset(end > _cw - _lRight ? _cw - _lRight : end, dashY),
        meanPaint,
      );
    }
    // Axis label.
    final label = TextPainter(
      text: TextSpan(
        text: mean.toStringAsFixed(1),
        style: _labelStyle(ink3, 11, FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(_cw - _lRight + 6, y(mean) / s - 8));
    label.dispose();
    // The top and bottom of the scale, e.g. "32" and "26". The prototype
    // draws these at mean+half and mean-half in ink-3; the port had only the
    // mean, so the dots floated without a scale to read them against.
    for (final bound in [mean + half, mean - half]) {
      final bt = TextPainter(
        text: TextSpan(
          text: '${bound.round()}',
          style: _labelStyle(ink3, 10.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      bt.paint(canvas, Offset(_cw - _lRight + 6, y(bound) / s - 6));
      bt.dispose();
    }
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final up = item.days >= mean;
      // Stem.
      canvas.drawLine(
        Offset(x(i) / s, y(mean) / s),
        Offset(x(i) / s, y(item.days) / s),
        Paint()..color = ink2..strokeWidth = 2..strokeCap = StrokeCap.round,
      );
      // Dot.
      canvas.drawCircle(Offset(x(i) / s, y(item.days) / s), 7, Paint()..color = hero);
      // Value label.
      final vt = TextPainter(
        text: TextSpan(
          text: '${item.days}',
          style: _labelStyle(ink, 12.5, FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // -15 / +26 are the prototype's offsets relative to the *centre* of a
      // 7px dot. Painting the text's top-left at that offset instead put the
      // glyph 15px above the centre, which is inside the dot: the labels
      // collided with their own markers in the render. The dot radius plus a
      // 4px gap is what the numbers describe, so the text box is positioned
      // from its top edge going up, and its top going down.
      final dy = up
          ? y(item.days) / s - 7 - 4 - vt.height
          : y(item.days) / s + 7 + 4;
      vt.paint(canvas, Offset(x(i) / s - vt.width / 2, dy));
      vt.dispose();
      // Month label.
      final lt = TextPainter(
        text: TextSpan(
          text: item.label,
          style: _labelStyle(ink3, 11.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lt.paint(canvas, Offset(x(i) / s - lt.width / 2, _lh - 8));
      lt.dispose();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LengthPainter old) =>
      old.items != items ||
      old.mean != mean ||
      old.sd != sd ||
      old.scale != scale ||
      old.hero != hero ||
      old.phaseTint != phaseTint ||
      old.ink != ink;
}

class EstimatorRows extends StatelessWidget {
  const EstimatorRows({
    super.key,
    required this.estimators,
    required this.fused,
  });
  final List<({String label, String? note, double days})> estimators;
  final int fused;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final vals = [
      for (final e in estimators) e.days,
      fused.toDouble(),
    ];
    final lo = vals.reduce(min).floor() - 2;
    final hi = vals.reduce(max).ceil() + 2;
    double pos(double v) => ((v - lo) / (hi - lo)) * 100;

    Widget row(String label, String? note, double v, {bool strong = false}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: ElaraSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: type.bodyStrong(
                          tokens.textPrimary,
                          size: strong ? 16 : 15,
                        ),
                      ),
                      if (note != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          note,
                          style: type.caption(tokens.textSecondaryStrong, size: 12.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '${v.toStringAsFixed(strong ? 0 : 1)} ',
                  style: type.bodyStrong(tokens.textPrimary, size: 15),
                ),
                Text(
                  'days',
                  style: type.caption(tokens.textSecondaryStrong, size: 12),
                ),
              ],
            ),
            const SizedBox(height: ElaraSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 8,
                color: tokens.track,
                child: Align(
                  alignment: Alignment(pos(v) / 100 - 0.5, 0),
                  child: Container(
                    width: strong ? 18 : 14,
                    height: strong ? 18 : 14,
                    decoration: BoxDecoration(
                      color: strong ? tokens.heroFill('follicular') : tokens.textSecondaryStrong,
                      shape: BoxShape.circle,
                      border: strong
                          ? Border.all(color: tokens.bgCard, width: 4)
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in estimators) row(e.label, e.note, e.days),
        Container(
          height: 1,
          color: tokens.divider,
          margin: const EdgeInsets.only(bottom: ElaraSpacing.lg),
        ),
        row('Fused estimate', 'Rounded to a whole day', fused.toDouble(), strong: true),
      ],
    );
  }
}

class HeatChart extends StatelessWidget {
  const HeatChart({
    super.key,
    required this.history,
    required this.phaseAt,
    required this.todayKey,
  });
  final List<({String date, double heatIndex})> history;
  final String Function(String date) phaseAt;
  final String todayKey;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    if (history.length < 2) {
      return const EmptyState(
        title: 'No climate history yet',
        message: 'Heat index is recorded as the app is used each day. Come back after a few days.',
      );
    }
    return SizedBox(
      height: _hh,
      child: LayoutBuilder(builder: (context, constraints) {
        final scale = constraints.maxWidth / _hw;
        // RepaintBoundary for the same reason as the length chart: the
        // heat chart is an independently-repainting CustomPaint, and
        // without the boundary its repaint cascades through the whole
        // Insights scroll on every parent rebuild.
        return RepaintBoundary(
          child: CustomPaint(
            size: Size(constraints.maxWidth, _hh),
            painter: _HeatPainter(
              history: history,
              phaseAt: phaseAt,
              todayKey: todayKey,
              scale: scale,
              ink: tokens.textPrimary,
              ink2: tokens.textSecondaryStrong,
              ink3: tokens.textSecondary,
              phaseTint: (k) => tokens.phaseTint(k, pct: 20),
              phaseHero: tokens.heroFill('follicular'),
              card: tokens.bgCard,
            ),
          ),
        );
      }),
    );
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter({
    required this.history,
    required this.phaseAt,
    required this.todayKey,
    required this.scale,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.phaseTint,
    required this.phaseHero,
    required this.card,
  });
  final List<({String date, double heatIndex})> history;
  final String Function(String date) phaseAt;
  final String todayKey;
  final double scale;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color Function(String k) phaseTint;
  final Color phaseHero;
  final Color card;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    final w = _hw * s;
    final h = _hh * s;
    final top = _hTop * s;
    final bottom = _hBottom * s;
    final left = _hLeft * s;
    final right = _hRight * s;
    final vals = history.map((e) => e.heatIndex).toList();
    final lo = (vals.reduce(min) - 2).floor();
    final hi = (vals.reduce(max) + 2).ceil();
    final n = history.length;
    final bw = (w - left - right) / n;
    double x(int i) => left + (i + 0.5) * bw;
    double y(double v) => top + ((hi - v) / (hi - lo)) * (h - top - bottom);

    canvas.save();
    canvas.scale(s, s);
    // Phase tint rects behind.
    for (var i = 0; i < n; i++) {
      final p = phaseAt(history[i].date);
      if (p != 'unknown') {
        canvas.drawRect(
          Rect.fromLTWH(_hLeft + i * bw / s, _hTop, bw / s + 0.5, _hh - _hTop - _hBottom),
          Paint()..color = phaseTint(p),
        );
      }
    }
    // Area fill.
    final path = Path()
      ..moveTo(x(0) / s, y(history[0].heatIndex) / s);
    for (var i = 1; i < n; i++) {
      path.lineTo(x(i) / s, y(history[i].heatIndex) / s);
    }
    path
      ..lineTo(x(n - 1) / s, (_hh - _hBottom) / s)
      ..lineTo(x(0) / s, (_hh - _hBottom) / s)
      ..close();
    canvas.drawPath(path, Paint()..color = ink.withValues(alpha: 0.07));
    // Line.
    final linePath = Path()
      ..moveTo(x(0) / s, y(history[0].heatIndex) / s);
    for (var i = 1; i < n; i++) {
      linePath.lineTo(x(i) / s, y(history[i].heatIndex) / s);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = ink
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    // Today marker.
    final ti = history.indexWhere((e) => e.date == todayKey);
    if (ti >= 0) {
      canvas.drawLine(
        Offset(x(ti) / s, _hTop / s),
        Offset(x(ti) / s, (_hh - _hBottom) / s),
        Paint()
          ..color = ink.withValues(alpha: 0.5)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );
      canvas.drawCircle(
        Offset(x(ti) / s, y(history[ti].heatIndex) / s),
        5,
        Paint()..color = phaseHero,
      );
      canvas.drawCircle(
        Offset(x(ti) / s, y(history[ti].heatIndex) / s),
        5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = card,
      );
    }
    // Axis labels.
    final hiT = TextPainter(
      text: TextSpan(text: '$hi°', style: _labelStyle(ink3, 10.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    hiT.paint(canvas, Offset(_hw - _hRight + 6, _hTop + 8 - 10));
    hiT.dispose();
    final loT = TextPainter(
      text: TextSpan(text: '$lo°', style: _labelStyle(ink3, 10.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    loT.paint(canvas, Offset(_hw - _hRight + 6, _hh - _hBottom - 10));
    loT.dispose();
    final firstLabel = TextPainter(
      text: TextSpan(text: _fmtDM(history.first.date), style: _labelStyle(ink3, 11.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    firstLabel.paint(canvas, Offset(_hLeft, _hh - 6 - 10));
    firstLabel.dispose();
    final todayLabel = TextPainter(
      text: TextSpan(text: 'Today', style: _labelStyle(ink3, 11.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    todayLabel.paint(canvas, Offset(_hw - _hRight - todayLabel.width, _hh - 6 - 10));
    todayLabel.dispose();
    canvas.restore();
  }

  static String _fmtDM(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return key;
    return '${_monthShort(int.parse(parts[1]))} ${int.parse(parts[2])}';
  }

  static String _monthShort(int m) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[m - 1];
  }

  @override
  bool shouldRepaint(covariant _HeatPainter old) =>
      old.history != history ||
      old.todayKey != todayKey ||
      old.scale != scale ||
      old.ink != ink;
}

/// A `TextSpan` style for text drawn inside a `CustomPainter`.
///
/// These painters lay text out by hand, so they get a bare `TextStyle` rather
/// than the theme's `ElaraTypography`. A bare `TextStyle` has no `fontFamily`,
/// so it falls back to the platform default — in the headless screenshot
/// renderer that is the test font, which draws every glyph as a filled box.
/// The chart axis labels and value callouts were rendering as black squares
/// for exactly this reason.
TextStyle _labelStyle(Color color, double size, [FontWeight weight = FontWeight.w500]) {
  return TextStyle(
    fontFamily: ElaraTypography.activeFamily,
    fontFamilyFallback: ElaraTypography.activeFallbacks,
    fontWeight: weight,
    fontSize: size,
    color: color,
    fontFeatures: ElaraTypography.tabularFigures,
  );
}
