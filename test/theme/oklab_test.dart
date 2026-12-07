import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Oklab maths behind every tint in the app.
///
/// `ElaraPalette.oklabMix` is the native equivalent of the prototype's
/// `color-mix(in oklab, dye p%, card)`. Two things had gone wrong with it:
///
///  1. it never crossed the sRGB transfer function, and
///  2. its inverse matrix was not the inverse of its forward matrix.
///
/// Either one alone is enough to push a tint out of gamut, where it clamps —
/// which is how phase-tinted calendar cells rendered pure black and the
/// insights chart bands rendered as a black slab.
///
/// These are round-trip and identity assertions, not golden screenshots: they
/// fail for the right reason and don't depend on font rendering.
void main() {
  group('oklab round-trip', () {
    test('every palette colour maps to itself', () {
      final colours = <String, Color>{
        'bgPrimary': ElaraPalette.light.bgPrimary,
        'bgCard': ElaraPalette.light.bgCard,
        'textPrimary': ElaraPalette.light.textPrimary,
        'menstrual': ElaraPalette.light.phaseMenstrual,
        'follicular': ElaraPalette.light.phaseFollicular,
        'ovulatory': ElaraPalette.light.phaseOvulatory,
        'luteal': ElaraPalette.light.phaseLuteal,
        'heroMenstrual': ElaraPalette.light.heroMenstrual,
        'heroFollicular': ElaraPalette.light.heroFollicular,
        'heroOvulatory': ElaraPalette.light.heroOvulatory,
        'heroLuteal': ElaraPalette.light.heroLuteal,
        'accentSoft': ElaraPalette.light.accentSoft,
      };

      for (final entry in colours.entries) {
        // Mixing a colour with itself is the identity, and it runs the full
        // encode -> oklab -> decode path.
        final round = ElaraPalette.oklabMix(
          entry.value,
          entry.value,
          0.0,
        );
        expect(
          _argb(round),
          _argb(entry.value),
          reason: '${entry.key} did not survive an oklab round-trip',
        );
      }
    });

    test('black and white survive too', () {
      for (final c in [const Color(0xFF000000), const Color(0xFFFFFFFF)]) {
        final round = ElaraPalette.oklabMix(c, c, 0.5);
        expect(_argb(round), _argb(c));
      }
    });
  });

  group('oklab mix', () {
    test('stays inside the gamut', () {
      final dyes = [
        ElaraPalette.light.phaseMenstrual,
        ElaraPalette.light.phaseFollicular,
        ElaraPalette.light.phaseOvulatory,
        ElaraPalette.light.phaseLuteal,
      ];
      for (final dye in dyes) {
        for (final pct in [0.0, 0.06, 0.16, 0.22, 0.5, 1.0]) {
          final mixed = ElaraPalette.colorMixOklab(
            dye,
            ElaraPalette.light.bgCard,
            pct,
          );
          // A tint of a light card must never come out darker than the dye
          // itself: that is exactly the failure mode the clamp produced.
          expect(
            mixed.computeLuminance(),
            greaterThan(0.0),
            reason: 'dye $dye at $pct collapsed to black',
          );
          expect(mixed.a, 1.0);
        }
      }
    });

    test('22% of a dye over card lands where color-mix does', () {
      // `color-mix(in oklab, var(--honey) 22%, var(--card))` resolves to
      // #F0E5D6 — a barely-there warm wash, which is what the prototype's
      // calendar cells actually look like. (The inverted weight used to
      // produce a near-solid #B88E56-ish block here.)
      final mix = ElaraPalette.colorMixOklab(
        ElaraPalette.light.phaseOvulatory,
        ElaraPalette.light.bgCard,
        0.22,
      );
      expect(_argb(mix), 0xFFF0E5D6);
    });

    test('a tint is always lighter than a straight fill', () {
      final fill = ElaraPalette.light.phaseOvulatory;
      final tint = ElaraPalette.colorMixOklab(
        fill,
        ElaraPalette.light.bgCard,
        0.22,
      );
      expect(
        tint.computeLuminance(),
        greaterThan(fill.computeLuminance()),
      );
    });

    test('a smaller dye share is a lighter tint', () {
      // The calendar paints projected days at 6% and recorded phase days at
      // 22%; a projected day must read *fainter*. The inverted weight made it
      // the darker of the two.
      final faint = ElaraPalette.colorMixOklab(
        ElaraPalette.light.phaseOvulatory,
        ElaraPalette.light.bgCard,
        0.06,
      );
      final strong = ElaraPalette.colorMixOklab(
        ElaraPalette.light.phaseOvulatory,
        ElaraPalette.light.bgCard,
        0.22,
      );
      expect(
        faint.computeLuminance(),
        greaterThan(strong.computeLuminance()),
      );
    });
  });

  group('phaseTint on ElaraTokens', () {
    test('reads light for every phase in light mode', () {
      final tokens = ElaraTheme.light(phaseKey: 'ovulatory')
          .extension<ElaraTokens>()!;
      for (final phase in ['menstrual', 'follicular', 'ovulatory', 'luteal']) {
        final tint = tokens.phaseTint(phase, pct: 22);
        // Measured: 0.790-0.794 against a card of 0.985. A wrong mix lands
        // near 0.0 (black) or out past the raw dye at ~0.30, so this window
        // catches both failure modes while leaving room for rounding.
        expect(
          tint.computeLuminance(),
          inInclusiveRange(0.74, 0.85),
          reason: 'light phaseTint for $phase is outside the soft-wash band',
        );
      }
    });

    test('reads dark for every phase in dark mode', () {
      final tokens =
          ElaraTheme.dark(phaseKey: 'ovulatory').extension<ElaraTokens>()!;
      for (final phase in ['menstrual', 'follicular', 'ovulatory', 'luteal']) {
        final tint = tokens.phaseTint(phase, pct: 22);
        // Measured: 0.028 against a dark card of 0.007.
        expect(
          tint.computeLuminance(),
          inInclusiveRange(0.008, 0.07),
          reason: 'dark phaseTint for $phase is outside the soft-wash band',
        );
      }
    });
  });

  group('selection chrome is phase-independent', () {
    test('accentSoft is the same in every phase', () {
      final seen = <int>{};
      for (final phase in ['menstrual', 'follicular', 'ovulatory', 'luteal']) {
        final tokens = ElaraTheme.light(phaseKey: phase)
            .extension<ElaraTokens>()!;
        seen.add(_argb(tokens.accentSoft));
      }
      expect(seen, hasLength(1));
      expect(seen.single, 0xFFEBE4D8);
    });

    test('accent still follows the phase', () {
      final ovulatory = ElaraTheme.light(phaseKey: 'ovulatory')
          .extension<ElaraTokens>()!;
      final menstrual = ElaraTheme.light(phaseKey: 'menstrual')
          .extension<ElaraTokens>()!;
      expect(_argb(ovulatory.accent), isNot(_argb(menstrual.accent)));
    });
  });
}

/// Pack a colour into a single comparable int, without depending on whether
/// this Flutter version exposes `Color.r/.g/.b` as 0..255 doubles or 0..1.
/// (`lib/` already calls `.r/.g/.b/.a * 255`, so the 0..255 form is the one in
/// play, and `withValues` — newer API — is used throughout as well.)
int _argb(Color c) {
  // `Color.r/.g/.b/.a` are 0..1 doubles on current Flutter, so they have to be
  // scaled back to bytes. Rounding them raw packs *every* colour to
  // 0xFF000000, which makes this helper silently compare black to black.
  int ch(double v) => (v * 255).round() & 0xFF;
  return (ch(c.a) << 24) | (ch(c.r) << 16) | (ch(c.g) << 8) | ch(c.b);
}
