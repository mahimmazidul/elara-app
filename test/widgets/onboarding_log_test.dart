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
    // The typed-date field and the inline calendar: no quick chips, no
    // "Pick a date" chip. The card opens on today, so the primary action is
    // live straight away.
    expect(find.text('Type a date'), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
    // The live readout of the selected date.
    expect(find.textContaining('Selected:'), findsOneWidget);
    // The phase-guide action.
    expect(find.text('Read the phase guide'), findsOneWidget);
  });

  // The reported bug: "today is 8 December, you touch 2 December and it does
  // not select". This drives exactly that, and then books the date, so a
  // calendar that ignores its own taps fails here instead of on her phone.
  testWidgets('the inline calendar takes a tap and the card uses it', (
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

    // The calendar is inline on the card and shows the current month.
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

    // The card's readout now carries the chosen date.
    expect(
      find.text('Selected: $day ${months[now.month - 1].substring(0, 3)} ${now.year}'),
      findsOneWidget,
    );

    // And it is the date that gets saved. Confirm awaits an async DB write;
    // addCycle updates the in-memory list directly on success, so read
    // cycles.cycles rather than calling load(), which would re-fetch from
    // the DB and race the write (clearing the list back to empty if the
    // write has not committed yet).
    // The inline calendar makes the card taller, so Confirm sits below the
    // fold in the 800px test surface: scroll it into view before tapping,
    // or the tap misses and nothing is saved.
    await tester.ensureVisible(find.text('Confirm'));
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    // Let the async write land: alternate pumps with real-time waits so the
    // sqflite ffi write (which runs off the widget thread) can complete.
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pump();
    }
    expect(cycles.cycles, isNotEmpty);
    final saved = cycles.cycles.last.startDate;
    expect(saved.day, day);
    expect(saved.month, now.month);
  });
}
