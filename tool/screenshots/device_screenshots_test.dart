// Generates the screenshots used in the README and on the landing page.
//
// These are renders of the real widget tree, not mockups: the same providers,
// the same theme, the same bundled fonts, seeded with a plausible history. Run
// with
//
//   flutter test tool/screenshots/screenshots_test.dart --update-goldens
//
// which writes PNGs into docs/screenshots/. It lives outside test/ so that a
// normal `flutter test` run never regenerates them or compares them.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/climate_snapshot.dart';
import 'package:elara_app/data/models/cycle_mode.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/data/models/preference.dart';
import 'package:elara_app/data/models/symptom.dart';
import 'package:elara_app/data/ways_copy.dart';
import 'package:elara_app/providers/climate_provider.dart';
import 'package:elara_app/data/models/consent_record.dart';
import 'package:elara_app/providers/consent_provider.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/prediction_provider.dart';
import 'package:elara_app/providers/preferences_provider.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/providers/reminders_provider.dart';
import 'package:elara_app/providers/update_provider.dart';
import 'package:elara_app/providers/symptoms_provider.dart';
import 'package:elara_app/screens/root_scaffold.dart';
import 'package:elara_app/screens/settings/settings_screen.dart';
import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/utils/phase_timeline.dart';
import 'package:elara_app/services/backup_service.dart';
import 'package:elara_app/services/climate_service.dart';
import 'package:elara_app/services/notification_service.dart';
import 'package:elara_app/services/prediction_service.dart';
import 'package:elara_app/theme/elara_layout.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/status_bar_scrim.dart';
import 'package:elara_app/widgets/primitives.dart';
import 'package:elara_app/utils/voice.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The reporter's phone: a Redmi Note 13 4G, 1080x2400 at 2.75x, which is
/// 392.7 x 872.7dp logical.
///
/// The committed screenshots use a Pixel 7 class 390x844, and every layout
/// complaint the user has ever filed passed that render first. This renders at
/// the phone the complaints come from, so "looks right on my screen" can be
/// checked without them having to send a screenshot and wait for a release.
///
/// Logical size is derived from the physical pixels rather than written as
/// 393x873, so the PNG comes out at exactly 1080x2400 and can be compared
/// against a device screenshot pixel for pixel.
const double _deviceDpr = 2.75;

/// The phone's system insets, in dp: a 30dp status bar (what a 24dp-tall
/// Display cutout reports at this density after the physical-to-logical
/// conversion) and a 48dp three-button navigation bar. The Redmi ships with
/// gesture navigation by default, where the bar is ~16dp, so these are the
/// generous end - and are labelled as such rather than passed off as measured.
const double _statusBar = 30;
const double _navBar = 48;
const Size _logicalSize = Size(1080 / _deviceDpr, 2400 / _deviceDpr);

/// The phone's device pixel ratio. Logical size is derived from it and the
/// rasteriser multiplies by it, so the PNG comes out at exactly 1080x2400 - the
/// panel a screenshot from the device can be laid against pixel for pixel.
const double _pixelRatio = _deviceDpr;

/// Every window the app claims to support, in one list, so the renders and the
/// assertions that judge them cannot drift apart.
///
/// Logical size, the DPR the PNG comes out at, and the two system insets a
/// device of that shape reports. The reporter's own phone is not here: it is
/// [_logicalSize] and has its own tests.
///
/// What the range is for:
///
///  * 320 to 428 wide. A gutter or a card that is a fixed fraction of the
///    width is right at one end and wrong at the other, and 360 is where most
///    Android phones actually sit - including the second phone this app is
///    now tested on, a 720x1600 panel at DPR 2.
///  * 568 to 1280 tall, because `isShort` (520) and the rail's minimum
///    height (520) both live inside that range and are easy to fall off.
///  * 768 and 1024 wide, where the bottom bar becomes a side rail and every
///    bar rule stops applying.
const List<(String, Size, double, double, double)> _windows = [
  ('iphone-se', Size(320, 568), 2.0, 20.0, 0.0),
  ('small-phone', Size(360, 640), 3.0, 24.0, 48.0),
  ('android-mid', Size(360, 800), 2.0, 24.0, 48.0),
  ('android-large', Size(412, 915), 2.625, 24.0, 48.0),
  ('iphone-pro-max', Size(428, 926), 3.0, 47.0, 34.0),
  ('tablet-portrait', Size(768, 1024), 2.0, 24.0, 20.0),
  ('tablet', Size(800, 1280), 2.0, 24.0, 20.0),
  ('tablet-landscape', Size(1024, 768), 2.0, 24.0, 20.0),
  // The phone turned sideways, with the height a browser or a video app
  // leaves it: 393 is the raw rotated screen, and at that height the floating
  // bar and the centre button cover the card the capture exists to show.
  ('landscape', Size(873, 470), 2.7515, 24.0, 16.0),
];

final GlobalKey _frameKey = GlobalKey();

/// Locates the SDK's icon font, which a headless render must be given because
/// there is no system font to fall back on.
String? _findMaterialIcons() {
  final fromEnvironment = Platform.environment['FLUTTER_ROOT'];
  // Derived from the running Dart VM: <sdk>/bin/cache/dart-sdk/bin/dart.
  final fromExecutable = Platform.resolvedExecutable.split('/bin/').first;
  final roots = <String>[?fromEnvironment, fromExecutable];

  for (final root in roots) {
    final candidate =
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    if (File(candidate).existsSync()) return candidate;
  }
  return null;
}

/// Loads the bundled fonts. A headless render has no system fonts, so every
/// family the app draws with has to be loaded by hand.
Future<void> loadBundledFonts() async {
  await _loadFont('Hind Siliguri', [
    'assets/fonts/HindSiliguri-Regular.ttf',
    'assets/fonts/HindSiliguri-Medium.ttf',
    'assets/fonts/HindSiliguri-SemiBold.ttf',
    'assets/fonts/HindSiliguri-Bold.ttf',
  ]);
  await _loadFont('Newsreader', [
    'assets/fonts/Newsreader-Regular.ttf',
    'assets/fonts/Newsreader-Medium.ttf',
    'assets/fonts/Newsreader-SemiBold.ttf',
    'assets/fonts/Newsreader-Bold.ttf',
  ]);
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();
}

/// Plausible late-monsoon Dhaka weather, so the strips and charts show real
/// numbers instead of the seasonal estimate.
String _meteoBody(DateTime day) => jsonEncode({
  'latitude': 23.81,
  'longitude': 90.41,
  'daily': {
    'time': [
      '${day.year}-${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}',
    ],
    'temperature_2m_mean': [31.2],
    'relative_humidity_2m_mean': [82],
    'sunshine_duration': [19800],
    'precipitation_sum': [1.2],
  },
});

String get _aqBody => jsonEncode({
  'results': [
    {
      'country': {'code': 'BD', 'name': 'Bangladesh'},
      'measurements': [
        {
          'parameter': {'name': 'pm25'},
          'value': 46.0,
        },
      ],
    },
  ],
});

http.Client _network() => MockClient((request) async {
  if (request.url.host == 'api.open-meteo.com') {
    return http.Response(_meteoBody(DateTime.now()), 200);
  }
  if (request.url.host == 'api.openaq.org') {
    return http.Response(_aqBody, 200);
  }
  return http.Response('not found', 404);
});

/// Deterministic settling: a frame, then real time for the sqflite reads the
/// screens kick off on init, then another frame. Never pumpAndSettle, since a
/// loading spinner animates forever and would time the test out.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pump();
  // Advance the *fake* clock past the longest animation in the app. The
  // entrance fade is 200 ms and the phase chip's colour move is 200 ms, and
  // `pump(Duration.zero)` does not move either: the screenshots in docs/ used
  // to show the Today heading at about 25% opacity and the phase chip's fill
  // half-way between its old colour and its new one, because the capture was
  // taken a few frames into the fade. Letting the animation finish makes the
  // image show the screen a person actually sees.
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 16));

  // Two frames are not always enough. The Calendar's month grid sits inside a
  // slide whose controller is started from build(), and Insights' numbers ride
  // an ElaraCountUp - both only reach their resting state on a tick that lands
  // after the screen has mounted. When a capture won the race, the month grid
  // was caught on its first frame (an empty card, whole weeks missing) and the
  // Insights figures were caught a fifth of the way up their fade. A real
  // device never shows either, which is how this was confirmed to be the
  // capture and not the app. One more second of fake clock, in two steps, lets
  // every entrance animation in this app finish.
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
}

