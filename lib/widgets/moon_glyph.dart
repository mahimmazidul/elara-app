import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme/elara_theme.dart';

class MoonGlyph extends StatelessWidget {
  const MoonGlyph({
    super.key,
    required this.phaseFraction,
    this.size = 18,
    this.lit,
    this.shadow,
    this.solid = false,
  });
  final double phaseFraction;
  final double size;

  final Color? lit;

  final Color? shadow;
  final bool solid;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return CustomPaint(
      size: Size.square(size),
      painter: _MoonPainter(
        phaseFraction: phaseFraction,
        lit: lit ?? tokens.accent,
        shadow: shadow ?? tokens.moonGlow,
        outline: tokens.textSecondaryStrong,
        solid: solid,
      ),
    );
  }
}

class _MoonPainter extends CustomPainter {
  _MoonPainter({
    required this.phaseFraction,
    required this.lit,
    required this.shadow,
    required this.outline,
    this.solid = false,
  });
  final double phaseFraction;
  final Color lit;
  final Color shadow;
  final Color outline;
  final bool solid;
  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 0.75;

    canvas.drawCircle(centre, radius, Paint()..color = shadow);
    final f = phaseFraction % 1.0;
    if (f > 0.001 && f < 0.999) {
      canvas.save();

      final mirrored = f > 0.5;
      final effective = mirrored ? 1 - f : f;
      if (mirrored) {
        canvas.translate(centre.dx * 2, 0);
        canvas.scale(-1, 1);
      }
      final path = Path()
        ..addArc(
          Rect.fromCircle(center: centre, radius: radius),
          -math.pi / 2,
          math.pi,
        );

      final terminatorX = radius * math.cos(2 * math.pi * effective);
      final sweep = terminatorX >= 0 ? -math.pi : math.pi;
      path.addArc(
        Rect.fromCenter(
          center: centre,
          width: terminatorX.abs() * 2,
          height: radius * 2,
        ),
        math.pi / 2,
        sweep,
      );
      path.close();
      canvas.drawPath(path, Paint()..color = lit);
      canvas.restore();
    } else if (f >= 0.999) {
      canvas.drawCircle(centre, radius, Paint()..color = lit);
    }
    if (solid) return;
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = outline.withValues(alpha: 0.45),
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) =>
      old.phaseFraction != phaseFraction ||
      old.lit != lit ||
      old.shadow != shadow ||
      old.outline != outline ||
      old.solid != solid;
}
