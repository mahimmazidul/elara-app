import 'package:elara_app/data/partner_topics.dart';
import 'package:elara_app/utils/voice.dart';
import 'package:elara_app/utils/phase_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

/// "cycle mode changes the ways to help, ways to avoid changes too with their
/// respective info, don't just put everything at once there."
///
/// The lead topic is a property of the app's state, decided in one function, so
/// these pin the rule rather than the widget.
void main() {
  PartnerTopicSelection pick({
    String cycleMode = 'predicting',
    int? daysSinceBirth,
    int? weeksSinceLoss,
    bool hasChildren = false,
    String? phaseKey,
  }) => selectPartnerTopics(
    cycleMode: cycleMode,
    daysSinceBirth: daysSinceBirth,
    weeksSinceLoss: weeksSinceLoss,
    hasChildren: hasChildren,
    phaseKey: phaseKey,
  );

  test('every topic still exists and is reachable', () {
    expect(partnerTopics.length, 4);
    expect(partnerTopics.map((t) => t.key).toSet(), {
      'contraception',
      'bath',
      'loss',
      'newborn',
    });
    // Each has both halves and says where it comes from - a card with no source
    // line is the thing this app should never ship.
    for (final topic in partnerTopics) {
      expect(topic.doThis, isNotEmpty, reason: topic.key);
      expect(topic.avoid, isNotEmpty, reason: topic.key);
      expect(topic.source, isNotEmpty, reason: topic.key);
    }
  });

  test('hormonal contraception leads with contraception', () {
    expect(pick(cycleMode: 'hormonalContraception').lead.key, 'contraception');
  });

  test('a recent loss outranks everything else', () {
    expect(
      pick(weeksSinceLoss: 3, cycleMode: 'hormonalContraception').lead.key,
      'loss',
    );
    // Past the window it stops leading.
    expect(pick(weeksSinceLoss: 30).lead.key, isNot('loss'));
  });

  test('a recent birth leads with the first weeks', () {
    expect(pick(daysSinceBirth: 20, weeksSinceLoss: 40).lead.key, 'newborn');
    expect(pick(daysSinceBirth: 300).lead.key, isNot('newborn'));
  });

  test('the fallback is the one that applies to everyone', () {
    expect(pick().lead.key, 'bath');
  });

  test('the phase decides what leads, and bleeding leads with the bath', () {
    // "keep them specific per phase".
    expect(pick(phaseKey: 'menstrual').lead.key, 'bath');
    expect(pick(phaseKey: 'ovulatory').lead.key, 'contraception');
    expect(pick(phaseKey: 'follicular').lead.key, 'contraception');
    expect(pick(phaseKey: 'luteal').lead.key, 'contraception');
  });

  test('all four phases are distinguishable on the page', () {
    // What this pins, and why it exists. The first version of
    // `partnerPhaseTopicOrder` held follicular, ovulatory and luteal as three
    // byte-identical lists, so the section was phase-specific for one phase out
    // of four - and every test still passed, because the tests only ever
    // compared menstrual against ovulatory. A rule that is claimed for four
    // cases has to be checked against four cases.
    final selections = [
      for (final key in ['menstrual', 'follicular', 'ovulatory', 'luteal'])
        pick(phaseKey: key),
    ];

    final names = [for (final s in selections) s.phaseName];
    expect(names.toSet().length, 4, reason: '$names');

    final timings = [for (final s in selections) s.phaseTiming];
    expect(timings.toSet().length, 4, reason: '$timings');

    final reasons = [for (final s in selections) s.reason];
    expect(reasons.toSet().length, 4, reason: '$reasons');
  });

  test('a late period is a state, and it is not dressed up as a phase', () {
    // The physiology behind this entry: because the luteal phase is the fixed
    // half of the cycle, a period that is late by more than a couple of days
    // usually means ovulation was late or did not happen - so the app must not
    // keep calling it luteal, and must not keep ordering advice as if the
    // fertile window had closed.
    final late = pick(phaseKey: latePeriodPhaseKey);

    // It is not a phase, so no phase name or timing is invented for it.
    expect(partnerPhaseTopicOrder.containsKey(latePeriodPhaseKey), isFalse);
    expect(late.phaseName, isNull);
    expect(late.phaseTiming, isNull);

    // It leads the question a late period actually raises, and says why.
    expect(late.lead.key, 'contraception');
    expect(
      late.reason,
      Voice.say(partnerLateTopicReason),
      reason: 'the reason line arrives in the voice of the build',
    );
    expect(late.onScreen.map((t) => t.key).toList(), ['contraception', 'bath']);

    // And it is not merely the luteal ordering under a new name: a luteal
    // selection names a phase, this one does not.
    final luteal = pick(phaseKey: 'luteal');
    expect(luteal.reason, isNot(late.reason));
    expect(luteal.phaseName, isNotNull);

    // A life state still outranks the state, as it outranks a phase.
    expect(
      pick(phaseKey: latePeriodPhaseKey, weeksSinceLoss: 3).lead.key,
      'loss',
    );
  });

  test('the topic order differs by bleeding, and says so deliberately', () {
    // Narrower than "every phase is different", and that is the honest claim:
    // two of the four standing topics are ever phase-relevant. Pinned so a
    // future edit cannot quietly turn this into a rule it does not have.
    expect(pick(phaseKey: 'menstrual').onScreen.map((t) => t.key), [
      'bath',
      'contraception',
    ]);
    for (final key in ['follicular', 'ovulatory', 'luteal']) {
      expect(pick(phaseKey: key).onScreen.map((t) => t.key), [
        'contraception',
        'bath',
      ], reason: key);
    }
    // A grief or newborn card is a life state, never a phase's opinion.
    for (final key in ['menstrual', 'follicular', 'ovulatory', 'luteal']) {
      expect(
        pick(phaseKey: key).onScreen.map((t) => t.key),
        isNot(contains('loss')),
        reason: key,
      );
    }
  });

  test('a phase that changes the lead also explains itself', () {
    expect(pick(phaseKey: 'menstrual').reason, contains('bleeding'));
    expect(
      pick(phaseKey: 'ovulatory').reason,
      contains('fertile window'),
      reason: 'the reason must match the topic it justifies',
    );
  });

  test('a life state still outranks the phase, and drops the reason line', () {
    final selection = pick(phaseKey: 'ovulatory', weeksSinceLoss: 2);
    expect(selection.lead.key, 'loss');
    // No cycle explanation is offered for a card that moved because of a loss.
    expect(selection.reason, isNull);
  });

  test('advice is on the page rather than one card deep', () {
    final selection = pick(phaseKey: 'menstrual');
    // "bring them on screen in the front, nobody wants to go deep there".
    expect(selection.onScreen, isNotEmpty);
    expect(selection.onScreen.first.key, selection.lead.key);
    // Two, not four: the same request said do not put everything there at once.
    expect(selection.onScreen.length, 2);
    expect(
      selection.onScreen.first.doThis,
      isNotEmpty,
      reason: 'the lead carries the points that get printed on Today',
    );
  });

  test(
    'nothing known keeps the old fallback and the whole shelf reachable',
    () {
      final selection = pick();
      expect(selection.lead.key, 'bath');
      expect(selection.reason, isNull);
      expect(selection.phaseName, isNull);
      expect(selection.rest.length, partnerTopics.length - 1);
      expect(selection.rest.map((t) => t.key), isNot(contains('bath')));
    },
  );

  test('the lead is never repeated in the rest', () {
    for (final mode in ['predicting', 'hormonalContraception', 'paused']) {
      final selection = pick(cycleMode: mode);
      expect(
        selection.rest.map((t) => t.key),
        isNot(contains(selection.lead.key)),
        reason: mode,
      );
      expect(selection.rest.length, partnerTopics.length - 1);
    }
  });
}
