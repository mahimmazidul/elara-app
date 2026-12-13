import 'package:elara_core/elara_core.dart' as core;
import 'package:elara_app/utils/phase_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stepping the calendar back a month turned the whole grid "Not classified".
///
/// The timeline was anchored to one date - the most recent recorded start - and
/// every day before it fell out of range and came back as `unknown`. So the
/// previous month, which contained a period the app had recorded months
/// earlier, rendered as a blank, unclassified month. That was the report:
/// "I selected previous month, and it shows this."
///
/// With the recorded starts in hand, a day is placed in the cycle that was
/// actually running when it happened. Only days before the first period the app
/// ever saw stay unknown, which is the truth about them.
void main() {
  // 10 December 2026 is "today"; the app has four recorded starts behind it.
  final today = DateTime(2026, 12, 10);
  final starts = [
    DateTime(2026, 8, 1),
    DateTime(2026, 8, 29),
    DateTime(2026, 9, 27),
    DateTime(2026, 10, 26),
    DateTime(2026, 11, 24),
  ];

  PhaseTimeline timeline() => PhaseTimeline(
    lastPeriodStart: starts.last,
    knownStarts: starts,
    cycleLength: 28,
    periodDuration: 5,
    today: today,
  );

  test('a day two months back is in the cycle that was running then', () {
    // 30 October 2026 sits two days into the cycle that began on 27 September.
    final day = timeline().dayFor(DateTime(2026, 10, 30));
    expect(
      day.phase,
      isNot(core.CyclePhase.unknown),
      reason:
          'a day inside a recorded cycle must not come back "Not classified": '
          'this is exactly the previous-month report',
    );
    expect(day.label, isNot('Not classified'));
    expect(day.cycleDay, 5, reason: 'day 5 of the cycle that began 26 Oct');
  });

  test('a recorded start in a previous month is still a recorded start', () {
    final day = timeline().dayFor(DateTime(2026, 9, 27));
    expect(day.isRecorded, isTrue);
    expect(day.cycleDay, 1, reason: 'the first day of a cycle');
    expect(day.phase, isNot(core.CyclePhase.unknown));
  });

  test('the day before the very first recorded period is unknown', () {
    final day = timeline().dayFor(DateTime(2026, 7, 20));
    expect(day.phase, core.CyclePhase.unknown);
    expect(
      day.isRecorded,
      isFalse,
      reason: 'nothing happened in the app before the first record',
    );
  });

  test('a day in a recorded cycle is recorded; a future day is not', () {
    // Inside the cycle that began 24 Nov and behind today: it happened, and the
    // cycle it happened in is on record.
    expect(timeline().dayFor(DateTime(2026, 12, 5)).isRecorded, isTrue);
    expect(timeline().dayFor(DateTime(2026, 11, 26)).isRecorded, isTrue);
    // Inside the same cycle but still in the future: the cycle is real, the day
    // has not happened.
    expect(timeline().dayFor(DateTime(2026, 12, 20)).isRecorded, isFalse);
  });

  test(
    'a timeline with no history still classifies forward from its anchor',
    () {
      final bare = PhaseTimeline(
        lastPeriodStart: starts.last,
        cycleLength: 28,
        today: today,
      );
      final day = bare.dayFor(DateTime(2026, 11, 28));
      expect(day.phase, isNot(core.CyclePhase.unknown));
      expect(day.isRecorded, isTrue);
    },
  );
}
