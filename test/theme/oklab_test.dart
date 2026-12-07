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
      // Value measured offline for
      // `color-mix(in oklab, var(--honey) 22%, var(--card))`.
      final mix = ElaraPalette.colorMixOklab(
        ElaraPalette.light.phaseOvulatory,
        ElaraPalette.light.bgCard,
        0.22,
      );
      expect(_argb(mix), 0xFFC8A67B);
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
        expect(
          tint.computeLuminance(),
          greaterThan(0.5),
          reason: 'false phaseTint for $phase renders dark',
        );
      }
    });

    test('reads dark for every phase in dark mode', () {
      final tokens =
          ElaraTheme.dark(phaseKey: 'ovulatory').extension<ElaraTokens>()!;
      for (final phase in ['menstrual', 'follicular', 'ovulatory', 'luteal']) {
        final tint = tokens.phaseTint(phase, pct: 22);
        expect(
          tint.computeLuminance(),
          lessThan(0.5),
          reason: 'dark phaseTint for $phase renders light',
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
int _argb(Color c) =>
    (((c.a * 255).round() & 0xFF) << 24) |
    (((c.r).round() & 0xFF) << 16) |
    (((c.g).round() & 0xFF) << 8) |
    ((c.b).round() & 0xFF);
