import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/date_keys.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/services/climate_service.dart';
import 'package:elara_app/services/prediction_service.dart';
import 'package:elara_core/elara_core.dart' as core;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// "Which day is it?" asked of a real phone, at the hours a real phone gets it
/// wrong.
///
/// The engine classifies a *calendar day* (elara-core's `calendarDate` reads a
/// DateTime's day fields). The service used to hand it an instant —
/// `now.millisecondsSinceEpoch` reconstructed in UTC — so between midnight and
/// the UTC offset hour the engine was classifying yesterday: in Asia/Dhaka a
/// prediction at 02:00 with a period that started today returned *no phase at
/// all*, because the classification date appeared to precede the period
/// start. The evening did the same dance the other way in negative-offset
/// zones. These tests run the production `compute()` path at both ends of the
/// wall clock and hold the facade's countdown to the same calendar the date
/// column is rendered from. CI runs this file under `TZ=UTC`,
/// `TZ=Asia/Dhaka` and `TZ=America/New_York`.
void main() {
  late DatabaseHelper db;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  http.Client offlineClient() =>
      MockClient((_) async => http.Response('down', 500));

  PredictionService buildService(DateTime now) {
    DateTime clock() => now;
    return PredictionService(
      database: db,
      climateService: ClimateService(
        database: db,
        httpClient: offlineClient(),
        clock: clock,
        timeout: const Duration(seconds: 2),
      ),
      clock: clock,
    );
  }

  /// Four 28-day cycles; the newest starts on [anchor].
  Future<void> seedHistoryStartingOn(DateTime anchor) async {
    for (var i = 3; i >= 0; i--) {
      await db.insertCycle(
        CycleEntry(
          startDate: anchor.subtract(Duration(days: 28 * i)),
          duration: 5,
        ),
      );
    }
  }

  group('the phase belongs to the wall-clock day, at every hour', () {
    test('02:00 local, with the period started today: day one, not "no phase"',
        () async {
      await seedHistoryStartingOn(DateTime(2026, 4, 10));
      final result =
          await buildService(DateTime(2026, 4, 10, 2, 0)).predict();

      expect(result, isNotNull,
          reason: 'an early-morning hour must not silence the classifier');
      expect(result!.unavailableReason, isNull);
      expect(result.phaseOrUnknown, core.CyclePhase.menstrual);
      expect(result.phase!.cycleDay, 1,
          reason: 'the period started this morning; this is cycle day one');
    });

    test('21:00 local on the same day classifies the same cycle day', () async {
      // In negative-offset zones 21:00 local is already tomorrow in UTC. The
      // answer must not depend on the hour the app was opened.
      await seedHistoryStartingOn(DateTime(2026, 4, 10));
      final result =
          await buildService(DateTime(2026, 4, 10, 21, 0)).predict();

      expect(result, isNotNull);
      expect(result!.phaseOrUnknown, core.CyclePhase.menstrual);
      expect(result.phase!.cycleDay, 1);
    });

    test('noon and midnight agree on the mid-cycle day too', () async {
      await seedHistoryStartingOn(DateTime(2026, 4, 10));
      final atMidnight =
          await buildService(DateTime(2026, 4, 21, 0, 30)).predict();
      final atNoon = await buildService(DateTime(2026, 4, 21, 12)).predict();

      expect(atMidnight!.phase!.cycleDay, atNoon!.phase!.cycleDay);
      expect(atMidnight.phaseOrUnknown, atNoon.phaseOrUnknown);
      expect(atMidnight.phase!.cycleDay, 12);
    });
  });

  group('the countdown and the rendered date read one calendar', () {
    test('daysUntilNextPeriod counts calendar days to the estimated start',
        () async {
      await seedHistoryStartingOn(DateTime(2026, 4, 10));
      final result =
          await buildService(DateTime(2026, 4, 10, 2, 0)).predict();
      expect(result, isNotNull);

      // The facade rewrites engine dates as local midnights of the same
      // calendar day, so the countdown below and `formatShortDate` on the
      // Today screen can never disagree by a day.
      expect(result!.nextPeriodDate.isUtc, isFalse);
      expect(result.nextPeriodDate.hour, 0);
      expect(
        result.daysUntilNextPeriod,
        daysBetween(DateTime(2026, 4, 10), result.nextPeriodDate),
        reason: 'the countdown counts the same days the date column renders',
      );
      expect(result.daysUntilNextPeriod, inInclusiveRange(24, 32));
    });

    test('the estimate window is stated as local days', () async {
      await seedHistoryStartingOn(DateTime(2026, 4, 10));
      final result =
          await buildService(DateTime(2026, 4, 10, 2, 0)).predict();

      expect(result!.windowStart.isUtc, isFalse);
      expect(result.windowEnd.isUtc, isFalse);
      expect(
        result.windowEnd.isAfter(result.windowStart) ||
            result.windowEnd == result.windowStart,
        isTrue,
      );
      expect(
        daysBetween(result.windowStart, result.windowEnd),
        2 * result.windowDays,
        reason: 'the window spans windowDays either side of the estimate',
      );
    });
  });

  group('the engine still receives whole days, never instants', () {
    test('a restored export timestamp is classified on the day it was made',
        () async {
      // A start stored with a time component (18:04) is still that day's
      // start: day one, not "the day before".
      await db.insertCycle(
        CycleEntry(startDate: DateTime(2026, 4, 10, 18, 4, 31), duration: 5),
      );
      for (var i = 3; i >= 1; i--) {
        await db.insertCycle(
          CycleEntry(
            startDate: DateTime(2026, 4, 10, 18, 4, 31)
                .subtract(Duration(days: 28 * i)),
            duration: 5,
          ),
        );
      }
      final result =
          await buildService(DateTime(2026, 4, 10, 20, 0)).predict();

      expect(result, isNotNull);
      expect(result!.phaseOrUnknown, core.CyclePhase.menstrual);
      expect(result.phase!.cycleDay, 1);
    });
  });
}
