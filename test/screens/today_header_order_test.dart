import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/prediction_provider.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/screens/today/today_screen.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// "Today" is the heading and the date is what it describes, so the heading
/// goes first. The order was the other way round - date over title - and it was
/// changed on request; this pins the geometry, because the tree order alone
/// does not say what a reader sees once the block is bottom-aligned inside a
/// measured app bar.
void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('the heading sits above the date', (tester) async {
    tester.view.physicalSize = const Size(393, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final db = DatabaseHelper.instance;
    db.overridePath = ':memory:';
    await db.close();

    // Seed one period start so Today renders its header content rather than
    // the onboarding card (cycles.isEmpty -> OnboardingCard). Without this the
    // "Today" heading never appears and the geometry check has nothing to find.
    final start = DateTime.now().subtract(const Duration(days: 20));
    await db.insertCycle(CycleEntry(startDate: start, duration: 5));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CycleProvider(database: db)),
          ChangeNotifierProvider(create: (_) => PredictionProvider()),
          ChangeNotifierProvider(create: (_) => SettingsProvider(database: db)),
        ],
        child: MaterialApp(
          theme: ElaraTheme.light(),
          home: const Scaffold(body: TodayScreen()),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pump();

    // The heading, then the weekday line under it.
    final heading = tester.getRect(find.text('Today').first);
    final weekday = tester.getRect(
      find.textContaining(
        RegExp(r'\b(Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day,'),
      ),
    );
    expect(
      heading.top,
      lessThan(weekday.top),
      reason: '"Today" must be the first line',
    );
    expect(
      heading.bottom,
      lessThanOrEqualTo(weekday.top),
      reason: 'the two lines must not overlap',
    );
    // And the measured bar has to be tall enough for both, or the second line
    // is clipped by the app bar it lives in - which is what a stale measured
    // height would produce after reordering.
    expect(weekday.bottom, lessThan(900));
    expect(tester.takeException(), isNull);

    await db.close();
    db.overridePath = null;
  });
}