/// Scroll behavior used by the headless renderer.
///
/// material_ui's default [MaterialScrollBehavior] decorates every Scrollable
/// with a [StretchingOverscrollIndicator] on the (default) Android test
/// platform. That sliver needs real viewport geometry and crashes during
/// layout under the widget-test binding with "Null check operator used on a
/// null value". The overscroll glow is invisible in a static screenshot, so
/// the renderer skips it and passes the child through unchanged.
class _ScreenshotScrollBehavior extends MaterialScrollBehavior {
  const _ScreenshotScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // The four bundled weights. A headless render has no system fonts, so
    // every family the app draws with has to be loaded by hand here.
    await _loadFont('Hind Siliguri', [
      'assets/fonts/HindSiliguri-Regular.ttf',
      'assets/fonts/HindSiliguri-Medium.ttf',
      'assets/fonts/HindSiliguri-SemiBold.ttf',
      'assets/fonts/HindSiliguri-Bold.ttf',
    ]);
    // The display serif the theme draws every big number, heading and
    // countdown in. Without it the headless render has no font for those
    // glyphs and the numbers render as solid boxes.
    await _loadFont('Newsreader', [
      'assets/fonts/Newsreader-Regular.ttf',
      'assets/fonts/Newsreader-Medium.ttf',
      'assets/fonts/Newsreader-SemiBold.ttf',
      'assets/fonts/Newsreader-Bold.ttf',
    ]);
    // The incumbent family, kept only so that the font comparison can still
    // render the screens in it. The app does not ship it.
    await _loadFont('DM Sans', [
      'tool/fonts/comparison/assets/DMSans-Regular.ttf',
      'tool/fonts/comparison/assets/DMSans-Medium.ttf',
      'tool/fonts/comparison/assets/DMSans-Bold.ttf',
    ]);
    // Icons come from the SDK, since a headless test has no system icon font.
    // The path is resolved rather than hardcoded, so this runs on a developer
    // machine and on a CI runner without edits.
    final icons = _findMaterialIcons();
    if (icons == null) {
      throw StateError(
        'MaterialIcons-Regular.otf not found. Set FLUTTER_ROOT to the Flutter '
        'SDK, or run `flutter precache --universal`.',
      );
    }
    // The Bengali fallback the incumbent family used, loaded so that the
    // font comparison can still render the screens in it.
    await _loadFont('Noto Sans Bengali', [
      'tool/fonts/comparison/assets/NotoSansBengali-Subset.ttf',
    ]);
    await _loadFont('MaterialIcons', [icons]);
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

