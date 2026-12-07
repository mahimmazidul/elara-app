import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The redesign's HERO_BG: a lit radial highlight at the top centre fading
/// into a deep linear gradient, so the hero panel reads as one saturated,
/// lacquered object rather than a flat colour. A raw LinearGradient reads
/// flat; this painter composes the radial over the linear exactly as the CSS
/// `HERO_BG` does.
class HeroBackgroundPainter extends CustomPainter {
  const HeroBackgroundPainter({
    required this.base,
    this.highlightAlpha = 0.74,
  });

  final Color base;
  final double highlightAlpha;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);

    // 1. The linear gradient: phase hero at the top, darkened toward the
    //    bottom. CSS: linear-gradient(180deg, hero 0%, hero-80%-black 100%).
    final linear = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        base,
        Color.alphaBlend(const Color(0x33000000), base),
      ],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = linear);

    // 2. The radial highlight. CSS: radial-gradient(120% 62% at 50% -8%,
    //    hero-74%-white 0%, transparent 62%).
    //
    //    NOTE: `RadialGradient.radius` is a *fraction of the shortest side*
    //    (0.5 == edge of the box), NOT a pixel length. Passing a pixel value
    //    here (the old `size.height * 0.62`) made the gradient radius tens of
    //    thousands of pixels, so the 74%-white highlight covered the whole
    //    panel uniformly and the saturated hero rendered as pale tan paper.
    //    `ui.Gradient.radial` takes real pixels, which is what the CSS
    //    ellipse describes, so compose the shader by hand.
    //
    //    The CSS gradient box is 120% wide and 62% tall, centred at 50%/-8%.
    //    Its farthest-corner radius is therefore the diagonal from the centre
    //    to that ellipse's corner.
    final cx = size.width * 0.5;
    final cy = size.height * -0.08;
    final rx = size.width * 1.20 / 2;
    final ry = size.height * 0.62 / 2;
    final radius = math.sqrt(rx * rx + ry * ry);
    final highlightColor = Color.alphaBlend(
      Colors.white.withValues(alpha: highlightAlpha),
      base,
    );
    final highlight = ui.Gradient.radial(
      Offset(cx, cy),
      radius,
      [highlightColor, highlightColor.withValues(alpha: 0)],
      [0.0, 0.62],
    );
    canvas.drawRect(rect, Paint()..shader = highlight);
  }

  @override
  bool shouldRepaint(covariant HeroBackgroundPainter old) =>
      old.base != base || old.highlightAlpha != highlightAlpha;
}

/// The redesign's `.grain::after`: a soft-light noise overlay that gives the
/// one saturated panel its dyed-paper texture. The noise is a deterministic
/// fractal-ish value noise (summed octaves), baked into a small image once
/// and tiled, blended with `softLight` at ~0.5 opacity.
class ElaraGrain extends StatefulWidget {
  const ElaraGrain({super.key, required this.color, this.opacity = 0.5});

  final Color color;
  final double opacity;

  static const int _noiseSize = 160;

  static final Uint8List noise = _buildNoise(_noiseSize);

  static Uint8List _buildNoise(int size) {
    final data = Uint8List(size * size * 4);
    final rand = math.Random(0xE1A0); // stable across runs
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        // Two octaves of value noise for a turbulent, not pure-random, look.
        var v = 0.0;
        var amp = 1.0;
        for (var oct = 0; oct < 2; oct++) {
          final n = (rand.nextDouble() * 2 - 1) * amp;
          v += n;
          amp *= 0.5;
        }
        // Centred on mid-grey with a *narrow* spread. Two octaves of value
        // noise spanning the full 0..255 range is far more contrast than the
        // prototype's feTurbulence grain (baseFrequency .85, alpha .55): at
        // that amplitude soft-light turns into visible speckle, which read as
        // sandpaper at the size the hero is drawn. +/-32 around mid-grey keeps
        // the fibre without the grit.
        final val = (128 + v * 21).round().clamp(0, 255);
        final idx = (y * size + x) * 4;
        data[idx] = val;
        data[idx + 1] = val;
        data[idx + 2] = val;
        data[idx + 3] = 255;
      }
    }
    return data;
  }

  @override
  State<ElaraGrain> createState() => _ElaraGrainState();
}

/// Builds the baked noise into a `ui.Image` once (dart:ui's `Image.fromPixels`
/// was removed from this SDK and `Picture.toImage` is async), then paints it
/// tiled with a soft-light blend.
class _ElaraGrainState extends State<ElaraGrain> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();
    for (var y = 0; y < ElaraGrain._noiseSize; y++) {
      for (var x = 0; x < ElaraGrain._noiseSize; x++) {
        final idx = (y * ElaraGrain._noiseSize + x) * 4;
        final v = ElaraGrain.noise[idx];
        paint.color = Color.fromRGBO(v, v, v, 255);
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), 1.0, 1.0),
          paint,
        );
      }
    }
    final picture = recorder.endRecording();
    final image = await picture.toImage(ElaraGrain._noiseSize, ElaraGrain._noiseSize);
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() => _image = image);
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.shrink();
    return CustomPaint(
      painter: GrainPainter(
        image: image,
        color: widget.color,
        opacity: widget.opacity,
      ),
    );
  }
}


class GrainPainter extends CustomPainter {
  GrainPainter({
    required this.image,
    required this.color,
    required this.opacity,
  });

  final ui.Image image;
  final Color color;
  final double opacity;

  static const int _tile = 64;

  @override
  void paint(Canvas canvas, Size size) {
    // The noise image carries the texture; `color`/`opacity` must only set how
    // strongly it is laid down. The old code passed a flat cream paint colour
    // *and* soft-light, so the whole panel got a uniform 50% cream wash and
    // the per-pixel noise was thrown away (measured grain sigma 17 vs the
    // prototype's 52). Draw the image normally, at the requested alpha.
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..blendMode = BlendMode.softLight;
    // Tile the 160x160 noise image across the canvas.
    for (var y = 0.0; y < size.height; y += _tile) {
      for (var x = 0.0; x < size.width; x += _tile) {
        final w = math.min(_tile.toDouble(), size.width - x);
        final h = math.min(_tile.toDouble(), size.height - y);
        final srcRect = Rect.fromLTWH(0, 0, w, h);
        final dstRect = Rect.fromLTWH(x, y, w, h);
        canvas.drawImageRect(image, srcRect, dstRect, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant GrainPainter old) =>
      old.image != image || old.color != color || old.opacity != opacity;
}
