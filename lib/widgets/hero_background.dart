import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/elara_theme.dart';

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
    // The linear gradient: phase hero at the top, darkened toward the bottom.
    final linear = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        base,
        Color.alphaBlend(const Color(0x33000000), base),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), Paint()..shader = linear);

    // The radial highlight: phase hero mixed toward white, centred at the
    // top (50% horizontally, -8% vertically), fading out by 62%.
    final highlight = RadialGradient(
      center: Alignment.topCenter,
      radius: (size.height * 0.62).clamp(1.0, double.infinity),
      colors: [
        Color.alphaBlend(
          Colors.white.withValues(alpha: highlightAlpha),
          base,
        ),
        const Color(0x00000000),
      ],
      stops: const [0.0, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..shader = highlight,
    );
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
        var freq = 1.0;
        for (var oct = 0; oct < 2; oct++) {
          final n = (rand.nextDouble() * 2 - 1) * amp;
          v += n;
          amp *= 0.5;
          freq *= 2;
        }
        // Map -1..1 to 0..255, centred on mid-grey, written as RGBA.
        final val = ((v / 2 + 0.5).clamp(0.0, 1.0) * 255).round();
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

  static const int _tile = 160;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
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