  /// Fictional, deliberately unremarkable preferences and one reported symptom.
  ///
  /// The home screen is more honest with real inputs: a suggestion with a
  /// stated source ("She told you this") reads very differently from one the
  /// app guessed, and the README should show the former.
  Future<void> seedPreferences() async {
    final now = DateTime.now();
    await db.insertPreference(
      Preference(
        category: PreferenceCategory.food,
        value: 'warm khichuri, not spicy',
        source: PreferenceSource.herAnswer,
        status: PreferenceStatus.confirmed,
        shared: true,
        updatedAt: now.subtract(const Duration(days: 6)),
      ),
    );
    await db.insertPreference(
      Preference(
        category: PreferenceCategory.comfort,
        value: 'the grey blanket, kept warm',
        source: PreferenceSource.herAnswer,
        status: PreferenceStatus.confirmed,
        shared: true,
        updatedAt: now.subtract(const Duration(days: 6)),
      ),
    );
    await db.insertPreference(
      Preference(
        category: PreferenceCategory.gesture,
        value: 'notes rather than phone calls',
        source: PreferenceSource.herAnswer,
        status: PreferenceStatus.confirmed,
        // Hidden on purpose: the screenshot shows that a private answer is
        // possible and is marked as such.
        shared: false,
        updatedAt: now.subtract(const Duration(days: 12)),
      ),
    );
    await db.insertPreference(
      Preference(
        category: PreferenceCategory.dateIdea,
        value: 'a short walk after Maghrib',
        source: PreferenceSource.partnerObservation,
        status: PreferenceStatus.confirmed,
        shared: true,
        updatedAt: now.subtract(const Duration(days: 3)),
      ),
    );
    await db.insertPreference(
      Preference(
        category: PreferenceCategory.avoid,
        value: 'being asked to choose when she is tired',
        source: PreferenceSource.partnerObservation,
        status: PreferenceStatus.unconfirmed,
        shared: true,
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
    );

    await db.upsertSymptom(
      Symptom(
        date: now.subtract(const Duration(days: 1)),
        kind: SymptomKind.fatigue,
        severity: 2,
        note: null,
        createdAt: now,
      ),
    );
  }

  /// Five recorded starts, roughly a 29 day rhythm.
  ///
  /// [daysSinceLastStart] moves the whole series so that today lands in a
  /// particular phase: the landing page changes its colour and its screenshot
  /// with the phase of the cycle, and those four images have to be renders of a
  /// history that actually puts the app in that phase — not four copies of one
  /// screen with a different caption.
  Future<void> seed({int daysSinceLastStart = 9}) async {
    final today = DateTime.now();
    // Offsets count backwards from today, so a *smaller* offset means the
    // period started more recently. Moving the series forward by the difference
    // is what lands today in the requested phase.
    final shift = daysSinceLastStart - 9;
    final offsets = [125, 97, 68, 39, 9].map((o) => o + shift).toList();
    for (final offset in offsets) {
      await db.insertCycle(
        CycleEntry(
          startDate: today.subtract(Duration(days: offset)),
          duration: 5,
        ),
      );
    }

    await seedPreferences();

    // Thirty days of cached climate so the heat-index chart has a series.
    for (var i = 29; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final heat = 33.0 + (i % 5) * 1.4;
      await db.upsertClimate(
        ClimateSnapshot(
          date: day,
          temperature: heat - 5.5,
          humidity: 78 + (i % 4),
          heatIndex: heat,
          sunshineHours: 4.5 + (i % 3) * 0.6,
          pm25: 38 + (i % 7) * 2,
          aqiCategory: 'Unhealthy for Sensitive Groups',
          fetchedAt: day,
        ),
      );
    }
  }

  /// Loads the providers over the seeded database.
  ///
  /// Everything here awaits real sqflite futures, so it must run inside
  /// [WidgetTester.runAsync]; under the test's fake clock those futures never
  /// complete and the test hangs.
  Future<_Graph> buildGraph(WidgetTester tester) async {
    late _Graph graph;
    await tester.runAsync(() async {
      final climateService = ClimateService(
        database: db,
        httpClient: _network(),
        timeout: const Duration(seconds: 1),
      );
      final consent = ConsentProvider(database: db);
      final settings = SettingsProvider(database: db);
      final cycles = CycleProvider(database: db);
      final climate = ClimateProvider(climateService: climateService);
      final prediction = PredictionProvider(
        predictionService: PredictionService(
          database: db,
          climateService: climateService,
        ),
      );
      final preferences = PreferencesProvider(database: db);
      final symptoms = SymptomsProvider(database: db);

      await consent.load();
      // A real user reaches these screens through the consent gate, so the
      // capture must show a recorded decision. Without this the Settings card
      // reads "Not recorded" while the app displays cycle data, which would be
      // both misleading in the README and a contradiction of the gate.
      if (consent.state != ConsentState.granted) {
        await consent.grant(method: ConsentMethod.setup);
      }
      await settings.load();
      await cycles.load();
      await prediction.refresh();
      await climate.load();
      await preferences.load();
      await symptoms.load();

      graph = _Graph(
        consent: consent,
        settings: settings,
        cycles: cycles,
        climate: climate,
        prediction: prediction,
        preferences: preferences,
        symptoms: symptoms,
      );
    });
    return graph;
  }

  Future<void> pumpApp(
    WidgetTester tester,
    _Graph graph, {
    bool dark = false,
  }) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<DatabaseHelper>.value(value: db),
          // Settings now renders the privacy card, which reads consent state
          // and offers export and deletion.
          ChangeNotifierProvider<ConsentProvider>.value(value: graph.consent),
          Provider<BackupService>(create: (_) => BackupService(database: db)),
          Provider<NotificationRescheduler>(create: (_) => _NoopRescheduler()),
          ChangeNotifierProvider<SettingsProvider>.value(value: graph.settings),
          ChangeNotifierProvider<CycleProvider>.value(value: graph.cycles),
          ChangeNotifierProvider<ClimateProvider>.value(value: graph.climate),
          ChangeNotifierProvider<PredictionProvider>.value(
            value: graph.prediction,
          ),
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
          // RootScaffold watches the shell swipe progress, which main.dart
          // provides; the headless render must supply it too. A ValueNotifier
          // is a Listenable, so it needs ListenableProvider rather than a
          // plain Provider.
          ListenableProvider<ValueNotifier<double>>.value(
            value: ValueNotifier<double>(0),
          ),
        ],
        child: RepaintBoundary(
          key: _frameKey,
          // The theme follows the phase, exactly as main.dart builds it. A
          // capture that used the neutral theme drew a honey accent under a
          // rose hero panel, and the screenshots on the website then showed a
          // contradiction the app itself does not have.
          child: Builder(
            builder: (context) {
              final phaseKey = phaseKeyOfResult(
                context.watch<PredictionProvider>().result,
              );
              // The phone's real insets, which the headless window does not
              // have. Without them every capture sat about 30dp too high: the
              // status bar was not reserved, so the pinned Today title started
              // at y=0 and overlapped the hero, and the body ran to the bottom
              // edge with no navigation-bar inset - neither of which happens on
              // the device. A render that is 1080x2400 but not *the phone* is
              // the same half-truth this workflow exists to remove.
              return MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(
                    top: _statusBar,
                    bottom: _navBar,
                  ),
                  viewPadding: const EdgeInsets.only(
                    top: _statusBar,
                    bottom: _navBar,
                  ),
                ),
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  scrollBehavior: const _ScreenshotScrollBehavior(),
                  theme: dark
                      ? ElaraTheme.dark(phaseKey: phaseKey)
                      : ElaraTheme.light(phaseKey: phaseKey),
                  home: const RootScaffold(),
                ),
              );
            },
          ),
        ),
      ),
    );

    await settle(tester);
  }

  /// Rasterises the framed app at the phone's size and writes it to
  /// docs/screenshots-device.
  ///
  /// Rendering directly, rather than through matchesGoldenFile, keeps the file
  /// write inside [WidgetTester.runAsync]: golden comparisons await real disk
  /// I/O, which cannot complete under the test's fake clock.
  Future<void> capture(WidgetTester tester, String name) async {
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(_frameKey),
    );

    // The one shadow in the design system should be visible in a screenshot.
    // Restored inside the test body, since the framework asserts that painting
    // debug flags are unchanged before teardown runs.
    debugDisableShadows = false;
    try {
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: _pixelRatio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        // Not `docs/screenshots/`: these are evidence for one phone's review,
        // not the images the README ships.
        final file = File('docs/screenshots-device/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        // ignore: avoid_print
        print('wrote ${file.path} (${(await file.length()) ~/ 1024} KB)');
      });
    } finally {
      debugDisableShadows = true;
    }
  }

  /// Renders a page at a size that is not the phone, into its own folder.
  ///
  /// The app was tuned against one 393x873dp window. "How you made it responsive
  /// for my screen, can you do it for all others" is checked here: three windows
  /// that are not that one, each with the insets a real device of that shape
  /// reports. A layout that only works at one width is not responsive, it is
  /// fitted - and this is the only way to see the difference.
  ///
  /// Sizes are the logical size, and the PNG comes out at that size times the
  /// DPR, which is what the display actually reports on those devices:
  ///  * small phone  360x640 @3.0   -> 1080x1920  (older Android, Nokia, Moto G)
  ///  * iPhone SE    320x568 @2.0   -> 640x1136   (the narrowest still in use)
  ///  * tablet       800x1280 @2.0  -> 1600x2560  (iPad Mini, Tab A)
  ///  * landscape    873x393 @2.75  -> 2401x1080  (this phone turned sideways)
  Future<void> captureAt(
    WidgetTester tester,
    String name,
    Size logical,
    double dpr,
  ) async {
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(_frameKey),
    );
    debugDisableShadows = false;
    try {
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: dpr);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File('docs/screenshots-device/sizes/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        // ignore: avoid_print
        print('wrote ${file.path} (${(await file.length()) ~/ 1024} KB)');
      });
    } finally {
      debugDisableShadows = true;
    }
  }

  /// Rasterises the framed app and writes it to an arbitrary path.
  ///
  /// Used by the font comparison, whose images do not belong in
  /// docs/screenshots/.
  Future<void> captureTo(WidgetTester tester, String path) async {
    final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
      find.byKey(_frameKey),
    );
    debugDisableShadows = false;
    try {
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: _pixelRatio);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final file = File(path);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        // ignore: avoid_print
        print('wrote ${file.path} (${(await file.length()) ~/ 1024} KB)');
      });
    } finally {
      debugDisableShadows = true;
    }
  }

  /// Sizes the fake window that Flutter lays out into.
  /// Sets the window, and the system insets a device of that shape reports.
  ///
  /// [insets] defaults to the phone's, so every existing capture is unchanged.
  /// Without this the harness reports a status bar of zero, and a page that
  /// reserves `padding.top` lays its title out at y=0 - which is why the
  /// earliest renders showed the Today title lying across the hero card, and
  /// why "no insets" was a bug in the camera rather than in the app.
  void setViewport(
    WidgetTester tester,
    Size size, {
    EdgeInsets insets = const EdgeInsets.only(top: 30, bottom: 48),
  }) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(
      left: insets.left,
      top: insets.top,
      right: insets.right,
      bottom: insets.bottom,
    );
    tester.view.viewPadding = FakeViewPadding(
      left: insets.left,
      top: insets.top,
      right: insets.right,
      bottom: insets.bottom,
    );
  }

  testWidgets('screenshots phone light', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await capture(tester, 'today');

    await tester.tap(find.text('Calendar'));
    await settle(tester);
    await capture(tester, 'calendar');

    await tester.tap(find.text('Insights'));
    await settle(tester);
    await capture(tester, 'insights');

    await tester.tap(find.text('Settings'));
    await settle(tester);
    await capture(tester, 'settings');
  });

  /// The sheet behind the hero's info button. `shots/06-how-sure.png` is one of
  /// the reference captures, so the port has to be able to produce it.
  testWidgets('screenshots how sure sheet', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.byKey(const Key('hero-how-sure')));
    await settle(tester);
    await capture(tester, 'how-sure');
  });

  /// The same sheet in dark. It only existed in light, which is why the sheet
  /// being cream-on-cream in dark mode survived three rounds of screenshots:
  /// the capture that would have shown it was never taken.
  testWidgets('screenshots how sure sheet dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);

    await tester.tap(find.byKey(const Key('hero-how-sure')));
    await settle(tester);
    await capture(tester, 'how-sure-dark');
  });

  /// And the Ways sheet in dark, for the same reason: it was the other sheet
  /// that forced a light palette onto a themed surface.
  testWidgets('screenshots ways sheet dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);

    await tester.tap(find.text('See all').first);
    await settle(tester);
    await capture(tester, 'ways-sheet-dark');
  });

  /// The date sheet, in the state it is opened in: today selected, this month
  /// on screen, the rest of the month behind it. This is the screen the bug
  /// report was about ("today is 8 December, touch 2 December"), so it has a
  /// reference capture of its own.
  testWidgets('screenshots date sheet', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    // Seed history and open the Calendar tab: the date sheet is reached from
    // the Calendar header's "Period start" button, not from the onboarding
    // card (which no longer carries a "Pick a date" chip).
    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.text('Calendar'));
    await settle(tester);
    await tester.tap(find.text('Period start'));
    await settle(tester);
    // The sheet's heading is whatever the flow passes in - "Which day did it
    // start?" for a period start - not the fixed "Pick a date" this used to
    // look for. It had never matched, so this capture had been failing and
    // taking the whole job red with it.
    expect(find.text('Which day did it start?'), findsOneWidget);
    await capture(tester, 'date-sheet');
  });

  /// The same page at every window that is not this phone.
  ///
  /// Each is a plain Today, plus the two card rows, because the rows are where
  /// a fixed fraction of the screen used to break: 84% of a 360dp phone and 84%
  /// of an 800dp tablet are not the same design. The harness sets the insets
  /// each shape actually reports, so the reserved space is honest too.
  for (final (label, logical, dpr, top, bottom) in _windows) {
    testWidgets('screenshots Today at $label', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(
        tester,
        logical,
        insets: EdgeInsets.only(top: top, bottom: bottom),
      );
      await tester.runAsync(seed);
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);
      await captureAt(tester, 'today-$label', logical, dpr);
    });

    testWidgets('screenshots the card rows at $label', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(
        tester,
        logical,
        insets: EdgeInsets.only(top: top, bottom: bottom),
      );
      await tester.runAsync(seed);
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);
      // Down to the rows, then a measured nudge so the section clears the
      // floating bar. A fixed fraction of the height was the wrong tool: on a
      // tall phone it landed correctly by luck, and in landscape it left the
      // card's body behind the bar - which reads as the clipping bug when it is
      // only the camera pointing at the wrong place.
      await tester.drag(
        find.byType(CustomScrollView).first,
        Offset(0, -logical.height * 0.62),
      );
      await settle(tester);
      final heading = find.text('Ways to help');
      // A tablet has a side rail and no bottom bar, so there is nothing to
      // clear and nothing to measure: `getRect` on a missing bar throws, which
      // is what turned the tablet render red.
      final bar = find.byType(ElaraNavBar);
      if (heading.evaluate().isNotEmpty && bar.evaluate().isNotEmpty) {
        // Leave the heading a third of the way into the clear area.
        final barTop = tester.getRect(bar).top;
        final target = barTop / 3;
        final delta = tester.getRect(heading).top - target;
        if (delta.abs() > 2) {
          await tester.drag(
            find.byType(CustomScrollView).first,
            Offset(0, -delta),
          );
          await settle(tester);
        }
      }
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);

      // A full-bleed row may paint into its gutter, but its first card must
      // still be whole inside the scroll viewport. In particular, a rail must
      // not narrow the viewport until it clips the selected card's text.
      for (final rowKey in [waysRowKey, avoidRowKey]) {
        final rowFinder = find.byKey(rowKey);
        expect(rowFinder, findsOneWidget);
        final rowRect = tester.getRect(rowFinder);
        // Both card primitives, matched by predicate rather than one type: the
        // ways and avoid rows render `PhaseCard` now (a phase-tinted fill with a
        // 3dp rail), and this harness previously found nothing here and failed 9
        // of its scenarios. The geometry it guards - a first card that is whole
        // inside the viewport - applies to either box, so it must not be pinned
        // to the name of one.
        final cards = find.descendant(
          of: rowFinder,
          matching: find.byWidgetPredicate(
            (w) => w is ProtoCard || w is PhaseCard,
          ),
        );
        expect(cards, findsWidgets);
        final cardRect = tester.getRect(cards.first);
        expect(
          cardRect.left,
          greaterThanOrEqualTo(rowRect.left - 1),
          reason:
              'first card starts outside $rowKey at $label: '
              'card=$cardRect viewport=$rowRect',
        );
        expect(
          cardRect.right,
          lessThanOrEqualTo(rowRect.right + 1),
          reason:
              'first card is clipped by $rowKey at $label: '
              'card=$cardRect viewport=$rowRect',
        );
      }

      await captureAt(tester, 'rows-$label', logical, dpr);
    });
  }

  /// The same windows, asserted rather than only photographed.
  ///
  /// A render that looks right at 393x873 says nothing about 320x568, and this
  /// is the only place every size is held to the same rules: the page ends at
  /// the bar instead of under it or a button's height above it, the fade starts
  /// on the capsule's top edge, and the log button sits inside the bar without
  /// crowding a label. Each rule has its own test at the reporter's size; this
  /// is the one that stops "it works on my phone" from being the whole answer.
  for (final (label, logical, dpr, top, bottom) in _windows) {
    testWidgets('GEOMETRY: layout holds at $label', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(
        tester,
        logical,
        insets: EdgeInsets.only(top: top, bottom: bottom),
      );

      await tester.runAsync(seed);
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);

      final barFinder = find.byType(ElaraNavBar);

      // A window wide and tall enough for the rail has no bottom bar at all.
      // What has to hold there is that the bar is really gone rather than laid
      // out off-screen: every rect check below would pass on a bar nobody can
      // see.
      if (barFinder.evaluate().isEmpty) {
        expect(
          logical.width >= RootScaffold.railBreakpoint &&
              logical.height >= RootScaffold.railMinHeight,
          isTrue,
          reason:
              'no nav bar at $logical and no rail either: the window has '
              'fallen between the two layouts',
        );
        // ignore: avoid_print
        print(
          'GEOMETRY $label $logical @${dpr}x insets=$top/$bottom '
          'rail, no bottom bar',
        );
        return;
      }

      final scrims = find.byType(ElaraNavBarScrim);
      expect(
        scrims,
        findsOneWidget,
        reason: 'the fade above the bar is missing or duplicated at $logical',
      );

      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -4000),
      );
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);

      final bar = tester.getRect(barFinder);
      final scrim = tester.getRect(scrims);
      expect(
        scrim.top,
        closeTo(bar.top - ElaraLayout.navFadeRamp, 1.5),
        reason:
            'the fade does not start on the capsule\'s top edge at '
            '$logical: scrim=$scrim bar=$bar',
      );

      final last = find.textContaining('estimates from recorded history').first;
      expect(
        last,
        findsOneWidget,
        reason: 'the closing line is not on the page',
      );
      final lastRect = tester.getRect(last);
      final gap = bar.top - lastRect.bottom;
      expect(
        gap,
        inInclusiveRange(-1, 56),
        reason: gap < 0
            ? 'the closing line sits ${(-gap).toStringAsFixed(0)}dp *under* the '
                  'nav bar at $logical - hidden behind the capsule: $lastRect '
                  '$bar'
            : 'the page stops ${gap.toStringAsFixed(0)}dp above the nav bar at '
                  '$logical - a band of empty page: $lastRect $bar',
      );

      final button = tester.getRect(
        find.descendant(of: barFinder, matching: find.byTooltip('Log')),
      );
      final clear = bar.top - button.top;
      // On a short window the bar and the button both shrink (60 and 48), so
      // the size is not a constant - but "no taller than the bar it sits in"
      // and "inside the fade's opaque stretch" hold at every size.
      expect(
        button.height,
        lessThanOrEqualTo(bar.height + 0.5),
        reason:
            'the log button is taller than the bar it sits in at '
            '$logical: $button $bar',
      );
      expect(
        clear,
        greaterThan(0),
        reason:
            'the log button no longer rises out of the capsule at '
            '$logical: $button $bar',
      );
      expect(
        clear,
        lessThanOrEqualTo(ElaraNavBar.addButtonRise + 0.5),
        reason:
            'the log button is above the fade\'s opaque stretch at '
            '$logical, so page colour shows through behind its top edge: '
            '$button $bar',
      );

      for (final slot in const ['Calendar', 'Insights']) {
        final text = find.descendant(of: barFinder, matching: find.text(slot));
        if (text.evaluate().isEmpty) continue;
        final rect = tester.getRect(text);
        final crowded = slot == 'Calendar'
            ? rect.right > button.left + 0.5
            : rect.left < button.right - 0.5;
        expect(
          crowded,
          isFalse,
          reason:
              'the log button runs into the $slot label at $logical: '
              '$button $rect',
        );
      }

      // ignore: avoid_print
      print(
        'GEOMETRY $label $logical @${dpr}x insets=$top/$bottom bar=$bar '
        'gap=${gap.toStringAsFixed(1)} scrim=${scrim.top} button=$button',
      );
    });
  }

  /// The two states this app did not have before: a partner told the app that
  /// she is on hormonal contraception, and a pregnancy or loss that has stopped
  /// the counting. Both are rendered because both are screens someone will read
  /// in a hard week, and neither is an error state.
  /// One Today screen per phase.
  ///
  /// The website decides which of these to show from the date: on the tenth of
  /// the month it is ten days into a twenty-eight day cycle, so it shows the
  /// follicular one. That is a conceit, and the page says so — a website is not
  /// a person, and it has no cycle to be in.
  for (final (phase, daysAgo) in const [
    ('menstrual', 1),
    ('follicular', 8),
    ('ovulatory', 14),
    ('luteal', 21),
  ]) {
    testWidgets('screenshots the $phase phase', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(tester, _logicalSize);

      await tester.runAsync(() => seed(daysSinceLastStart: daysAgo));
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);

      await capture(tester, 'today-$phase');
    });
  }

  /// The rule this change adds, photographed twice on the same seeded body.
  ///
  /// One day past the estimate, nothing answered: the page calls it "Luteal",
  /// because `latePhaseGraceDays` is a defensible reading of a population range
  /// and the range is the best evidence the app has. One day past the estimate
  /// with "Not yet" recorded: the range is no longer the best evidence, because
  /// she has said there is no blood, so the hero says "Period late", the question
  /// stands down instead of asking twice, and the late set's own avoid and kitchen
  /// rows take the place of the luteal ones.
  ///
  /// 30 days since a start on this history puts the estimate one day back (29
  /// days since a start is due today, which is what the confirm-card scenario
  /// above depends on).
  for (final (label, answered) in const [
    ('unanswered', false),
    ('answered', true),
  ]) {
    testWidgets('screenshots one day late, $label', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(tester, _logicalSize);

      await tester.runAsync(() async {
        await seed(daysSinceLastStart: 30);
        if (answered) {
          // The production write path rather than a hand-made row: this is the
          // same call the card makes when she taps it.
          final writer = SettingsProvider(database: db);
          await writer.load();
          final now = DateTime.now();
          final ok = await writer.markPeriodAbsent(
            on: now,
            about: now.subtract(const Duration(days: 1)),
          );
          expect(ok, isTrue, reason: '${writer.lastError}');
        }
      });
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);

      expect(tester.takeException(), isNull);
      expect(
        find.text(answered ? 'Period late' : 'Luteal'),
        findsWidgets,
        reason:
            'one day late, answered=$answered: the hero did not follow the '
            'answer',
      );
      expect(
        // Asked of the voice rather than quoted: this harness renders both
        // releases, and the only thing that differs is who is being asked.
        find.text(Voice.current.periodStartedQuestion),
        answered ? findsNothing : findsWidgets,
        reason: 'a question answered today must not be asked again today',
      );

      await capture(tester, 'late-one-day-$label');

      // The rows below the fold, which is where "late gets its own content" is
      // either true or a heading with nothing under it. So the assertion is that
      // the first card sits clear of the floating bar, not merely that it exists:
      // an earlier version of this scenario parked the row under the nav bar and
      // photographed a title cut in half, which proved nothing either way.
      await tester.dragFrom(
        Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
        Offset(0, -_logicalSize.height * 0.62),
      );
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);

      final firstAvoidCard = find.textContaining(
        answered
            ? "Don't try to bring the period on with an herb"
            : 'Ways to avoid',
      );
      final barTop = tester.getRect(find.byType(ElaraNavBar)).top;
      for (var i = 0; i < 10; i++) {
        if (tester.getRect(firstAvoidCard).bottom < barTop) break;
        await tester.dragFrom(
          Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
          Offset(0, -120),
        );
        await tester.pump();
      }
      expect(
        tester.getRect(firstAvoidCard).bottom,
        lessThan(barTop),
        reason: 'the late advice has to be reachable, not hidden under the bar',
      );
      await capture(tester, 'late-one-day-$label-rows');
    });
  }

  /// The two reports from this phone, captured at this phone's size.
  ///
  /// Both are scroll-dependent, so a still of the page at rest would not show
  /// them: the compact title only exists once the large one has scrolled away.
  testWidgets('screenshots the compact title over scrolled content', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.text('Settings'));
    await settle(tester);

    // Far enough that the compact bar is fully opaque, which is the state the
    // "goes in the middle and broken in half" report describes. Measured as a
    // fraction of the viewport so it holds at any size.
    final flick = _logicalSize.height * 0.45;
    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.7),
      Offset(0, -flick),
    );
    await settle(tester);
    await capture(tester, 'settings-scrolled');

    // And Today, scrolled to the rows that sit below the fold - the ones every
    // previous review had to take on trust.
    await tester.tap(find.text('Today'));
    await settle(tester);
    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
      Offset(0, -_logicalSize.height * 0.42),
    );
    await settle(tester);
    await capture(tester, 'today-ways');

    // One more flick: "Ways to avoid" and the kitchen card start here.
    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
      Offset(0, -_logicalSize.height * 0.34),
    );
    await settle(tester);
    await capture(tester, 'today-avoid-foods');
  });

  /// "Ways to avoid", centred, with its second card peeking - the row the user
  /// says is correct, shot the way they see it.
  ///
  /// The previous capture scrolled by eye and left the row half under the
  /// floating bar, which is a bad portrait of a row that works. This one finds
  /// the section by its heading and scrolls exactly far enough to put it in
  /// the middle of the clear area above the bar, measured rather than guessed.
  testWidgets('screenshots Ways to avoid, framed', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    final heading = find.text('Ways to avoid');
    // Bring the *row* into the viewport, not the heading: the row is what has
    // to be on screen, and `scrollUntilVisible` stops as soon as its target is
    // visible at the very bottom edge - which then scrolls the heading off the
    // top on the next nudge. `ensureVisible` centres it instead.
    final todayScrollable = find
        .descendant(
          of: find.byType(CustomScrollView).first,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Avoid').first,
      200,
      scrollable: todayScrollable,
    );
    await tester.ensureVisible(heading);
    await settle(tester);

    // Put the heading a third of the way down the clear area. The nav bar and
    // its gesture inset come off the bottom before the maths, so the bar can
    // never end up over the row it is meant to show.
    // The bar's own height plus the system inset under it, read from the tree
    // so it matches whatever the layout actually reserved.
    final navBar = tester.getRect(find.byType(ElaraNavBar));
    final barInset = _logicalSize.height - navBar.top;
    final clearHeight = _logicalSize.height - barInset;
    // 0.28 rather than a third: the card is ~330dp tall at this width, and the
    // heading needs to sit high enough that the whole card clears the bar.
    final target = clearHeight * 0.28;
    final current = tester.getRect(heading).top;
    // Negative: dragging *up* scrolls the page forward, which moves the
    // heading towards the top of the screen. The first version used the raw
    // difference and scrolled the heading further up and off, so the row was
    // still cut off and the heading was hidden under the app bar.
    final delta = target - current;
    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.55),
      Offset(0, delta),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    await capture(tester, 'today-avoid-framed');
  });

  testWidgets('screenshots the card rows after a swipe', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    // Get the Ways row into frame, then swipe it once - the gesture that used
    // to overshoot a 72%-wide card by a whole viewport.
    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
      Offset(0, -_logicalSize.height * 0.42),
    );
    await settle(tester);
    // Flung by its key, on the row itself.
    //
    // Every previous version of this capture flung `find.byType(CustomScrollView)
    // .first`, which is the *vertical page*. The row was never touched, and the
    // renders that "proved" the snap worked were all showing card 0. The row
    // carries `waysRowKey` for exactly this reason.
    //
    // Three swipes, captured at each stop: the report is about the second one,
    // and an error that accumulates is invisible in a single frame.
    for (var swipe = 1; swipe <= 3; swipe++) {
      await tester.fling(find.byKey(waysRowKey), const Offset(-260, 0), 900);
      await settle(tester);
      // The settle is an animated `animateTo`; two pumps of `settle` is not it.
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      await capture(tester, 'today-ways-swiped-$swipe');
    }
  });

  testWidgets('screenshots quiet today', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);

    await tester.runAsync(
      () => graph.settings.setCycleMode(CycleMode.hormonalContraception),
    );
    await pumpApp(tester, graph);
    await capture(tester, 'today-hormonal-contraception');

    await tester.runAsync(
      () => graph.settings.setCycleMode(
        CycleMode.paused,
        reason: PauseReason.loss,
      ),
    );
    await pumpApp(tester, graph);
    await capture(tester, 'today-paused-after-loss');

    await tester.runAsync(
      () => graph.settings.setCycleMode(
        CycleMode.paused,
        reason: PauseReason.postpartum,
      ),
    );
    await pumpApp(tester, graph);
    await capture(tester, 'today-paused-after-birth');

    // And the setting itself, so the wording is reviewable in the same pass.
    await tester.runAsync(
      () => graph.settings.setCycleMode(CycleMode.predicting),
    );
    await pumpApp(tester, graph);
    await tester.tap(find.text('Settings'));
    // The screen transition is a fade and a rise, so one settle can land
    // mid-animation and capture a frame that is offset by a few pixels.
    await settle(tester);
    await tester.tap(find.text('Cycle mode'));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await capture(tester, 'settings-cycle-mode');
  });

  // The guidance section sits below the fold on a 390x844 phone. Scrolling the
  // real screen, rather than laying it out into an imaginary taller device and
  // cropping, keeps the capture an honest viewport: what is on show is what a
  // person sees after one flick.
  testWidgets('screenshots guidance light', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    // Far enough that the guidance section is fully in frame with the hero
    // still visible above it. This used to drag -215, which scrolled the hero's
    // rounded top corners up under the pinned app bar and clipped them square —
    // so the committed shot of the guidance section looked like a broken hero
    // rather than like a scrolled page. The point of this screenshot is the
    // guidance, and it is fully readable at a smaller offset.
    await tester.dragFrom(const Offset(195, 500), const Offset(0, -120));
    await settle(tester);
    await capture(tester, 'today-action');
  });

  testWidgets('screenshots guidance dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);

    await tester.dragFrom(const Offset(195, 500), const Offset(0, -120));
    await settle(tester);
    await capture(tester, 'today-action-dark');
  });

  /// The three states every round of this has been argued about without a
  /// picture: a period that is overdue, the same page scrolled to where the
  /// floating bar overlaps the content, and the confirm card that only exists
  /// on the day the estimate lands.
  ///
  /// They are rendered here rather than waiting for a screenshot from a phone
  /// because "today" is day 10 of 29 in the seeded series: the late state and
  /// the confirm card are both gated off, so neither has ever been on screen.
  /// A state nobody can look at is a state nobody can check.
  testWidgets('screenshots an overdue period, dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    // 39 days since the last start on a 28-day cycle: the engine classifies
    // the phase `unknown` and the estimate is 10 days overdue. This is the
    // case that rendered cream-on-cream and said "Not classified".
    await tester.runAsync(() => seed(daysSinceLastStart: 39));
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);

    await capture(tester, 'today-overdue-dark');
  });

  testWidgets('screenshots an overdue period, light', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(() => seed(daysSinceLastStart: 39));
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await capture(tester, 'today-overdue');
  });

  /// Where the floating bar meets the page.
  ///
  /// The report had two red lines drawn on it: a hard edge through a card's
  /// title, and a strip labelled "blank space" under the last line of text.
  /// Both were the fade above the bar, painted the wrong way round. This parks
  /// the page at the offset that showed them and takes the same picture.
  testWidgets('screenshots the nav overlap, dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);

    // The reported position: the confirm/hero card off the top, a card body
    // running under the bar.
    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
      Offset(0, -_logicalSize.height * 0.30),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    await capture(tester, 'today-nav-overlap-dark');
  });

  testWidgets('screenshots the nav overlap, light', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
      Offset(0, -_logicalSize.height * 0.30),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    await capture(tester, 'today-nav-overlap');
  });

  /// The confirm card: the question the app never used to ask.
  ///
  /// It only exists on the day (or after the day) the forecast lands, and the
  /// seeded series puts "today" ten days before that - so this widget has never
  /// been on screen, in a render or on the phone. The whole point of the feature
  /// is that a forecast can be corrected by what actually happened, which is
  /// impossible to judge without looking at the card that asks.
  ///
  /// 29 days since the last start is due *today*: the engine's length for this
  /// history is 29, and a 28-day offset rendered "Next period in 1 day" - the
  /// card correctly stayed away, which is worth knowing but is not the state
  /// being photographed.
  for (final dark in [false, true]) {
    testWidgets('screenshots the confirm card, dark=$dark', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(tester, _logicalSize);

      await tester.runAsync(() => seed(daysSinceLastStart: 29));
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph, dark: dark);

      // The card sits directly under the hero, so the page has to come down a
      // little to show it whole with the hero's bottom edge still in frame.
      await tester.dragFrom(
        Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
        Offset(0, -_logicalSize.height * 0.30),
      );
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);

      await capture(tester, dark ? 'today-confirm-dark' : 'today-confirm');
    });
  }

  /// Twelve days late - the state the confirm card was wrongly appearing in.
  ///
  /// "in luteral asking for period?" The card had no lower bound, so it was on
  /// screen every day from the due date onward. It should be absent here, the
  /// hero should say how late it is, and the colour should be legible.
  testWidgets('screenshots twelve days late, dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    // 41 days since the last start on a 29-day cycle is twelve days over.
    await tester.runAsync(() => seed(daysSinceLastStart: 41));
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);
    await capture(tester, 'today-twelve-days-late-dark');
  });

  /// The two rows at rest, dark, where the empty "Ways to avoid" row and the
  /// card clipped by the row's own padding both appeared.
  testWidgets('screenshots both rows at rest, dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);

    await tester.dragFrom(
      Offset(_logicalSize.width / 2, _logicalSize.height * 0.8),
      Offset(0, -_logicalSize.height * 0.36),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    await capture(tester, 'today-rows-at-rest-dark');
  });

  testWidgets('screenshots phone dark', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: true);
    await capture(tester, 'today-dark');

    await tester.tap(find.text('Calendar'));
    await settle(tester);
    await capture(tester, 'calendar-dark');

    // Settings in the dark palette, because the glass panels are the one
    // surface whose light and dark versions are not the same drawing: in light
    // the pane catches a highlight, in dark it is separated by its shadow. An
    // image is the only way to see whether that still reads.
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await capture(tester, 'settings-dark');
  });

  // A recorded day, opened the way a user opens it: back a month to the last
  // logged period start, then tap that date.
  testWidgets('screenshots day detail', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.text('Calendar'));
    await settle(tester);
    await tester.tap(find.byTooltip('Previous month'));
    await settle(tester);
    // The month slide keeps both the outgoing and incoming grids in the tree
    // during the transition, so a day number that exists in both months is
    // found twice. The incoming grid is the on-top Stack child, so its day is
    // the last match and the one actually on screen.
    await tester.tap(find.text('30').last);
    await settle(tester);
    // The sheet is capped at 85% of the screen and scrolls, so it is dragged up
    // once to bring the action guidance into the same frame as the date.
    await tester.dragFrom(const Offset(195, 760), const Offset(0, -190));
    await settle(tester);
    await capture(tester, 'calendar-detail');
  });

  /// The previous month, with real history in it.
  ///
  /// "I selected previous month, and it shows this." The month before was a
  /// grid of "Not classified" cells - including days belonging to periods the
  /// app had recorded - because the timeline was anchored to the newest start
  /// and everything earlier fell out of its range. This steps back one month,
  /// then two, and photographs the grid and the day panel.
  for (final monthsBack in [1, 2]) {
    testWidgets('screenshots $monthsBack month(s) back', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(tester, _logicalSize);

      await tester.runAsync(seed);
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);

      await tester.tap(find.text('Calendar'));
      await settle(tester);

      for (var i = 0; i < monthsBack; i++) {
        await tester.tap(find.byTooltip('Previous month'));
        await settle(tester);
      }

      // A day in the middle of the month, so the panel is showing a day that
      // belongs to a cycle nobody is currently in.
      await tester.tap(find.text('14').last);
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);

      // The panel sits below the grid and is the thing the report was about -
      // "Not classified" over a recorded day. Bring it into frame, or the
      // screenshot proves the grid and nothing about the complaint.
      await tester.dragFrom(
        Offset(_logicalSize.width / 2, _logicalSize.height * 0.75),
        Offset(0, -_logicalSize.height * 0.30),
      );
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);

      await capture(tester, 'calendar-$monthsBack-back');
    });
  }

  testWidgets('screenshots settings privacy', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.text('Settings'));
    await settle(tester);
    // Privacy is its own page now, so the capture is of the subject rather than
    // of wherever a long scroll happened to stop.
    // `scrollable:` is required now that the tab surface is a PageView: with
    // more than one Scrollable in the tree the finder is ambiguous and threw
    // "Bad state: Too many elements". The vertical list is what we mean.
    await tester.scrollUntilVisible(
      find.text('Privacy and data'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await settle(tester);
    await tester.tap(find.text('Privacy and data'));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await capture(tester, 'settings-privacy');
  });

  // The About block lives at the foot of Settings: name, description, version
  // and build, and the medical-limitation line.
  testWidgets('screenshots about', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text('About'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await settle(tester);
    await tester.tap(find.text('About'));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    // Captured at the top of the page. It used to be dragged down 180px
    // first, which caught the page mid-scroll: section labels slid under the
    // cards above them and every card was cut off part-way through a row.
    // The top of About is also the part worth reviewing — the app mark, the
    // name, the version line and the tagline.
    await capture(tester, 'about');
  });

  testWidgets('screenshots preferences', (tester) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.tap(find.text('Preferences'));
    // A pushed route animates for 300 ms; without advancing past that the
    // capture catches the two screens cross-faded on top of each other.
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    await capture(tester, 'preferences');
  });

  // `screenshots tablet` is deliberately not ported here: a tablet render at
  // 1080x2400 is not a tablet, and the size check below would rightly reject
  // it. That capture still runs in the main harness.

  // The font comparison.
  //
  // The same screen, the same seeded data, rendered in each candidate
  // family. A specimen sheet of the letters is not evidence; the real screen,
  // with the real text at the real sizes, is.
  //
  //   flutter test tool/screenshots/screenshots_test.dart \
  //     --plain-name 'font comparison'
  //
  // The images land in tool/fonts/comparison/.
  // One test per candidate, so that the app is built fresh for each and
  // the navigation state cannot leak from one family into the next. A shared
  // test would have the second candidate start on whichever tab the first
  // one finished on.
  for (final candidate in _comparisonCandidates) {
    testWidgets('font comparison: ${candidate.id}', (tester) async {
      addTearDown(tester.view.reset);
      setViewport(tester, _logicalSize);

      ElaraTypography.overrideFamily(
        candidate.family,
        fallbacks: candidate.fallbacks,
      );
      addTearDown(ElaraTypography.resetFamily);

      await tester.runAsync(seed);
      final graph = await buildGraph(tester);
      await pumpApp(tester, graph);
      await captureTo(
        tester,
        'tool/fonts/comparison/${candidate.id}-today.png',
      );

      // The Bengali line on Today is the one place the two families differ
      // most: under DM Sans it is set in a different typeface, and the seam
      // is visible. The lunar strip is below the fold, so the screen is
      // scrolled to it first.
      // The lunar strip is the last item in a lazy list, so it is not in the
      // tree until the list is scrolled near it. A plain drag is enough; the
      // finder is checked afterwards.
      for (var i = 0; i < 8; i++) {
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -260),
        );
        await tester.pump(const Duration(milliseconds: 60));
        if (find
            .textContaining('\u0986', findRichText: true)
            .evaluate()
            .isNotEmpty) {
          break;
        }
      }
      await settle(tester);
      await captureTo(
        tester,
        'tool/fonts/comparison/${candidate.id}-bengali.png',
      );

      // The nav label, not the heading the Settings screen itself shows. The
      // label now lives in the app's own floating bar rather than a Material
      // NavigationDestination: the bar carries a raised centre action, which
      // NavigationBar has no way to express, so this taps the label inside it.
      await tester.tap(
        find.descendant(
          of: find.byType(ElaraNavBar),
          matching: find.text('Settings'),
        ),
      );
      await settle(tester);
      await captureTo(
        tester,
        'tool/fonts/comparison/${candidate.id}-settings.png',
      );
    });
  }

  // ---------------------------------------------------------------------
  // Measurements, not photographs.
  //
  // Two faults have been reported twice each and neither was settled by an
  // image: a band of empty page between the last card and the floating bar,
  // and the "Ways to avoid" row drawing nothing at all. A screenshot of a page
  // can be read two ways; a rect cannot. These live in this file because the
  // seeding and pumping above are closures over the database, and they need the
  // same 1080x2400 window as the captures.
  // ---------------------------------------------------------------------
  testWidgets('GEOMETRY: the avoid row draws its first card, on screen', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    final todayScrollable = find
        .descendant(
          of: find.byType(CustomScrollView).first,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Ways to avoid'),
      220,
      scrollable: todayScrollable,
    );
    await settle(tester);

    // Assert the content the app actually selected. Hard-coding the old
    // generic "explain her body" card hid the ovulatory/ovulation key bug.
    final phaseKey = phaseKeyOfResult(graph.prediction.result) ?? 'unsure';
    final firstCard = find.text(waysAvoidItems(phaseKey).first.title);
    expect(
      firstCard,
      findsOneWidget,
      reason: 'the avoid row drew no cards at all',
    );
    final rect = tester.getRect(firstCard);
    final screen = _logicalSize;
    // ignore: avoid_print
    print('GEOMETRY avoid card=$rect screen=$screen');

    expect(rect.width, greaterThan(80), reason: 'the card is a sliver: $rect');
    expect(
      rect.left,
      greaterThanOrEqualTo(-1),
      reason: 'the card starts off the left edge: $rect',
    );
    expect(
      rect.right,
      lessThanOrEqualTo(screen.width + 1),
      reason: 'the card runs off the right edge: $rect',
    );
  });

  testWidgets('GEOMETRY: the page ends just above the nav bar, no gap', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -4000),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);

    final bar = tester.getRect(find.byType(ElaraNavBar));
    final last = find.textContaining('estimates from recorded history').first;
    expect(last, findsOneWidget, reason: 'the closing line is not on the page');
    final lastRect = tester.getRect(last);
    final gap = bar.top - lastRect.bottom;

    // ignore: avoid_print
    print(
      'GEOMETRY bottom lastLine=$lastRect barTop=${bar.top} '
      'gap=${gap.toStringAsFixed(1)}',
    );

    expect(
      gap,
      inInclusiveRange(-1, 56),
      reason: gap < 0
          ? 'the closing line sits ${(-gap).toStringAsFixed(0)}dp *under* the '
                'nav bar - hidden behind the capsule: $lastRect $bar'
          : 'the page stops ${gap.toStringAsFixed(0)}dp above the nav bar - a '
                'band of empty page the height of a button: $lastRect $bar',
    );
  });

  /// The log button was asked to be bigger. Bigger is the easy part; the
  /// things that can go wrong are that it outgrows the capsule it sits in,
  /// crowds a label into ellipsis, or pokes off the top of the screen.
  testWidgets('GEOMETRY: the add button fills the bar without crowding it', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    final nav = find.byType(ElaraNavBar);
    final button = tester.getRect(
      find.descendant(of: nav, matching: find.byTooltip('Log')),
    );
    final bar = tester.getRect(nav);
    final calendar = tester.getRect(
      find.descendant(of: nav, matching: find.text('Calendar')),
    );
    final insights = tester.getRect(
      find.descendant(of: nav, matching: find.text('Insights')),
    );
    final screen = _logicalSize;

    // ignore: avoid_print
    print(
      'GEOMETRY add=$button bar=$bar calendar=$calendar '
      'insights=$insights screen=$screen',
    );

    expect(
      button.height,
      closeTo(ElaraNavBar.addButtonSize, 1.0),
      reason: 'the log button is not the size it was asked to be: $button',
    );
    // The button's centre sits `addButtonRise` above the bar's centre, so a
    // button smaller than the bar pokes out by less than the full rise - 8dp
    // at 56 in a 76 bar. What has to hold is the bound, not the equality:
    // above the fade's opaque stretch the page shows through behind the top
    // edge, and flush with the capsule it stops reading as a button at all.
    final clear = bar.top - button.top;
    expect(
      clear,
      greaterThan(0),
      reason: 'the log button no longer rises out of the capsule: $button $bar',
    );
    expect(
      clear,
      lessThanOrEqualTo(ElaraNavBar.addButtonRise + 0.5),
      reason:
          'the log button is above the fade\'s opaque stretch, so page '
          'colour shows through behind its top edge: $button $bar',
    );
    expect(
      calendar.right,
      lessThanOrEqualTo(button.left + 0.5),
      reason: 'the log button runs into the Calendar label: $button $calendar',
    );
    expect(
      insights.left,
      greaterThanOrEqualTo(button.right - 0.5),
      reason: 'the log button runs into the Insights label: $button $insights',
    );
    expect(
      button.top,
      greaterThanOrEqualTo(0),
      reason: 'the log button is cut off by the top of the screen: $button',
    );
    expect(
      button.bottom,
      lessThanOrEqualTo(bar.bottom + 1),
      reason:
          'the log button falls out of the bottom of the bar: '
          '$button $bar',
    );
    expect(
      button.center.dx,
      closeTo(screen.width / 2, 1.0),
      reason: 'the log button is off-centre: $button screen=$screen',
    );
  });

  /// Settings, at rest, with no scrolling: the reported band above the bar.
  ///
  /// Pixels alone cannot say whether the space is padding or content that was
  /// laid out and never drawn, so this reads the tree instead - where the rows
  /// that belong under "THE APP" actually are, and where the fold is.
  testWidgets('GEOMETRY: settings at rest, where the tail of the page is', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    setViewport(tester, _logicalSize);

    await tester.runAsync(seed);
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph);

    await tester.tap(
      find.descendant(
        of: find.byType(ElaraNavBar),
        matching: find.text('Settings'),
      ),
    );
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await settle(tester);

    final screen = find.byType(SettingsScreen);
    expect(screen, findsOneWidget, reason: 'the Settings page did not open');

    final scrollable = find
        .descendant(of: screen, matching: find.byType(Scrollable))
        .first;
    final pos = tester.state<ScrollableState>(scrollable).position;
    final viewport = tester.getRect(scrollable);
    final bar = tester.getRect(find.byType(ElaraNavBar));

    // ignore: avoid_print
    print(
      'GEOMETRY settings offset=${pos.pixels.toStringAsFixed(1)} '
      'max=${pos.maxScrollExtent.toStringAsFixed(1)} '
      'viewport=$viewport bar=$bar',
    );

    // The scrim is what was covering the bottom of the page. Its opaque end
    // has to land on the capsule's top edge: any higher and it paints a sheet
    // of page colour over rows that are laid out underneath it, which is the
    // reported band. It reads the system inset from `viewPadding` for exactly
    // this reason - inside `extendBody` the body's `padding.bottom` is the
    // bar's whole reserve, not the inset.
    final scrims = find.byType(ElaraNavBarScrim);
    expect(
      scrims,
      findsOneWidget,
      reason: 'the nav scrim is missing/duplicated',
    );
    final scrim = tester.getRect(scrims);
    // ignore: avoid_print
    print('GEOMETRY settings scrim=$scrim ramp=${ElaraLayout.navFadeRamp}');

    expect(
      scrim.top,
      closeTo(bar.top - ElaraLayout.navFadeRamp, 1.5),
      reason:
          'the scrim goes opaque ${scrim.top < bar.top - ElaraLayout.navFadeRamp ? "above" : "below"} '
          'the capsule\'s top edge, so it is either hiding rows or leaving the '
          'fade unfinished: scrim=$scrim bar=$bar',
    );

    for (final label in const [
      'Care reminders',
      'THE APP',
      'Notifications',
      'Appearance',
      'Privacy and data',
      'About',
    ]) {
      final f = find.descendant(of: screen, matching: find.text(label));
      if (f.evaluate().isEmpty) {
        // ignore: avoid_print
        print('GEOMETRY settings "$label": not in the tree');
        continue;
      }
      final r = tester.getRect(f.first);
      // ignore: avoid_print
      print(
        'GEOMETRY settings "$label": $r '
        'shown=${r.bottom <= viewport.bottom + 0.5 && r.top >= viewport.top - 0.5}',
      );
    }
  });

  // ---------------------------------------------------------------------
  // Debug entry points for the geometry harness (today_geometry_test.dart).
  //
  // The seeding and pumping helpers are closures over the database and the
  // provider graph built in here, so they cannot be called from another file
  // as they are. These wrap the same code for exactly one caller: a test that
  // measures the laid-out tree instead of photographing it.
  // ---------------------------------------------------------------------
  debugSeed = (tester) async {
    await tester.runAsync(seed);
  };
  debugPump = (tester, {bool dark = false}) async {
    final graph = await buildGraph(tester);
    await pumpApp(tester, graph, dark: dark);
  };
}

/// Set by [main]; lets another file seed and pump the real app.
Future<void> Function(WidgetTester tester)? debugSeed;
Future<void> Function(WidgetTester tester, {bool dark})? debugPump;

/// The families the font comparison renders the real screens in.
const List<({String id, String family, List<String> fallbacks})>
_comparisonCandidates = [
  (id: 'dmsans', family: 'DM Sans', fallbacks: ['Noto Sans Bengali']),
  (id: 'hind-siliguri', family: 'Hind Siliguri', fallbacks: <String>[]),
];

/// The provider graph the frame reads from.
class _Graph {
  _Graph({
    required this.consent,
    required this.settings,
    required this.cycles,
    required this.climate,
    required this.prediction,
    required this.preferences,
    required this.symptoms,
  });

  final ConsentProvider consent;
  final SettingsProvider settings;
  final CycleProvider cycles;
  final ClimateProvider climate;
  final PredictionProvider prediction;
  final PreferencesProvider preferences;
  final SymptomsProvider symptoms;
}

/// Stands in for the reminder layer so the screenshot run never touches a
/// platform channel.
class _NoopRescheduler implements NotificationRescheduler {
  @override
  Future<void> reschedule() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> cancelEverything() async {}
}
