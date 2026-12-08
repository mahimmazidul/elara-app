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
}
