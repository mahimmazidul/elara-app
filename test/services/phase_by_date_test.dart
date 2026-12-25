import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/models/elara_result.dart';
import 'package:elara_app/services/climate_service.dart';
import 'package:elara_app/services/prediction_service.dart';
import 'package:elara_app/utils/phase_timeline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The phase Today presents, as a function of the date that was entered.
///
/// Reported from the phone: "whatever date I put, it counts in date but today
/// page always luteal". The countdown moved and the phase did not, so the phase
/// looked hard-coded. Two things had to be proven to answer that rather than
/// argue about it, and both are proven here rather than read out of the source:
///
///  1. the engine does change the phase with the date - it is not stuck, and no
///     amount of reading the code would have settled that;
///  2. there is a bounded region where the hero's late-cycle override used to
///     apply to every date far enough in the past.
///
/// Run against the real schema and the real engine over an in-memory database,
/// with only the weather client replaced.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  /// One recorded period starting [ago] days before today, predicted as Today
  /// would predict it.
  Future<ElaraResult?> predict({required DateTime start}) async {
    await db.insertCycle(CycleEntry(startDate: start, duration: 5));
    final climate = ClimateService(
      database: db,
      httpClient: MockClient((_) async => http.Response('offline', 503)),
      timeout: const Duration(seconds: 1),
    );
    final service = PredictionService(database: db, climateService: climate);
    final result = await service.predict();
    service.dispose();
    // Close it again, so the next call opens a fresh in-memory database. Without
    // this the seeded cycles pile up, the most recent start stays where it was,
    // and every date in a loop reads as the same phase - which is a harness bug
    // masquerading as the very symptom under test.
    await db.close();
    return result;
  }

  DateTime dayAgo(int days) {
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: days));
  }

  /// The phase a date produces, exactly as the hero renders it, plus the two
  /// numbers the rule is derived from. The predicted length is a model output,
  /// not a constant - it came back 29 here and 30 elsewhere - so the tests locate
  /// the boundary from it rather than hard-coding a date against a guess.
  Future<({String key, String label, int daysUntil, int cycleLength})> heroFor(
    int daysAgo,
  ) async {
    final result = await predict(start: dayAgo(daysAgo));
    expect(result, isNotNull, reason: 'no prediction for $daysAgo days ago');
    final engineKey = phaseKeyOf(result!.phaseOrUnknown);
    return (
      daysUntil: result.daysUntilNextPeriod,
      cycleLength: result.cycleLength,
      key: heroPhaseKey(
        daysUntilNextPeriod: result.daysUntilNextPeriod,
        engineKey: engineKey,
      ),
      label: heroPhaseLabel(
        daysUntilNextPeriod: result.daysUntilNextPeriod,
        engineLabel: phaseLabelOf(result.phaseOrUnknown),
      ),
    );
  }

  group('the phase follows the date that was entered', () {
    test('each quarter of a cycle reads as its own phase', () async {
      // The whole point: these are four different dates, and they must not
      // collapse into one answer. Asserted as a set of four keys, because a test
      // that compared two phases and passed is what let this ship.
      final byDate =
          <int, ({String key, String label, int daysUntil, int cycleLength})>{
            0: await heroFor(0),
            5: await heroFor(5),
            10: await heroFor(10),
            21: await heroFor(21),
          };

      expect(byDate[0]!.key, 'menstrual', reason: 'day 1 is bleeding');
      expect(byDate[5]!.key, 'follicular', reason: 'day 6 is after bleeding');
      expect(byDate[10]!.key, 'ovulatory', reason: 'day 11 is the window');
      expect(byDate[21]!.key, 'luteal', reason: 'day 22 is after ovulation');

      expect(byDate.values.map((v) => v.key).toSet(), {
        'menstrual',
        'follicular',
        'ovulatory',
        'luteal',
      }, reason: 'four dates must exercise all four phases, not one of them');
      expect(
        byDate.values.map((v) => v.label).toSet().length,
        4,
        reason: 'the words on screen must differ too: ${byDate.values}',
      );
    });

    test('a cycle inside its own length is never labelled late', () async {
      for (final daysAgo in [0, 5, 10, 14, 21, 28]) {
        final hero = await heroFor(daysAgo);
        expect(
          hero.label,
          isNot('Period late'),
          reason: '$daysAgo days into a 30-day cycle is not late',
        );
      }
    });

    test(
      'the luteal word survives to the top of the normal range, no further',
      () async {
        // The engine models ovulation at cycleLength - 14, so the estimate is
        // itself 14 days past ovulation and every day late is a day of DPO on top.
        // Normal luteal length ends around 16-17 days, so the honest window is the
        // due day plus maxNormalLutealDays - modelledLutealDays - and one day
        // past that is not luteal.
        final length = (await heroFor(1)).cycleLength;

        final dueDay = await heroFor(length);
        expect(dueDay.daysUntil, 0, reason: 'the estimate day itself');
        expect(dueDay.label, 'Luteal');

        final lastPossible = await heroFor(length + latePhaseGraceDays);
        expect(lastPossible.daysUntil, -latePhaseGraceDays);
        expect(lastPossible.label, 'Luteal');
        expect(lastPossible.key, 'luteal');

        final oneTooFar = await heroFor(length + latePhaseGraceDays + 1);
        expect(oneTooFar.label, 'Period late');
        expect(oneTooFar.key, latePeriodPhaseKey);
      },
    );

    test('a cycle past that window stops claiming a phase', () async {
      // 45 days ago is fifteen days past the estimate: a late ovulation, an
      // unlogged period or a pregnancy. Before this the override answered
      // "Luteal" there, and answered it for every date like it.
      final hero = await heroFor(45);
      expect(hero.label, 'Period late');
      expect(hero.key, latePeriodPhaseKey);
      // The key is not one of the four phases: nothing downstream may tint,
      // name or colour a phase it is no longer asserting.
      expect(const [
        'menstrual',
        'follicular',
        'ovulatory',
        'luteal',
      ], isNot(contains(hero.key)));
    });

    test('the bound is derived from the engine, not chosen', () {
      expect(latePhaseGraceDays, maxNormalLutealDays - modelledLutealDays);
    });

    test(
      'the label is not one constant across the dates a user can enter',
      () async {
        final labels = <String>{};
        for (final daysAgo in [
          0,
          3,
          5,
          8,
          10,
          14,
          18,
          21,
          25,
          28,
          35,
          45,
          60,
        ]) {
          labels.add((await heroFor(daysAgo)).label);
        }
        expect(
          labels.length,
          greaterThanOrEqualTo(4),
          reason: 'entering different dates cannot all read "$labels"',
        );
        expect(labels, isNot(contains('Not classified')));
      },
    );
  });
}
