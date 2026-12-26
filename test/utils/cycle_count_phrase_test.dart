import 'package:elara_app/utils/phase_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

/// The day counter had two opposite bugs, both from the same missing rule: the
/// hero clamped a past-estimate day back into the length it had outgrown
/// ("Day 29 of 29" under "1 day late"), and the calendar's day panel did not
/// clamp at all ("day 30 of 29"). The engine reports an unbounded `cycleDay`
/// because it deliberately will not wrap a cycle that has no recorded start.
void main() {
  group('cycleCountPhrase', () {
    test('inside the estimate the denominator is kept', () {
      expect(cycleCountPhrase(cycleDay: 1, cycleLength: 29), '1 of 29');
      expect(cycleCountPhrase(cycleDay: 14, cycleLength: 29), '14 of 29');
      expect(cycleCountPhrase(cycleDay: 29, cycleLength: 29), '29 of 29');
    });

    test('past the estimate the count continues and the promise goes', () {
      // Every day the late state can name: the day after the estimate is a
      // 30 on a 29-day pattern, and nothing said anywhere in the app may
      // pretend it is a 29, or a 30-of-29.
      expect(cycleCountPhrase(cycleDay: 30, cycleLength: 29), '30');
      expect(cycleCountPhrase(cycleDay: 41, cycleLength: 29), '41');
      expect(cycleCountPhrase(cycleDay: 368, cycleLength: 29), '368');
    });

    test('with no length there is nothing to promise', () {
      expect(cycleCountPhrase(cycleDay: 12, cycleLength: null), '12');
      expect(cycleCountPhrase(cycleDay: 12, cycleLength: 0), '12');
    });

    test('no date prints a count larger than its own denominator', () {
      // The property form, over the domain the hero can actually reach: eleven
      // lengths, four hundred days.
      for (final length in [15, 21, 24, 26, 28, 29, 30, 32, 35, 40, 60]) {
        for (var day = 1; day <= 400; day++) {
          final phrase = cycleCountPhrase(cycleDay: day, cycleLength: length);
          if (!phrase.contains(' of ')) continue;
          final shownLength = int.parse(phrase.split(' of ').last);
          final shownDay = int.parse(phrase.split(' of ').first);
          expect(
            shownDay,
            lessThanOrEqualTo(shownLength),
            reason:
                'day $day of a $length-day cycle printed "$phrase": a count '
                'past the length it claims to end at',
          );
        }
      }
    });

    test('the count is never lost, only the denominator', () {
      // The clamp this replaces did not just drop "of N", it rewrote the day to
      // N. The number she reads has to survive every branch.
      for (final length in [21, 28, 29, 35]) {
        for (var day = 1; day <= 200; day++) {
          final phrase = cycleCountPhrase(cycleDay: day, cycleLength: length);
          expect(
            phrase.startsWith('$day'),
            isTrue,
            reason: 'day $day of a $length cycle came back as "$phrase"',
          );
        }
      }
    });
  });
}
