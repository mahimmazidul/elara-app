import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Button doesn't work" - the Move date button, on a day of a period that was
/// not its first day.
///
/// A five-day period puts five days on the calendar, and every one of them
/// offers the record actions. `entryOn` matches the *start date only*, so on day
/// three it returned null, `_moveStart` returned early with no message, and the
/// button was indistinguishable from a dead one.
void main() {
  CycleProvider providerWith(List<CycleEntry> cycles) {
    final provider = CycleProvider.forTesting(cycles: cycles);
    return provider;
  }

  final start = DateTime(2026, 12, 2);
  final fiveDay = CycleEntry(startDate: start, duration: 5);

  test('the start date is covered by its own period', () {
    final cycles = providerWith([fiveDay]);
    expect(cycles.entryCovering(start)?.startDate, DateTime(2026, 12, 2));
  });

  test('every day inside the period is covered', () {
    final cycles = providerWith([fiveDay]);
    for (var offset = 0; offset < 5; offset++) {
      final day = start.add(Duration(days: offset));
      expect(
        cycles.entryCovering(day)?.startDate,
        DateTime(2026, 12, 2),
        reason: 'day $offset of the period must resolve to the period',
      );
    }
  });

  test('the day after the period ends resolves to nothing', () {
    final cycles = providerWith([fiveDay]);
    expect(cycles.entryCovering(start.add(const Duration(days: 5))), isNull);
  });

  test('the day before the period starts resolves to nothing', () {
    final cycles = providerWith([fiveDay]);
    expect(
      cycles.entryCovering(start.subtract(const Duration(days: 1))),
      isNull,
    );
  });

  test('a period with no length recorded still owns its start day', () {
    final cycles = providerWith([CycleEntry(startDate: start)]);
    expect(cycles.entryCovering(start)?.startDate, start);
    // And only that day, because there is no known length to extend into.
    expect(cycles.entryCovering(start.add(const Duration(days: 1))), isNull);
  });

  test('entryOn still means "the start date", so nothing that relied on it '
      'changes behaviour', () {
    final cycles = providerWith([fiveDay]);
    expect(cycles.entryOn(start), isNotNull);
    expect(cycles.entryOn(start.add(const Duration(days: 2))), isNull);
  });
}
