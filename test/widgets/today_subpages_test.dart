import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/providers/reminders_provider.dart';
import 'package:elara_app/providers/symptoms_provider.dart';
import 'package:elara_app/screens/today/calendars_page.dart';
import 'package:elara_app/screens/today/day_notes.dart';
import 'package:elara_app/screens/today/notes_page.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the §13 redesigned Today sub-pages.
///
/// Covers the Notes page, the Moon and calendars page, and the DayNotes
/// component — all rendered over the real providers and schema.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late SymptomsProvider symptoms;
  late RemindersProvider reminders;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
    symptoms = SymptomsProvider(database: db)..load();
    reminders = RemindersProvider(database: db)..load();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  Future<void> pump(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SymptomsProvider>.value(value: symptoms),
          ChangeNotifierProvider<RemindersProvider>.value(value: reminders),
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
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump();
  }

  group('Notes page', () {
    testWidgets('renders the history group and empty day notes', (
      tester,
    ) async {
      await pump(tester, const NotesPage());

      expect(tester.takeException(), isNull);
      expect(find.text('Notes and plans'), findsOneWidget);
      // The history ProtoGroup label (ElaraOverline uppercases it).
      expect(find.text('HISTORY'), findsOneWidget);
      expect(find.text('Symptom history'), findsOneWidget);
      expect(find.text('Care reminders'), findsOneWidget);
    });
  });

  group('Moon and calendars page', () {
    testWidgets('renders the lunar strip and calendar entries', (
      tester,
    ) async {
      await pump(tester, const CalendarsPage());

      expect(tester.takeException(), isNull);
      expect(find.text('Moon and calendars'), findsOneWidget);
      // The "What each one is" ProtoGroup label (uppercased).
      expect(find.text('WHAT EACH ONE IS'), findsOneWidget);
      // The calendar entry labels. The lunar strip also carries a "Hijri"
      // label, so the entry label is the last matching widget.
      expect(find.text('Moon'), findsWidgets);
      expect(find.text('Hijri').last, findsOneWidget);
      expect(find.text('Nakshatra'), findsWidgets);
    });
  });

  group('DayNotes', () {
    testWidgets('renders the record buttons when there is nothing', (
      tester,
    ) async {
      await pump(tester, const DayNotes());

      expect(tester.takeException(), isNull);
      expect(find.text('Record a symptom'), findsWidgets);
      expect(find.text('Plan something'), findsOneWidget);
    });
  });
}
