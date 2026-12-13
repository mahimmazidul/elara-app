import 'package:flutter_test/flutter_test.dart';

import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/utils/phase_timeline.dart';

/// A cycle that has run past its predicted length - the state a woman sees the
/// day her period does not arrive.
///
/// Reported from the phone: on 13 December, with an estimate of 3 December,
/// Today showed a near-white hero with "Not classified" and the count painted
/// in cream on cream. Two separate faults met on that one card:
///
///  1. `heroFill` fell through to `textPrimary` for the `unknown` phase key,
///     which is near-white in dark mode and near-black in light, while the
///     hero's ink is `onHero` - cream in dark mode. Cream on near-white is
///     unreadable, and it happened exactly when the card matters most.
///
///  2. The engine's classification (`unknown`) was printed as the phase name,
///     so ten days late read "Not classified · Day 29 of 29" - which tells her
///     the app has no idea, when what it knows is precise: the luteal phase is
///     still running.
///
/// These tests are cheap and static, which is the point: the hero's colours and
/// copy are decided in one file and there is no reason to boot a whole screen to
/// prove a colour is not near-white.
void main() {
  test('a late cycle keeps a phase colour, never the page ink', () {
    const tokens = ElaraTokens(
      palette: ElaraPalette.dark,
      typography: ElaraTypography(),
      isDark: true,
    );
    final unknown = tokens.heroFill('unknown');

    // It must not be the fall-through. `textPrimary` in dark mode is near-white;
    // painting the hero with it is what made the card unreadable.
    expect(
      unknown,
      isNot(tokens.palette.textPrimary),
      reason:
          'an overdue cycle must not fall through to textPrimary: that is the '
          'near-white slab the report came from',
    );
    // And it is the luteal colour, because that is the phase still running.
    expect(unknown, tokens.palette.heroLuteal);
  });

  test('every phase key resolves to a saturated hero fill', () {
    for (final tokens in <ElaraTokens>[
      const ElaraTokens(
        palette: ElaraPalette.light,
        typography: ElaraTypography(),
        isDark: false,
      ),
      const ElaraTokens(
        palette: ElaraPalette.dark,
        typography: ElaraTypography(),
        isDark: true,
      ),
    ]) {
      for (final key in <String>[
        'menstrual',
        'follicular',
        'ovulatory',
        'luteal',
        'unknown',
      ]) {
        final fill = tokens.heroFill(key);
        // A hero fill is a deep colour: its luminance is well below the paper
        // both themes use for the page. A pale fill means cream-on-cream.
        expect(
          fill.computeLuminance(),
          lessThan(0.7),
          reason:
              'heroFill("$key") is too pale to carry cream ink '
              '(luminance ${fill.computeLuminance().toStringAsFixed(2)})',
        );
      }
    }
  });

  test('the hero says the phase, not the engine\'s "unknown"', () {
    // Ten days late - and the due day itself, which had the same problem: the
    // engine classifies both as `unknown` and the label for that is "Not
    // classified". The card must say the phase instead.
    expect(
      heroPhaseLabel(cycleRanOut: true, engineLabel: 'Not classified'),
      'Luteal',
    );
    expect(heroPhaseKey(cycleRanOut: true, engineKey: 'unknown'), 'luteal');

    // A cycle that is on time is left exactly as the engine classified it: the
    // override exists for lateness only, not as a general relabelling.
    expect(
      heroPhaseLabel(cycleRanOut: false, engineLabel: 'Ovulatory'),
      'Ovulatory',
    );
    expect(
      heroPhaseKey(cycleRanOut: false, engineKey: 'ovulatory'),
      'ovulatory',
    );
  });
}
