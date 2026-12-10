import 'package:elara_app/data/partner_topics.dart';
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
  }) => selectPartnerTopics(
    cycleMode: cycleMode,
    daysSinceBirth: daysSinceBirth,
    weeksSinceLoss: weeksSinceLoss,
    hasChildren: hasChildren,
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
