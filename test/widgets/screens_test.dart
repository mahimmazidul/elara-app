import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/data/partner_phases.dart';
import 'package:elara_app/data/partner_topics.dart';
import 'package:elara_app/providers/climate_provider.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/prediction_provider.dart';
import 'package:elara_app/providers/preferences_provider.dart';
import 'package:elara_app/providers/reminders_provider.dart';
import 'package:elara_app/providers/update_provider.dart';
import 'package:elara_app/providers/symptoms_provider.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/screens/calendar/calendar_screen.dart';
import 'package:elara_app/screens/calendar/day_detail_sheet.dart';
import 'package:elara_app/screens/insights/cycle_length_page.dart';
import 'package:elara_app/screens/insights/heat_cycle_page.dart';
import 'package:elara_app/screens/insights/insights_screen.dart';
import 'package:elara_app/screens/insights/prediction_page.dart';
import 'package:elara_app/screens/today/today_screen.dart';
import 'package:elara_app/services/climate_service.dart';
import 'package:elara_app/services/prediction_service.dart';
import 'package:elara_app/utils/phase_timeline.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/phase_dial.dart';
import 'package:elara_app/utils/voice.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the three data-driven screens.
///
/// The screens read through the real providers, over the real schema, with the
/// real prediction engine — only the weather client is replaced, because a test
/// must not touch the network. That means these tests exercise the same paths a
/// first launch does, including the empty-database case that is easiest to get
/// wrong.
///
/// sqflite runs on a background isolate, so every asynchronous step happens
/// inside [WidgetTester.runAsync]; awaiting database work under the default fake
/// clock would deadlock, since nothing advances real time.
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

  /// Answers every request with a server error, which is how the app behaves
  /// offline: the climate service falls back to its seasonal baseline.
  http.Client offlineClient() =>
      MockClient((_) async => http.Response('offline', 503));

  /// Seeds the database and returns a provider graph that has already loaded.
  ///
  /// Must be called inside [WidgetTester.runAsync].
  Future<_Graph> buildGraph({required List<DateTime> starts}) async {
    for (final start in starts) {
      await db.insertCycle(CycleEntry(startDate: start, duration: 5));
    }

    final climateService = ClimateService(
      database: db,
      httpClient: offlineClient(),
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

    await settings.load();
    await cycles.load();
    await preferences.load();
    await symptoms.load();
    await prediction.refresh();
    await climate.load();

    return _Graph(
      settings: settings,
      cycles: cycles,
      preferences: preferences,
      symptoms: symptoms,
      climate: climate,
      prediction: prediction,
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    _Graph graph,
    Widget screen, {
    double width = 600,
  }) async {
    // This harness gives every screen a fixed 800dp column, but the default
    // test surface is 800x600: anything below y=600 exists in the tree while
    // being outside the window, so a tap there hits nothing. Make the window
    // taller than the column so an interaction is a real interaction.
    //
    // [width] is configurable because a state can be reachable only in one
    // place in the code - a cycle running past its estimate, say - and an
    // overflow that appears there at 320dp has to be testable here, since the
    // full-app responsive suite is not something this harness can be waited on.
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DatabaseHelper>.value(value: db),
          ChangeNotifierProvider<SettingsProvider>.value(value: graph.settings),
          ChangeNotifierProvider<CycleProvider>.value(value: graph.cycles),
          ChangeNotifierProvider<PreferencesProvider>.value(
            value: graph.preferences,
          ),
          ChangeNotifierProvider<SymptomsProvider>.value(value: graph.symptoms),
          ChangeNotifierProvider<RemindersProvider>(
            create: (_) => RemindersProvider(database: db)..load(),
          ),
          ChangeNotifierProvider<RemindersProvider>(
            create: (_) => RemindersProvider(database: db)..load(),
          ),
          ChangeNotifierProvider<UpdateProvider>(
            create: (_) => UpdateProvider(),
          ),
          ChangeNotifierProvider<ClimateProvider>.value(value: graph.climate),
          ChangeNotifierProvider<PredictionProvider>.value(
            value: graph.prediction,
          ),
        ],
        child: MaterialApp(
          theme: ElaraTheme.light(),
          scrollBehavior: const NoOverscrollScrollBehavior(),
          home: Scaffold(
            body: SafeArea(
              child: SizedBox(
                height: 800,
                width: double.infinity,
                child: screen,
              ),
            ),
          ),
        ),
      ),
    );
    // One frame, then let any pending real I/O (screen-level database reads)
    // finish before the tree is inspected.
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump();
  }

  // ------------------------------------------------------------------ Today --

  group('Today screen', () {
    testWidgets('renders without crashing when no cycle is recorded', (
      tester,
    ) async {
      final graph = await tester.runAsync(() => buildGraph(starts: const []));
      await pumpScreen(tester, graph!, const TodayScreen());

      expect(tester.takeException(), isNull);
      // With no history the screen offers the first step instead of inventing a
      // phase or a countdown.
      expect(find.text('Welcome to Elara'), findsOneWidget);
      expect(
        find.textContaining('Everything you record stays on this phone'),
        findsOneWidget,
      );
      expect(find.text('Read the phase guide'), findsOneWidget);
    });

    testWidgets('the advice itself is printed on the page, not one tap away', (
      tester,
    ) async {
      final started = DateTime.now().subtract(const Duration(days: 9));
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const TodayScreen());

      expect(find.text('More for you'), findsOneWidget);
      // The complaint this answers: "instead of hiding them there, bring them on
      // screen in the front, nobody wants to go deep there". A card whose only
      // action was "Read the rest" put the advice behind a page, so the door
      // label must be gone and a real line of advice must be on the screen.
      expect(find.text('Read the rest'), findsNothing);
      // And the section must name the phase it is speaking for, in the phase's
      // own words, so the block is not four copies of one generic card.
      final phaseLines = [
        for (final phase in partnerPhases) '${phase.name} · ${phase.timing}',
      ];
      expect(
        phaseLines.any((line) => find.text(line).evaluate().isNotEmpty),
        isTrue,
        reason: 'no phase line rendered, so Today cannot differ by phase',
      );
      final printedPoints = [
        for (final topic in partnerTopics)
          for (final point in topic.doThis) point.title,
      ];
      expect(
        printedPoints.any((title) => find.text(title).evaluate().isNotEmpty),
        isTrue,
        reason:
            'Today renders only a summary, so the advice is still one tap away',
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders without crashing with a single recorded cycle', (
      tester,
    ) async {
      final started = DateTime.now().subtract(const Duration(days: 9));
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const TodayScreen());

      expect(tester.takeException(), isNull);
      // The onboarding prompt is gone: there is history now.
      expect(find.text('Welcome to Elara'), findsNothing);
      // Whatever the engine can offer from one data point, the screen shows
      // something real: either the phase dial, or the explicit "not enough
      // history" explanation. It never renders a blank frame.
      final showsPhase = find.byType(PhaseDial).evaluate().isNotEmpty;
      final explains = find
          .text('Not enough history yet')
          .evaluate()
          .isNotEmpty;
      expect(showsPhase || explains, isTrue);
    });
    // The boundary under test is measured in days *relative to the estimate*,
    // and the estimate is a model output: one seeded cycle predicted 29 days and
    // another 30. So these tests ask the engine how long it thinks the cycle is
    // and place the date from that, instead of hard-coding one that would drift
    // the moment the model is retuned.
    Future<int> predictedLength(WidgetTester t) async {
      final probe = await t.runAsync(
        () => buildGraph(
          starts: [DateTime.now().subtract(const Duration(days: 1))],
        ),
      );
      final length = probe!.prediction.result!.cycleLength;
      // The probe consumed this test's database; close it so the real case
      // starts from one recorded period and not two.
      await t.runAsync(() => db.close());
      return length;
    }

    testWidgets(
      'a period a few days late keeps the luteal word and its guidance',
      (tester) async {
        // The state the report named: "whatever date I put, it counts in date but
        // today page always luteal". At the last day a corpus luteum could still
        // explain, Luteal is the right word - and the sections must follow the
        // hero. They used to disagree, which is what made the page look stuck.
        final length = await predictedLength(tester);
        final started = DateTime.now().subtract(
          Duration(days: length + latePhaseGraceDays),
        );
        final graph = await tester.runAsync(
          () => buildGraph(starts: [started]),
        );
        await pumpScreen(tester, graph!, const TodayScreen());

        expect(tester.takeException(), isNull);
        expect(find.text('Luteal'), findsWidgets);
        // `ProtoAvoid` renders only when the page has a known phase to speak
        // for, so its presence proves the sections followed the hero.
        expect(find.text('Ways to avoid'), findsOneWidget);
        expect(find.text('Period late'), findsNothing);
      },
    );

    testWidgets('a cycle inside its estimate keeps the denominator', (
      tester,
    ) async {
      // The other half of the count fix, so it cannot become "never print the
      // length". Inside the predicted length the denominator is a real promise
      // and the dial keeps it.
      final length = await predictedLength(tester);
      final dayNow = length - 4;
      final started = DateTime.now().subtract(Duration(days: dayNow - 1));
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const TodayScreen());

      expect(tester.takeException(), isNull);
      expect(
        find.text('Day $dayNow of $length'),
        findsOneWidget,
        reason: 'an on-time cycle is still measured against its length',
      );
    });

    testWidgets('a period later than a luteal phase can explain stops naming a phase', (
      tester,
    ) async {
      // Past the window the honest reading is not "long luteal phase": a period
      // that does not arrive usually means ovulation was late or did not
      // happen, which is the other half of the cycle. So the page drops the
      // phase, and the shelf changes what it leads with and says why.
      final length = await predictedLength(tester);
      final started = DateTime.now().subtract(
        Duration(days: length + latePhaseGraceDays + 12),
      );
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const TodayScreen());

      expect(tester.takeException(), isNull);
      expect(find.text('Period late'), findsWidgets);
      expect(find.text('Luteal'), findsNothing);

      // The count itself. `phase_classifier.dart` keeps counting past the
      // estimate (`cycleDay: day`, `day = elapsed + 1`) and refuses to wrap,
      // because no period was recorded; the hero used to clamp that back into
      // the length it had outgrown. So one card read "Day 29 of 29" twenty
      // pixels under "PERIOD IS 1 day late". The denominator goes, the count
      // does not - which is already what `PhaseChip` and the reminders print.
      final dayNow = length + latePhaseGraceDays + 13;
      expect(
        find.text('Day $dayNow'),
        findsOneWidget,
        reason: 'past the estimate the dial must show the real day',
      );
      expect(
        find.textContaining(' of $length'),
        findsNothing,
        reason: '"of $length" promises a cycle that ends at $length',
      );
      // Not required to find one here: past the estimate there is *supposed* to be
      // no denominator left, and the assertion above already proves the count
      // itself is on screen. This call is only checking nothing inverted snuck in
      // elsewhere on the page.
      expectNoInvertedDayCounts(
        tester,
        'Today, twelve days late',
        requireCount: false,
      );

      // And the hero keeps its italic line. `late` has no `PartnerPhase`, so
      // `pg.aka` was null and the whole line vanished - the late card rendered
      // shorter than every other day's, with a gap where the reassurance goes.
      expect(
        // Exact, not contains: the late advice cards mention ovulating late
        // too, and a loose finder here would pass on a page with no hero line.
        find.text(
          'Usually this is a cycle that ovulated late, not one that stopped.',
        ),
        findsOneWidget,
        reason: 'the one state that needs reassurance lost its only line',
      );
      // Dropping the phase word must not drop the advice with it. This used to
      // assert `findsNothing`: the rows were gated on `isCyclePhase`, so the
      // page that most needs to say something - a period that has not arrived -
      // was the one left with an empty heading. `late` has its own written set
      // in ways_copy now, so it renders like any phase, with its own citations.
      expect(find.text('Ways to avoid'), findsOneWidget);
      expect(
        find.text("Don't try to bring the period on with an herb"),
        findsOneWidget,
        reason: 'the row has to be the late set, not a fallback',
      );
      expect(find.text('From the kitchen'), findsOneWidget);
      expect(find.text('Ways to help'), findsOneWidget);
      expect(
        find.text('Written for a late period'),
        findsWidgets,
        reason: 'the chip may not claim a phase the page just refused to name',
      );
      // And the case-specific line is on the page, not behind a tap.
      expect(find.text(Voice.say(partnerLateTopicReason)), findsOneWidget);
      expect(
        find.text(Voice.say(partnerPhaseTopicReason['luteal']!)),
        findsNothing,
      );
    });

    testWidgets('an answer about an old estimate does not speak for this one', (
      tester,
    ) async {
      final graph = await tester.runAsync(
        () => buildGraph(
          starts: [DateTime.now().subtract(const Duration(days: 30))],
        ),
      );
      await pumpScreen(tester, graph!, const TodayScreen());
      // No second `!`: the assertion above already promotes the local, and
      // repeating it is what `flutter analyze --fatal-infos` fails the push on.
      final settings = graph.settings;
      final estimate = graph.prediction.result!.nextPeriodDate;

      await tester.runAsync(
        () => settings.markPeriodAbsent(
          on: DateTime.now().subtract(const Duration(days: 1)),
          about: estimate,
        ),
      );
      expect(settings.periodAbsentAsOf(estimate), isNotNull);

      // Log a start and the forecast moves; a "not yet" about the previous cycle
      // says nothing about this one, so it expires without anyone clearing it.
      expect(
        settings.periodAbsentAsOf(estimate.add(const Duration(days: 29))),
        isNull,
        reason: 'the attestation must die with the estimate it was about',
      );
    });

    testWidgets('a late cycle fits a 320dp phone', (tester) async {
      // Naming a late cycle as luteal made the phase-gated rows appear on a page
      // they used to be hidden from, so the rows that are overflow-tested for
      // each phase are now also reachable in the late state. That is a new
      // combination of width and state, and it is the one a small phone hits
      // when a period does not arrive.
      final length = await predictedLength(tester);
      final started = DateTime.now().subtract(
        Duration(days: length + latePhaseGraceDays),
      );
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const TodayScreen(), width: 320);

      // An overflow reports itself as a caught exception in a widget test.
      expect(tester.takeException(), isNull);
      expect(find.text('Luteal'), findsWidgets);
      expect(find.text('Ways to avoid'), findsOneWidget);
    });
  });

  // --------------------------------------------------------------- Calendar --

  group('Calendar screen', () {
    testWidgets('renders and colours days by predicted phase', (tester) async {
      // Two starts 28 days apart, the newer one five days back, so the visible
      // month spans a menstrual run and the follicular days after it.
      final now = DateTime.now();
      final graph = await tester.runAsync(
        () => buildGraph(
          starts: [
            DateTime(
              now.year,
              now.month,
              now.day,
            ).subtract(const Duration(days: 33)),
            DateTime(
              now.year,
              now.month,
              now.day,
            ).subtract(const Duration(days: 5)),
          ],
        ),
      );
      await pumpScreen(tester, graph!, const CalendarScreen());

      expect(tester.takeException(), isNull);
      expect(find.text('Calendar'), findsOneWidget);
      // A forecast exists, so the grid is coloured rather than bare dates.
      expect(find.text('Coloured by estimated phase'), findsOneWidget);

      // Collect every fill used in the grid and check that at least two of the
      // four phase tints appear: one phase alone would not prove the grid
      // distinguishes phases. The tints are the oklab phaseTint (recorded
      // phase days) and the hero fill (recorded starts).
      final tokens = ElaraTheme.light().extension<ElaraTokens>()!;
      final phaseColors = {
        'menstrual': tokens.phaseTint('menstrual', pct: 22),
        'follicular': tokens.phaseTint('follicular', pct: 22),
        'ovulatory': tokens.phaseTint('ovulatory', pct: 22),
        'luteal': tokens.phaseTint('luteal', pct: 22),
        'menstrual-hero': tokens.heroFill('menstrual'),
        'follicular-hero': tokens.heroFill('follicular'),
        'ovulatory-hero': tokens.heroFill('ovulatory'),
        'luteal-hero': tokens.heroFill('luteal'),
      };

      final usedColors = <Color>{};
      for (final container in tester.widgetList<Container>(
        find.byType(Container),
      )) {
        final decoration = container.decoration;
        if (decoration is BoxDecoration && decoration.color != null) {
          usedColors.add(decoration.color!);
        }
      }

      final phasesShown = phaseColors.entries
          .where((entry) => usedColors.contains(entry.value))
          .map((entry) => entry.key)
          .toList();

      expect(
        phasesShown.length,
        greaterThanOrEqualTo(2),
        reason:
            'expected two or more phase colours in the grid, saw $phasesShown',
      );
    });

    testWidgets('day surfaces have a gap without shrinking the hit area', (
      tester,
    ) async {
      final graph = await tester.runAsync(() => buildGraph(starts: const []));
      await pumpScreen(tester, graph!, const CalendarScreen());

      final surfaces = <Rect>[];
      final insets = tester.widgetList<Padding>(
        find.descendant(
          of: find.byType(CalendarScreen),
          matching: find.byType(Padding),
        ),
      );
      for (final inset in insets) {
        if (inset.padding != const EdgeInsets.symmetric(horizontal: 3)) {
          continue;
        }
        final stack = find.descendant(
          of: find.byWidget(inset),
          matching: find.byType(Stack),
        );
        if (stack.evaluate().isNotEmpty) {
          surfaces.add(tester.getRect(stack.first));
        }
      }

      expect(surfaces.length, greaterThan(1));
      var foundAdjacentPair = false;
      for (final first in surfaces) {
        for (final second in surfaces) {
          if ((first.top - second.top).abs() < 0.01 &&
              second.left > first.right) {
            foundAdjacentPair = true;
            expect(second.left - first.right, greaterThanOrEqualTo(5.9));
          }
        }
      }
      expect(foundAdjacentPair, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('falls back to plain dates with no history', (tester) async {
      final graph = await tester.runAsync(() => buildGraph(starts: const []));
      await pumpScreen(tester, graph!, const CalendarScreen());

      expect(tester.takeException(), isNull);
      expect(
        find.text('Recorded starts only; the forecast is paused'),
        findsOneWidget,
      );
    });

    testWidgets('the inline day panel opens the retained full detail sheet', (
      tester,
    ) async {
      final now = DateTime.now();
      final graph = await tester.runAsync(() => buildGraph(starts: const []));
      await pumpScreen(tester, graph!, CalendarScreen(initialDate: now));

      final details = find.text('Full day details');
      await tester.scrollUntilVisible(
        details,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      // scrollUntilVisible returns the moment the finder matches, and the day
      // panel is built just outside the viewport - so it can report success
      // without having scrolled anything. ensureVisible is what moves the action
      // into the window, which is what makes the tap land.
      await tester.ensureVisible(details);
      await tester.pump();
      await tester.tap(details);
      await tester.pumpAndSettle();

      expect(find.byType(DayDetailSheet), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the day panel stops promising a length it has passed', (
    tester,
  ) async {
    // The hero clamped a past-estimate day back into the cycle length; the
    // calendar's day panel did the opposite and printed "day 30 of 29" - a
    // bigger number inside a smaller promise. Same missing rule, opposite
    // failure, so the sweep runs on this screen too.
    final now = DateTime.now();
    final graph = await tester.runAsync(
      () => buildGraph(starts: [now.subtract(const Duration(days: 41))]),
    );
    await pumpScreen(tester, graph!, CalendarScreen(initialDate: now));
    expect(tester.takeException(), isNull);
    expectNoInvertedDayCounts(tester, 'Calendar, forty-one days on');
  });

  // --------------------------------------------------------------- Insights --

  group('Insights screen', () {
    testWidgets('the screen summarises before it makes you open anything', (
      tester,
    ) async {
      final started = DateTime.now().subtract(const Duration(days: 12));
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const InsightsScreen());

      expect(tester.takeException(), isNull);
      expect(find.text('Insights'), findsOneWidget);

      // Summary first: the stat card and the length chart are on screen.
      expect(find.text('Average cycle'), findsOneWidget);
      expect(find.text('Steady'), findsOneWidget);
      expect(find.text('Forecast score'), findsOneWidget);
      expect(find.text('CYCLE LENGTH'), findsOneWidget);

      // One recorded start and no completed cycle: the chart says so plainly
      // instead of drawing an empty axis.
      expect(find.text('Not enough cycles yet'), findsOneWidget);

      // The estimate and the heat chart sit below the fold, so scroll to them
      // rather than opening anything.
      await tester.scrollUntilVisible(find.text('THE ESTIMATE'), 240);
      await tester.pump();
      expect(find.text('THE ESTIMATE'), findsOneWidget);
      expect(find.text('How the prediction was made'), findsOneWidget);
      // The environment chart's eyebrow is the one string on this screen that
      // differs between the two releases, so the test asks the compiled voice for
      // it instead of quoting a sentence. That keeps the assertion true in both
      // builds rather than pinning the suite to one of them.
      final aroundLabel = Voice.current.insightsEyebrow.toUpperCase();
      await tester.scrollUntilVisible(find.text(aroundLabel), 240);
      await tester.pump();
      expect(find.text(aroundLabel), findsOneWidget);
    });

    testWidgets('the cycle-length page shows the chart and its empty state', (
      tester,
    ) async {
      final started = DateTime.now().subtract(const Duration(days: 12));
      final graph = await tester.runAsync(() => buildGraph(starts: [started]));
      await pumpScreen(tester, graph!, const CycleLengthPage());

      expect(tester.takeException(), isNull);
      // No completed cycle length exists yet, so the chart says so plainly
      // instead of drawing an empty axis.
      expect(find.text('Not enough cycles yet'), findsOneWidget);
      expect(
        find.text('Standard deviation needs at least two completed cycles.'),
        findsOneWidget,
      );
    });

    testWidgets('recorded cycles render the inline chart and estimate', (
      tester,
    ) async {
      final now = DateTime.now();
      final graph = await tester.runAsync(
        () => buildGraph(
          starts: [
            now.subtract(const Duration(days: 59)),
            now.subtract(const Duration(days: 30)),
            now.subtract(const Duration(days: 2)),
          ],
        ),
      );
      await pumpScreen(tester, graph!, const InsightsScreen());

      // The length chart and the estimate both render inline, with the
      // headline naming the next period and its window.
      expect(tester.takeException(), isNull);
      expect(find.text('CYCLE LENGTH'), findsOneWidget);
      // The estimate sits below the fold once cycles are recorded, so scroll
      // to it before inspecting its contents.
      await tester.scrollUntilVisible(find.text('THE ESTIMATE'), 240);
      await tester.pump();
      expect(find.text('THE ESTIMATE'), findsOneWidget);
      expect(find.textContaining('Next period'), findsOneWidget);
      expect(find.text('Fused estimate'), findsOneWidget);
    });

    testWidgets('summary cards open the retained detail pages', (tester) async {
      final graph = await tester.runAsync(() => buildGraph(starts: const []));
      await pumpScreen(tester, graph!, const InsightsScreen());

      Future<void> check(String label, Type pageType) async {
        final action = find.text(label);
        // The Insights screen nests scrollables (the vertical list plus a chart
        // inside it), so the default `find.byType(Scrollable)` resolves to more
        // than one and scrollUntilVisible threw "Too many elements". Name the
        // list. ensureVisible then guarantees the action is actually reachable.
        // The finder must resolve to the Scrollable itself, not to the ListView
        // inside it: `scrollUntilVisible` casts the widget it finds to
        // `Scrollable`. Depth-first, the outermost scrollable is the first.
        await tester.scrollUntilVisible(
          action,
          240,
          scrollable: find
              .descendant(
                of: find.byType(InsightsScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(action);
        await tester.pump();
        await tester.tap(action);
        // Not pumpAndSettle: these detail pages can show an indeterminate
        // progress indicator (heat fetch, prediction weighting), which animates
        // until the data lands, so "settle" never arrives. A bounded pump drives
        // the route transition and leaves the spinner honest.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(pageType), findsOneWidget, reason: label);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        // Drain the pop. While a route is animating out, the Navigator's
        // overlay keeps an AbsorbPointer over the screen, so a tap issued
        // before it finishes hits the barrier instead of the next card's
        // action - which reads as a dead button but is only a test pacing bug.
        for (var step = 0; step < 12; step++) {
          await tester.pump(const Duration(milliseconds: 100));
          if (find.byType(pageType).evaluate().isEmpty) break;
        }
        await tester.pump();
      }

      await check('Open detailed cycle length', CycleLengthPage);
      await check('Open prediction method', PredictionPage);
      await check('Open heat and cycle details', HeatCyclePage);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an empty database still renders the screen', (tester) async {
      final graph = await tester.runAsync(() => buildGraph(starts: const []));
      await pumpScreen(tester, graph!, const InsightsScreen());

      expect(tester.takeException(), isNull);
      expect(find.text('Average cycle'), findsOneWidget);
      expect(find.text('Not enough cycles yet'), findsOneWidget);
    });
  });
}

/// The providers under test, bundled so a test can assert on state as well as
/// on the rendered tree.
class _Graph {
  _Graph({
    required this.settings,
    required this.cycles,
    required this.preferences,
    required this.symptoms,
    required this.climate,
    required this.prediction,
  });

  final SettingsProvider settings;
  final CycleProvider cycles;
  final PreferencesProvider preferences;
  final SymptomsProvider symptoms;
  final ClimateProvider climate;
  final PredictionProvider prediction;
}

/// No screen may print a day count larger than the length it claims to end at.
///
/// Written as a sweep over the rendered tree rather than an assertion about one
/// widget, because this is not one bug: the hero clamped the day *into* the
/// length ("Day 29 of 29" under "1 day late") and the calendar's day panel
/// failed to clamp and printed the opposite nonsense ("day 30 of 29"). Any
/// screen can acquire a third. Whatever renders the phrase, the numbers have to
/// agree with each other.
void expectNoInvertedDayCounts(
  WidgetTester tester,
  String where, {
  bool requireCount = true,
}) {
  var seen = 0;
  for (final text in tester.widgetList<Text>(find.byType(Text))) {
    final value = text.data ?? '';
    final match = RegExp(r'[Dd]ay (\d+) of (\d+)').firstMatch(value);
    if (match == null) continue;
    seen++;
    final day = int.parse(match.group(1)!);
    final length = int.parse(match.group(2)!);
    expect(
      day,
      lessThanOrEqualTo(length),
      reason:
          '$where printed "$value": a count past the length it promises ends at',
    );
  }
  if (requireCount) {
    expect(
      seen,
      greaterThan(0),
      reason: '$where never rendered a day count at all',
    );
  }
}
