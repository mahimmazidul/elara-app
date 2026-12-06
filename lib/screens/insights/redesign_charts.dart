import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/primitives.dart';

/// The redesign's charts, ported from plain SVG to CustomPainter. They draw
/// the data and nothing else: one lollipop per cycle, the estimators as dots
/// on a shared scale, and the heat line with phase tints behind it.

class LengthChart extends StatelessWidget {
  const LengthChart({
    super.key,
    required this.items,
    required this.mean,
    required this.sd,
  });
  final List<({String label, int days})> items;
  final double mean;
  final double sd;

  static const double _w = 340;
  static const double _h = 196;
  static const double _top = 30;
  static const double _bottom = 34;
  static const double _left = 6;
  static const double _right = 34;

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
      height: _h,
      child: LayoutBuilder(builder: (context, constraints) {
        final scale = constraints.maxWidth / _w;
        return CustomPaint(
          size: Size(constraints.maxWidth, _h),
          painter: _LengthPainter(
            items: items,
            mean: mean,
            sd: sd,
            scale: scale,
            hero: tokens.heroFill('follicular'),
            ink: tokens.textPrimary,
            ink2: tokens.textSecondaryStrong,
            ink3: tokens.textSecondary,
            phase: tokens.phaseFill('follicular'),
            phaseTint: tokens.phaseTint('follicular', pct: 16),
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
    required this.phase,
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
  final Color phase;
  final Color phaseTint;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    final w = _w * s;
    final h = _h * s;
    final top = _top * s;
    final bottom = _bottom * s;
    final left = _left * s;
    final right = _right * s;
    final devMax = math.max(
      items.map((i) => math.abs(i.days - mean)).reduce(math.max),
      sd,
    );
    final half = math.max(3, math.ceil(devMax) + 1);
    final y = (v) =>
        top + ((mean + half - v) / (2 * half)) * (h - top - bottom);
    final x = (i) => left + ((i + 0.5) / items.length) * (w - left - right);
    final bandTop = y(mean + sd);
    final bandH = y(mean - sd) - bandTop;

    canvas.save();
    canvas.scale(s, s);
    // SD band.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(_left, bandTop / s, _w - _left - _right, bandH / s),
        10,
      ),
      Paint()..color = phaseTint.withValues(alpha: 1),
    );
    // Mean dashed line.
    final meanPaint = Paint()
      ..color = ink3
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final dash = Path()
      ..moveTo(_left, y(mean) / s)
      ..lineTo(_w - _right, y(mean) / s);
    canvas.drawPath(dash, meanPaint);
    // Axis labels.
    final label = TextPainter(
      text: TextSpan(
        text: mean.toStringAsFixed(1),
        style: const TextStyle(color: Color(0xFF5F5A53), fontSize: 11, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(_w - _right + 6, y(mean) / s - 8));
    label.dispose();
    for (final item in items) {
      final i = items.indexOf(item);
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
          style: const TextStyle(color: Color(0xFF231D1A), fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      vt.paint(canvas, Offset(x(i) / s - vt.width / 2, y(item.days) / s + (up ? -15 : 26)));
      vt.dispose();
      // Month label.
      final lt = TextPainter(
        text: TextSpan(
          text: item.label,
          style: const TextStyle(color: Color(0xFF5F5A53), fontSize: 11.5),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lt.paint(canvas, Offset(x(i) / s - lt.width / 2, _h - 8));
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
    final lo = math.floor(vals.reduce(math.min)) - 2;
    final hi = math.ceil(vals.reduce(math.max)) + 2;
    double pos(double v) => ((v - lo) / (hi - lo)) * 100;

    Widget row(
      String label,
      String? note,
      double v, {
      bool strong = false,
    }) {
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

  static const double _w = 340;
  static const double _h = 176;
  static const double _top = 14;
  static const double _bottom = 26;
  static const double _left = 4;
  static const double _right = 34;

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
      height: _h,
      child: LayoutBuilder(builder: (context, constraints) {
        final scale = constraints.maxWidth / _w;
        return CustomPaint(
          size: Size(constraints.maxWidth, _h),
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

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale;
    final w = _w * s;
    final h = _h * s;
    final top = _top * s;
    final bottom = _bottom * s;
    final left = _left * s;
    final right = _right * s;
    final vals = history.map((e) => e.heatIndex).toList();
    final lo = math.floor(vals.reduce(math.min) - 2);
    final hi = math.ceil(vals.reduce(math.max) + 2);
    final n = history.length;
    final bw = (w - left - right) / n;
    double x(int i) => left + (i + 0.5) * bw;
    double y(double v) => top + ((hi - v) / (hi - lo)) * (h - top - bottom);

    canvas.save();
    canvas.scale(s, s);
    // Phase tint rects behind.
    for (var i = 0; i < n; i++) {
      final p = phaseAt(history[i].date);
      if (p != null && p != 'unknown') {
        canvas.drawRect(
          Rect.fromLTWH(
            _left + i * bw / s,
            _top,
            bw / s + 0.5,
            _h - _top - _bottom,
          ),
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
      ..lineTo(x(n - 1) / s, (_h - _bottom) / s)
      ..lineTo(x(0) / s, (_h - _bottom) / s)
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
        Offset(x(ti) / s, _top / s),
        Offset(x(ti) / s, (_h - _bottom) / s),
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
          ..color = const Color(0xFFFFFEFB),
      );
    }
    // Axis labels.
    final hiT = TextPainter(
      text: TextSpan(text: '$hi°', style: const TextStyle(color: Color(0xFF8B857C), fontSize: 10.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    hiT.paint(canvas, Offset(_w - _right + 6, _top + 8 - 10));
    hiT.dispose();
    final loT = TextPainter(
      text: TextSpan(text: '$lo°', style: const TextStyle(color: Color(0xFF8B857C), fontSize: 10.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    loT.paint(canvas, Offset(_w - _right + 6, _h - _bottom - 10));
    loT.dispose();
    final firstLabel = TextPainter(
      text: TextSpan(text: _fmtDM(history.first.date), style: const TextStyle(color: Color(0xFF5F5A53), fontSize: 11.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    firstLabel.paint(canvas, Offset(_left, _h - 6 - 10));
    firstLabel.dispose();
    final todayLabel = TextPainter(
      text: TextSpan(text: 'Today', style: const TextStyle(color: Color(0xFF5F5A53), fontSize: 11.5)),
      textDirection: TextDirection.ltr,
    )..layout();
    todayLabel.paint(canvas, Offset(_w - _right - todayLabel.width, _h - 6 - 10));
    todayLabel.dispose();
    canvas.restore();
  }

  static String _fmtDM(String key) {
    // key is YYYY-MM-DD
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
