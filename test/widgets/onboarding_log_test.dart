import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/screens/today/onboarding_card.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the §14 redesigned Onboarding card.
///
/// The card is the first-run experience shown when no cycle has been
/// recorded. It renders over the real CycleProvider and schema.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late CycleProvider cycles;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
    cycles = CycleProvider(database: db)..load();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<CycleProvider>.value(
        value: cycles,
        child: MaterialApp(
          theme: ElaraTheme.light(),
          scrollBehavior: const NoOverscrollScrollBehavior(),
          home: Scaffold(
            body: SafeArea(
              child: SizedBox(
                height: 800,
                width: double.infinity,
                child: OnboardingCard(),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump();
  }

  testWidgets('renders the welcome prompt and confirm button', (
    tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    // The overline and headline.
    expect(find.text('WELCOME'), findsOneWidget);
    expect(find.text('Welcome to Elara'), findsOneWidget);
    // The privacy statement.
    expect(
      find.text('Everything you record stays on this phone.'),
      findsOneWidget,
    );
    // The date-picker prompt and the confirm button.
    expect(find.text("When did your wife's last period start?"), findsOneWidget);
    // The card opens on today, as the prototype does, so the primary action
    // is live straight away; the picker is the third chip rather than the
    // only way in.
    expect(find.text('Pick a date'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
    // The phase-guide action.
    expect(find.text('Read the phase guide'), findsOneWidget);
  });

  // The reported bug: "today is 8 December, you touch 2 December and it does
  // not select". This drives exactly that, and then books the date, so a
  // picker that ignores its own taps fails here instead of on her phone.
  testWidgets('the date sheet takes a tap and the card uses it', (
    tester,
  ) async {
    await pump(tester);

    // Plain pumps, not pumpAndSettle: this tree contains the ambient
    // decorations the rest of the suite also avoids settling on (the existing
    // test above pumps one frame for the same reason), and pumpAndSettle
    // times out here.
    Future<void> frames([int n = 8]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 60));
      }
    }

    // Open the sheet from the "Pick a date" chip.
    await tester.tap(find.text('Pick a date'));
    await frames();

    // The sheet is open and shows the month we opened on.
    final now = DateTime.now();
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    expect(
      find.text('${months[now.month - 1]} ${now.year}'),
      findsOneWidget,
    );
    // Nothing here should have overflowed or thrown.
    expect(tester.takeException(), isNull);

    // Tap an earlier day of this month. Day 2 is safe in every month, and it
    // is the day from the bug report. Skip it if today is the 1st or 2nd,
    // where "2 December" would not be in the past.
    final day = now.day > 5 ? 2 : 1;
    if (day != now.day) {
      await tester.tap(find.text('$day').first);
      await frames();
    }

    // The sheet closed, and the card's chip now carries the chosen date
    // instead of saying "Pick a date".
    expect(find.text('Pick a date'), findsNothing);
    expect(
      find.text('$day ${months[now.month - 1]} ${now.year}'),
      findsOneWidget,
    );

    // And it is the date that gets saved.
    await tester.tap(find.text('Confirm'));
    await frames();
    await tester.runAsync(() => cycles.load());
    expect(cycles.cycles, isNotEmpty);
    final saved = cycles.cycles.last.startDate;
    expect(saved.day, day);
    expect(saved.month, now.month);
  });
}
