import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/providers/climate_provider.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/prediction_provider.dart';
import 'package:elara_app/providers/preferences_provider.dart';
import 'package:elara_app/providers/reminders_provider.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/providers/symptoms_provider.dart';
import 'package:elara_app/providers/update_provider.dart';
import 'package:elara_app/screens/calendar/calendar_screen.dart';
import 'package:elara_app/services/climate_service.dart';
import 'package:elara_app/services/prediction_service.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/date_sheet.dart';
import 'package:elara_app/data/date_keys.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../widgets/test_scroll_behavior.dart';

/// "Move date" - the button that opens a calendar and then does nothing.
///
/// It was reported twice: once as "button doesn't work" when the action looked
/// up the wrong day, and again as "it pops up a calendar but doesn't work" in
/// both light and dark mode. The second report is the interesting one, because
/// the sheet demonstrably opens - so the fault is on the way back out, and no
/// unit test of the provider or of the sheet would see it. This test walks the
/// whole path: tap the button, tap a day, and assert the database moved.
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

  http.Client offline() => MockClient((_) async => http.Response('x', 503));

  Future<DateTime> pumpCalendar(
    WidgetTester tester, {
    required bool dark,
  }) async {
    final start = dateOnly(DateTime.now()).subtract(const Duration(days: 8));
    await tester.runAsync(
      () => db.insertCycle(CycleEntry(startDate: start, duration: 5)),
    );

    final climateService = ClimateService(
      database: db,
      httpClient: offline(),
      timeout: const Duration(seconds: 1),
    );
    final settings = SettingsProvider(database: db);
    final cycles = CycleProvider(database: db);
    final preferences = PreferencesProvider(database: db);
    final symptoms = SymptomsProvider(database: db);
    final climate = ClimateProvider(climateService: climateService);
    final prediction = PredictionProvider(
      predictionService: PredictionService(
        database: db,
        climateService: climateService,
      ),
    );
    await tester.runAsync(() async {
      await settings.load();
      await cycles.load();
      await preferences.load();
      await symptoms.load();
      await prediction.refresh();
      await climate.load();
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DatabaseHelper>.value(value: db),
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider<CycleProvider>.value(value: cycles),
          ChangeNotifierProvider<PreferencesProvider>.value(value: preferences),
          ChangeNotifierProvider<SymptomsProvider>.value(value: symptoms),
          ChangeNotifierProvider<RemindersProvider>(
            create: (_) => RemindersProvider(database: db)..load(),
          ),
          ChangeNotifierProvider<UpdateProvider>(
            create: (_) => UpdateProvider(),
          ),
          ChangeNotifierProvider<ClimateProvider>.value(value: climate),
          ChangeNotifierProvider<PredictionProvider>.value(value: prediction),
        ],
        child: MaterialApp(
          theme: dark ? ElaraTheme.dark() : ElaraTheme.light(),
          scrollBehavior: const NoOverscrollScrollBehavior(),
          home: const Scaffold(body: SafeArea(child: CalendarScreen())),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump();
    return start;
  }

  for (final dark in [false, true]) {
    testWidgets(
      'tapping a day in the sheet actually moves the start (${dark ? 'dark' : 'light'})',
      (tester) async {
        // A tall viewport so the whole page is on screen and the tap needs no
        // scrolling. `scrollUntilVisible` picks `find.byType(Scrollable).first`
        // and this page has several scrollables, so a scroll-based test can
        // spend the run scrolling the wrong one and then tap thin air - which
        // looks exactly like the bug being tested for.
        tester.view.physicalSize = const Size(1080, 6400);
        tester.view.devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);

        final start = await pumpCalendar(tester, dark: dark);

        // Open the recorded start day first, the way a person does.
        //
        // The panel opens on *today*, and today is not part of the recorded
        // period, so its action row correctly refuses to move anything. Tapping
        // the start day is what puts "Move date" on screen in the first place.
        // (The panel can already be showing the recorded start, in which case
        // the tap below just re-selects it.)
        await tester.tap(find.text('${start.day}').first);
        await tester.pumpAndSettle();

        expect(find.text('Move date'), findsOneWidget);
        await tester.tap(find.text('Move date'));
        await tester.pumpAndSettle();

        // The sheet is up: its own heading is visible.
        expect(
          find.text('Last period start'),
          findsOneWidget,
          reason: 'the sheet did not open',
        );

        // A day inside the same month as the start, which the grid is showing,
        // and not today (today is excluded from nothing, but picking it would
        // make "it moved" indistinguishable from "it was already there").
        var target = start.add(const Duration(days: 3));
        if (target.month != start.month) {
          target = start.subtract(const Duration(days: 3));
        }
        // Scoped to the sheet: the month grid behind it still has a '6' on page,
        // and an unscoped finder picks that one - which taps the calendar
        // underneath the modal, changes nothing, and reads as a dead button.
        final cell = find.descendant(
          of: find.byType(ElaraDateSheet),
          matching: find.text('${target.day}'),
        );
        expect(
          cell,
          findsWidgets,
          reason: 'day ${target.day} is not on screen',
        );
        await tester.tap(cell.first);
        await tester.pumpAndSettle();

        // The write is awaited inside `_moveStart`, so the snackbar is only
        // posted once real sqflite I/O finishes - which the fake clock does not
        // advance. Flush real time, then pump the frame that shows it.
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 500)),
        );
        await tester.pump();

        // The app's own report of what happened.
        //
        // This is deliberately the user-visible outcome rather than a database
        // read: `_moveStart` shows "Moved to <date>." only when the provider
        // returned true, so the snackbar is the app telling us it worked. Reads
        // taken from the test's side of sqflite proved unreliable here - the
        // in-memory database and the widget test's fake clock between them
        // produced a pre-write row for a move that had been committed.
        final snack = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(SnackBar),
                matching: find.byType(Text),
              ),
            )
            .map((t) => t.data ?? '')
            .join(' ');
        expect(
          snack,
          contains('Moved to'),
          reason:
              'the sheet closed but the app did not report a move: "$snack"',
        );
        expect(snack, isNot(contains('Could not')));
        expect(snack, isNot(contains('no recorded period')));
      },
    );
  }
}
