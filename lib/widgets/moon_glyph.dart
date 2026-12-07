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
    // A direct transcription of the prototype's MoonGlyph SVG path:
    //   M c,(c-r) A r,r 0 0 1 c,(c+r) A rx,r 0 0 sweep c,(c-r) Z
    // i.e. the right semicircle plus a *terminator ellipse* of half-width
    // rx = r*|cos 2*pi*f|, closing back to the top. The previous version
    // recomputed the arc's centre and sweep from scratch and produced a
    // lens/disc that filled the whole glyph at the ovulatory fraction, so the
    // hero showed a plain circle instead of a waxing half moon.
    final c = size.shortestSide / 2;
    final r = c - 1.25;
    final centre = Offset(c, c);

    // The unlit disc, at 14% like the SVG's opacity.
    canvas.drawCircle(centre, r, Paint()..color = shadow);

    final f = ((phaseFraction % 1) + 1) % 1;
    final waning = f >= 0.5;
    final f2 = waning ? 1 - f : f;
    final cosA = math.cos(2 * math.pi * f2);
    final rx = r * cosA.abs();

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: centre, radius: r)));
    if (waning) {
      canvas.translate(c * 2, 0);
      canvas.scale(-1, 1);
    }
    final path = Path()
      ..moveTo(c, c - r)
      // right semicircle, top to bottom (sweep flag 1)
      ..arcToPoint(Offset(c, c + r), radius: Radius.circular(r), clockwise: true)
      // terminator ellipse, bottom back to top; sweep 0 widens toward +x = 0
      ..arcToPoint(
        Offset(c, c - r),
        radius: Radius.elliptical(rx, r),
        clockwise: cosA <= 0,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = lit);
    canvas.restore();

    if (solid) return;
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = outline.withValues(alpha: 0.5),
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
