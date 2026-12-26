import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/prediction_provider.dart';
import 'package:elara_app/providers/settings_keys.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/screens/today/period_confirm_card.dart';
import 'package:elara_app/services/climate_service.dart';
import 'package:elara_app/services/prediction_service.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/utils/date_format.dart';
import 'package:elara_app/utils/phase_timeline.dart';
import 'package:elara_app/utils/voice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// "Not yet" used to be a state flip in a private bool: the answer was real, and
/// it evaporated. That meant the card came back on every relaunch, and that once
/// the three-day window closed the app was describing her body from a model with
/// no input at all - while holding an answer she had already given.
///
/// The card is pumped on its own rather than through Today. Inside Today the
/// button sits under the floating nav bar, where a tap produces a hit-test
/// warning and nothing else; that is a property of the screen's chrome, not of
/// the card, so the screen geometry is deliberately not part of the claim here.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late SettingsProvider settings;
  late PredictionProvider prediction;
  late CycleProvider cycles;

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

  /// A history that puts the estimate one day in the past: late, inside the
  /// three-day window, so the question is genuinely owed.
  Future<void> pumpCard(WidgetTester tester, {int daysSinceStart = 30}) async {
    // sqflite runs on a background isolate while the test binding's clock is
    // fake, so every database and engine step has to happen inside runAsync -
    // awaited outside it, it deadlocks. Same rule the screen harness follows.
    await tester.runAsync(() async {
      await db.insertCycle(
        CycleEntry(
          startDate: DateTime.now().subtract(Duration(days: daysSinceStart)),
          duration: 5,
        ),
      );
      final climate = ClimateService(
        database: db,
        httpClient: MockClient((_) async => http.Response('offline', 503)),
        timeout: const Duration(seconds: 1),
      );
      settings = SettingsProvider(database: db);
      cycles = CycleProvider(database: db);
      prediction = PredictionProvider(
        predictionService: PredictionService(
          database: db,
          climateService: climate,
        ),
      );
      await settings.load();
      await cycles.load();
      await prediction.refresh();
    });

    tester.view.physicalSize = const Size(600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DatabaseHelper>.value(value: db),
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider<CycleProvider>.value(value: cycles),
          ChangeNotifierProvider<PredictionProvider>.value(value: prediction),
        ],
        child: MaterialApp(
          theme: ElaraTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(children: const [PeriodConfirmCard()]),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Taps "Not yet" and gives the isolate time to finish the write.
  Future<Map<String, String>> sayNotYet(WidgetTester tester) async {
    // The question is the voice's, not the test's: this suite has to pass in
    // both releases, and it is the card's job to ask whoever holds the phone.
    expect(find.text(Voice.current.periodStartedQuestion), findsOneWidget);

    // The caption names the estimate, not today. On the due day the two are the
    // same date, which is why printing `today` survived every test written before
    // this one; a late day tells them apart, and the card contradicted the hero.
    final estimate = prediction.result!.nextPeriodDate;
    expect(
      find.textContaining('It expected one on ${formatDayMonth(estimate)}'),
      findsOneWidget,
      reason:
          'the card called today the estimated start while the hero above '
          'it said 1 day late',
    );
    expect(
      find.textContaining('is the estimated start'),
      findsNothing,
      reason: 'that wording is only true on the due day itself',
    );

    await tester.tap(find.text('Not yet'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 600)),
    );
    await tester.pump();
    final stored = await tester.runAsync(() => db.getAllSettings());
    return stored ?? const {};
  }

  testWidgets('"Not yet" is written down, not just acknowledged', (
    tester,
  ) async {
    await pumpCard(tester);
    final stored = await sayNotYet(tester);

    // Asserted against the store rather than the provider's in-memory mirror:
    // the database is what a launch after this one will read, which is the whole
    // claim the change makes.
    expect(
      stored[SettingsKeys.periodAbsentAbout],
      isNotNull,
      reason:
          'the tap wrote nothing. lastError=${settings.lastError} '
          'values=${settings.values}',
    );
    expect(
      stored[SettingsKeys.periodAbsentOn],
      isNotNull,
      reason: 'an answer with no estimate attached can never expire',
    );
  });

  testWidgets('on the due day the card still names that day as the estimate', (
    tester,
  ) async {
    // The late wording is one branch of a sentence; this is the other, and it is
    // the one that was already right. 29 days since a start is due today, where
    // "today" and "the estimate" happen to be the same date - the coincidence that
    // let the wrong variable pass unnoticed while the card only appeared there.
    await pumpCard(tester, daysSinceStart: 29);
    expect(
      find.textContaining('is the estimated start'),
      findsOneWidget,
      reason: 'the due day should read as the due day',
    );
    expect(find.textContaining('It expected one on'), findsNothing);
  });

  testWidgets(
    'a recorded answer is what keeps the card away, not session state',
    (tester) async {
      await pumpCard(tester);
      final stored = await sayNotYet(tester);
      final recorded = DateTime.tryParse(
        stored[SettingsKeys.periodAbsentOn] ?? '',
      );
      expect(recorded, isNotNull, reason: 'lastError=${settings.lastError}');
      final answered = recorded!;

      // The gate Today consults, driven by what was actually written. The card
      // The part that makes the question worth asking at all: the answer is read
      // back out of the store and handed to the hero, which then stops hedging.
      // Without this the question would collect something the app ignores.
      final days = prediction.result!.daysUntilNextPeriod;
      expect(
        heroPhaseKey(
          daysUntilNextPeriod: days,
          engineKey: 'luteal',
          attestedAbsent: true,
        ),
        latePeriodPhaseKey,
        reason: 'the kept answer has to outrank latePhaseGraceDays',
      );
      expect(
        heroPhaseKey(daysUntilNextPeriod: days, engineKey: 'luteal'),
        'luteal',
        reason: 'with no answer recorded the constant still decides',
      );

      // It stays away because the app remembers, not because a bool happened to
      // still be set in a widget that no longer exists.
      expect(
        PeriodConfirmCard.owed(
          daysUntilNextPeriod: prediction.result!.daysUntilNextPeriod,
          predicting: true,
          answeredOn: answered,
        ),
        isFalse,
        reason: 'she answered today; a relaunch must not ask again',
      );
      // And the same answer does not silence the question for ever: a week later
      // the observation is stale and the app asks again.
      expect(
        PeriodConfirmCard.owed(
          daysUntilNextPeriod: prediction.result!.daysUntilNextPeriod - 7,
          predicting: true,
          answeredOn: answered,
          today: answered.add(const Duration(days: 7)),
        ),
        isTrue,
        reason: 'a kept answer has to be refreshed or it becomes a guess',
      );
    },
  );
}
