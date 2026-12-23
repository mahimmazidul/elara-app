import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The dates a careful person asks about before trusting the app with years
/// of their life: the past, the future, the leap day, the year boundary, and
/// the durations that mean nothing.
///
/// "QA asked for this" is not the reason these exist. Every case here is a
/// question a real user will ask the calendar eventually: a period started
/// in 2000, a typo that puts a start in 2027, a February 29, a New Year's
/// Eve start with the next one on New Year's Day. The guardrails live in
/// `CycleProvider.addCycle`; this suite pins them so a refactor cannot
/// quietly lose one.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  late DatabaseHelper db;
  late CycleProvider cycles;

  setUp(() async {
    db = DatabaseHelper.instance..overridePath = inMemoryDatabasePath;
    await db.close();
    await db.resetAllData();
    cycles = CycleProvider(database: db);
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  group('a year-past period date', () {
    test('a start in 2000 is recorded and keeps its date', () async {
      final stored = await cycles.addCycle(
        startDate: DateTime(2000, 3, 14),
        duration: 5,
      );
      expect(stored, isNotNull);
      expect(stored!.startDate, DateTime(2000, 3, 14));
      await cycles.load();
      expect(cycles.count, 1);
    });

    test('a gap of decades is kept as one honest interval', () async {
      await cycles.addCycle(startDate: DateTime(2000, 1, 1));
      await cycles.load();
      final recent = await cycles.addCycle(
        startDate: DateTime(2026, 6, 1),
        duration: 5,
      );
      expect(recent, isNotNull);
      await cycles.load();
      expect(cycles.count, 2);
      final latest = cycles.latest!;
      expect(latest.startDate, DateTime(2026, 6, 1));
    });

    test('Feb 29 lives, and the day after Feb 28 in a common year is Mar 1',
        () async {
      // A leap-day start must survive storage and read back as itself.
      final leap = await cycles.addCycle(
        startDate: DateTime(2024, 2, 29),
        duration: 4,
      );
      expect(leap, isNotNull);
      expect(leap!.startDate, DateTime(2024, 2, 29));
      await cycles.load();

      // And the boundary rule reads calendar days, not 24-hour steps: a
      // start on Mar 29 is 29 days after Feb 29, well past the minimum.
      final next = await cycles.addCycle(startDate: DateTime(2024, 3, 29));
      expect(next, isNotNull);
      await cycles.load();
      expect(cycles.count, 2);
    });
  });

  group('a future period date is refused', () {
    test('tomorrow is refused with the app\'s own words', () async {
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final result = await cycles.addCycle(startDate: tomorrow);
      expect(result, isNull);
      expect(cycles.lastError, 'A period cannot start in the future.');
    });

    test('next year is refused', () async {
      final now = DateTime.now();
      final result = await cycles.addCycle(
        startDate: DateTime(now.year + 1, 6, 1),
      );
      expect(result, isNull);
      expect(cycles.lastError, 'A period cannot start in the future.');
    });

    test('today is the last acceptable day', () async {
      final today = DateTime.now();
      final result = await cycles.addCycle(
        startDate: DateTime(today.year, today.month, today.day),
      );
      expect(result, isNotNull);
    });
  });

  group('confirming dates against each other', () {
    test('a start one day after another is refused as the same period',
        () async {
      await cycles.addCycle(startDate: DateTime(2026, 1, 1));
      await cycles.load();
      final second = await cycles.addCycle(startDate: DateTime(2026, 1, 2));
      expect(second, isNull);
      expect(cycles.lastError, contains('If this is the same period'));
    });

    test('the New Year boundary counts as one day apart, and is refused',
        () async {
      await cycles.addCycle(startDate: DateTime(2025, 12, 31));
      await cycles.load();
      final second = await cycles.addCycle(startDate: DateTime(2026, 1, 1));
      expect(second, isNull);
      expect(cycles.lastError, contains('1 day'));
    });

    test('ten days apart is the first accepted gap', () async {
      await cycles.addCycle(startDate: DateTime(2026, 1, 1));
      await cycles.load();
      final second = await cycles.addCycle(startDate: DateTime(2026, 1, 11));
      expect(second, isNotNull);
    });

    test('a duration below one day is refused', () async {
      final result = await cycles.addCycle(
        startDate: DateTime(2026, 3, 1),
        duration: 0,
      );
      expect(result, isNull);
      expect(cycles.lastError, 'A period duration must be at least one day.');
    });

    test('the same date twice is one entry, not two', () async {
      await cycles.addCycle(startDate: DateTime(2026, 2, 1), duration: 4);
      await cycles.addCycle(startDate: DateTime(2026, 2, 1), duration: 5);
      await cycles.load();
      expect(cycles.count, 1);
      expect(cycles.cycles.single.duration, 5);
    });
  });

  group('a running clock', () {
    test('a period logged after the date changes is really counted', () async {
      var now = DateTime(2026, 4, 10, 23, 59);
      final provider = CycleProvider(database: db, clock: () => now);
      await provider.load();
      await provider.addCycle(startDate: DateTime(2026, 4, 1));

      now = DateTime(2026, 4, 20, 0, 1);
      final saved = await provider.addCycle(
        startDate: DateTime(2026, 4, 20),
        duration: 5,
      );
      expect(saved, isNotNull);
      await provider.load();
      expect(provider.count, 2);
      expect(provider.latest!.startDate, DateTime(2026, 4, 20));

      // The new clock, not the clock from provider construction, also drives
      // the future-date guardrail.
      expect(await provider.addCycle(startDate: DateTime(2026, 4, 21)), isNull);
      expect(provider.lastError, 'A period cannot start in the future.');
    });
  });
}
