import 'dart:math' as math;

import 'package:elara_app/utils/moon_phase.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Moon's elongation, pinned against the web prototype's implementation
/// (`src/domain/moon.ts`, Meeus ch. 47 largest terms + low-precision Sun).
///
/// The pre-existing tests only assert that the fraction stays inside 0..1 and
/// that a couple of well-known dates land roughly right, which is why a wrong
/// trig argument survived in the series: `0.658314 * sin(D)` instead of
/// `sin(2D)`. That is the third-largest term of the Moon's mean longitude, so
/// losing it skews the elongation by up to ~1.16 degrees — enough to move a
/// day across a phase boundary and to disagree with the reference app.
///
/// These expected values come from the TypeScript implementation evaluated at
/// local noon UTC, to three decimal places.
void main() {
  group('elongation matches the reference implementation', () {
    // date (UTC noon) -> elongation in degrees, from the prototype.
    const cases = <String, double>{
      '2024-09-03': 4.59, // two days before the new moon of 2024-09-03
      '2024-08-19': 176.26, // the full moon of August 2024
      '2024-09-18': 185.55, // and the one in September, just past full
      '2026-01-15': 322.72,
      '2026-03-03': 180.17,
      '2026-06-20': 72.88,
      '2026-12-07': 343.02,
    };

    cases.forEach((key, expected) {
      test(key, () {
        final parts = key.split('-').map(int.parse).toList();
        final phase =
            MoonPhase.forDate(DateTime.utc(parts[0], parts[1], parts[2], 12));
        expect(
          phase.elongationDegrees,
          closeTo(expected, 0.01),
          reason: 'elongation for $key drifted from the reference',
        );
      });
    });
  });

  group('the named phase is stable across the whole cycle', () {
    test('every day of a decade names a phase, and neighbouring days agree', () {
      final epoch = DateTime.utc(2025, 1, 1, 12);
      var previous = MoonPhase.forDate(epoch.subtract(const Duration(days: 1)));
      for (var d = 0; d < 3650; d++) {
        final date = epoch.add(Duration(days: d));
        final phase = MoonPhase.forDate(date);
        expect(phase.phaseFraction, inInclusiveRange(0.0, 1.0));
        expect(phase.name, isNotEmpty);

        // The fraction advances by a mean of 1/29.53 a day, but the Moon's
        // elongation rate genuinely varies: the series produces daily steps
        // between about 0.030 and 0.040. Anything outside that, once the
        // new-moon wrap is unwound, means the series went unstable.
        var step = phase.phaseFraction - previous.phaseFraction;
        if (step < -0.5) step += 1;
        if (step > 0.5) step -= 1;
        expect(
          step,
          inInclusiveRange(0.028, 0.042),
          reason: 'unnatural jump on ${date.toIso8601String()}',
        );
        previous = phase;
      }
    });
  });

  group('illumination agrees with the fraction', () {
    test('illumination tracks (1 - cos(fraction*2pi)) / 2', () {
      for (var d = 0; d < 400; d++) {
        final phase =
            MoonPhase.forDate(DateTime.utc(2026, 1, 1, 12).add(Duration(days: d)));
        final fromFraction =
            (1 - math.cos(phase.phaseFraction * 2 * math.pi)) / 2;
        expect(phase.illumination, closeTo(fromFraction, 1e-9));
      }
    });

    test('waxing means lit on the right, waning on the left', () {
      // fraction < 0.5 is waxing, and the glyph draws its lit limb on the right
      // for waxing and mirrors it for waning. Guards the MoonGlyph contract.
      // 2026-06-20 sits at f=0.202 (waxing); 2026-03-03 sits at f=0.5005,
      // just past full, so it is waning. Same lunation is not required — only
      // that one reads waxing and the other waning.
      expect(MoonPhase.forDate(DateTime.utc(2026, 6, 20, 12)).isWaxing, isTrue);
      expect(MoonPhase.forDate(DateTime.utc(2026, 3, 3, 12)).isWaxing, isFalse);
    });
  });
}
