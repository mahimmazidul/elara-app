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
      // Every key the hero can actually be handed, which now includes the late
      // state: `heroPhaseKey` returns it past the grace window, and if it fell
      // through to `textPrimary` the reported cream-on-cream slab would be back
      // under a new name.
      for (final key in <String>[
        'menstrual',
        'follicular',
        'ovulatory',
        'luteal',
        'unknown',
        latePeriodPhaseKey,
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

  test('a late cycle keeps the luteal word only while a corpus luteum could '
      'explain it', () {
    // The bug these cases pin down: the override used to be
    // `daysUntilNextPeriod <= 0`, which stays true for as long as a period goes
    // unlogged. Sixty days later the hero still said "Luteal", so a woman
    // entering different dates saw one phase no matter what she entered.
    //
    // Every case the rule names, not a representative two: on time, the due day,
    // each end of the grace window, and past it.
    const onTime = [14, 3, 1];
    for (final days in onTime) {
      expect(
        heroPhaseLabel(daysUntilNextPeriod: days, engineLabel: 'Ovulatory'),
        'Ovulatory',
        reason: 'a cycle $days days from its estimate is left as classified',
      );
      expect(
        heroPhaseKey(daysUntilNextPeriod: days, engineKey: 'ovulatory'),
        'ovulatory',
      );
    }

    // Due today through a week late: still the same cycle, and the luteal phase
    // is what is running. The due day is included because the engine classifies
    // it as `unknown` too, which used to print "Not classified" over "Due
    // today".
    for (final days in [0, -1, -latePhaseGraceDays]) {
      expect(
        heroPhaseLabel(
          daysUntilNextPeriod: days,
          engineLabel: 'Not classified',
        ),
        'Luteal',
        reason: '$days days from the estimate must read as a phase',
      );
      expect(
        heroPhaseKey(daysUntilNextPeriod: days, engineKey: 'unknown'),
        'luteal',
      );
    }

    // Past the window the app has no basis for a phase name, and - the part the
    // original comment had backwards - it is probably not luteal at all. A
    // period that does not arrive usually means ovulation was late or did not
    // happen, which puts the extra days in the follicular half. So the app says
    // the one thing it knows, and presents a state rather than a phase.
    for (final days in [-(latePhaseGraceDays + 1), -15, -30, -300]) {
      final label = heroPhaseLabel(
        daysUntilNextPeriod: days,
        engineLabel: 'Not classified',
      );
      expect(
        label,
        'Period late',
        reason: '$days days late must not name a phase',
      );
      expect(
        heroPhaseKey(daysUntilNextPeriod: days, engineKey: 'unknown'),
        latePeriodPhaseKey,
        reason:
            '$days days late must present as the late state, not as a phase',
      );
    }

    // The two properties the reports came from, asserted over the whole domain
    // rather than at sampled points: the old label is gone, and the label is not
    // a constant.
    // Sweep every reachable state. The engine's label is paired the way the
    // engine actually pairs it: it returns `unknown` - "Not classified" - on the
    // day a cycle runs past its predicted length and every day after, and a real
    // phase name while the cycle is inside its length. Passing "Not classified"
    // for an on-time date would be testing a state that cannot occur.
    String engineLabelFor(int days) =>
        days <= 0 ? 'Not classified' : 'Ovulatory';
    final labels = <String>{
      for (var days = -120; days <= 40; days++)
        heroPhaseLabel(
          daysUntilNextPeriod: days,
          engineLabel: engineLabelFor(days),
        ),
    };
    expect(
      labels,
      isNot(contains('Not classified')),
      reason:
          'the words that came back from the phone report: no date may print '
          'the engine\'s internal "unknown" as a phase name',
    );
    expect(
      labels.length,
      greaterThan(1),
      reason:
          'the phase label cannot be the same word for every date - that '
          'is the report. Was: $labels',
    );
    // The bound is derived from the engine's own model, not picked: the estimate
    // sits at modelledLutealDays after ovulation, so only the days up to
    // maxNormalLutealDays can still honestly be called luteal.
    expect(latePhaseGraceDays, maxNormalLutealDays - modelledLutealDays);
    expect(latePhaseGraceDays, lessThan(7));
    // And the luteal claim is bounded to its window, not spread over the sweep:
    // due day plus one week, eight dates out of a hundred and sixty-one.
    final lutealDays = [
      for (var days = -120; days <= 40; days++)
        if (heroPhaseLabel(
              daysUntilNextPeriod: days,
              engineLabel: 'Not classified',
            ) ==
            'Luteal')
          days,
    ];
    expect(
      lutealDays.length,
      latePhaseGraceDays + 1,
      reason:
          '"Luteal" must cover the due day plus exactly the grace window, '
          'not every day a period goes unlogged. Was: $lutealDays',
    );
    // Ascending sweep, so the window arrives oldest-first: the seven days past
    // the estimate, then the estimate itself.
    expect(
      lutealDays,
      List.generate(latePhaseGraceDays + 1, (i) => i - latePhaseGraceDays),
    );
  });

  test('her own answer retires the grace window', () {
    // The grace window is a statement about the app's confidence, not about her
    // body. It exists because "fourteen days past a modelled ovulation" is an
    // inference from a population range, and a one-day-late period is ordinary
    // inside that range. She has just said there is no blood. An observation from
    // the person whose body it is outranks a range, so the page stops hedging -
    // this is what "ask her and follow the answer" has to mean, or the question is
    // decoration.
    for (final days in [-1, -2, -3, -15, -300]) {
      expect(
        heroPhaseKey(
          daysUntilNextPeriod: days,
          engineKey: 'luteal',
          attestedAbsent: true,
        ),
        latePeriodPhaseKey,
        reason:
            '$days days past the estimate with her saying no period is late',
      );
      expect(
        heroPhaseLabel(
          daysUntilNextPeriod: days,
          engineLabel: 'Luteal',
          attestedAbsent: true,
        ),
        'Period late',
        reason: '$days days: the word has to follow the key',
      );
    }

    // The due day stays unlate, and for a physiological reason rather than a
    // product one: a period due today that has not started this morning is
    // normal. It keeps a phase word there, which is also what stops the engine's
    // "Not classified" reaching her on the day the app should be most useful.
    expect(
      heroPhaseKey(
        daysUntilNextPeriod: 0,
        engineKey: 'unknown',
        attestedAbsent: true,
      ),
      'luteal',
    );
    expect(
      heroPhaseLabel(
        daysUntilNextPeriod: 0,
        engineLabel: 'Not classified',
        attestedAbsent: true,
      ),
      'Luteal',
    );

    // Still ahead of the estimate: her answer is about today, not a prophecy, so
    // nothing moves.
    for (final days in [1, 3, 14]) {
      expect(
        heroPhaseKey(
          daysUntilNextPeriod: days,
          engineKey: 'follicular',
          attestedAbsent: true,
        ),
        'follicular',
        reason: '$days days early is not late, answered or not',
      );
    }

    // With no answer the constant is all the app has, and it behaves exactly as
    // before: asserted so the fallback cannot drift into being the rule again.
    expect(
      heroPhaseKey(daysUntilNextPeriod: -1, engineKey: 'luteal'),
      'luteal',
    );
    expect(
      heroPhaseKey(
        daysUntilNextPeriod: -1,
        engineKey: 'luteal',
        attestedAbsent: false,
      ),
      'luteal',
    );
    expect(
      latePhaseGraceDays,
      greaterThan(0),
      reason:
          'a zero-width fallback would make her answer the only rule, and '
          'the question is not always on screen',
    );

    // Property form over the whole domain: answered, the luteal word survives on
    // exactly one date (the due day), and the engine's internal word never
    // surfaces.
    final labelsAttested = [
      for (var days = -120; days <= 40; days++)
        heroPhaseLabel(
          daysUntilNextPeriod: days,
          engineLabel: days <= 0 ? 'Not classified' : 'Ovulatory',
          attestedAbsent: true,
        ),
    ];
    expect(
      labelsAttested.where((label) => label == 'Luteal').length,
      1,
      reason:
          'only the due day may still read as a phase once she has answered',
    );
    expect(
      labelsAttested,
      isNot(contains('Not classified')),
      reason: 'answering must not reopen the bug this file exists for',
    );
  });
}
