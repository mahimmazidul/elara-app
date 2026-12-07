import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/date_keys.dart';
import 'package:elara_app/data/models/care_reminder.dart';
import 'package:elara_app/data/models/symptom.dart';
import 'package:elara_app/providers/reminders_provider.dart';
import 'package:elara_app/providers/symptoms_provider.dart';
import 'package:elara_app/screens/reminders/reminders_screen.dart';
import 'package:elara_app/screens/symptoms/symptoms_screen.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the §9 redesigned Symptoms and Care reminders screens.
///
/// These exercise the prototype-language rendering: the ProtoSectionHeader
/// headline, the summary card, the per-day ProtoGroup rows, and the empty
/// states — over the real providers and schema, with an in-memory database.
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

  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    SymptomsProvider? symptoms,
    RemindersProvider? reminders,
  }) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SymptomsProvider>.value(
            value: symptoms ?? SymptomsProvider(database: db)..load(),
          ),
          ChangeNotifierProvider<RemindersProvider>.value(
            value: reminders ?? RemindersProvider(database: db)..load(),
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
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump();
  }

  // ---------------------------------------------------------------- Symptoms

  group('Symptoms screen', () {
    testWidgets('renders the empty state without crashing', (tester) async {
      final symptoms = SymptomsProvider(database: db)..load();
      await pumpScreen(tester, const SymptomsScreen(), symptoms: symptoms);

      expect(tester.takeException(), isNull);
      // ProtoSectionHeader headline renders.
      expect(find.text('Symptoms'), findsOneWidget);
      // Empty state title (ElaraOverline uppercases the group label, but the
      // EmptyState title is plain Text).
      expect(find.text('Nothing recorded yet'), findsOneWidget);
    });

    testWidgets('renders recorded symptoms grouped by day', (tester) async {
      final today = dateOnly(DateTime.now());
      await tester.runAsync(() async {
        await db.upsertSymptom(
          Symptom(
            date: today,
            kind: SymptomKind.cramps,
            severity: 2,
            note: 'Worse in the evening',
            createdAt: DateTime.now(),
          ),
        );
        await db.upsertSymptom(
          Symptom(
            date: today.subtract(const Duration(days: 2)),
            kind: SymptomKind.headache,
            severity: 1,
            createdAt: DateTime.now(),
          ),
        );
      });

      final symptoms = SymptomsProvider(database: db)..load();
      await pumpScreen(tester, const SymptomsScreen(), symptoms: symptoms);

      expect(tester.takeException(), isNull);
      expect(find.text('Symptoms'), findsOneWidget);
      // The symptom kinds render as row titles.
      expect(find.text('Cramps'), findsOneWidget);
      expect(find.text('Headache'), findsOneWidget);
      // The day label for today renders (ElaraOverline uppercases it).
      expect(find.text('TODAY'), findsOneWidget);
      // The note is shown.
      expect(find.text('Worse in the evening'), findsOneWidget);
      // The empty state is gone.
      expect(find.text('Nothing recorded yet'), findsNothing);
    });
  });

  // --------------------------------------------------------------- Reminders

  group('Care reminders screen', () {
    testWidgets('renders the empty state without crashing', (tester) async {
      final reminders = RemindersProvider(database: db)..load();
      await pumpScreen(tester, const RemindersScreen(), reminders: reminders);

      expect(tester.takeException(), isNull);
      expect(find.text('Care reminders'), findsOneWidget);
      expect(find.text('Nothing planned yet'), findsOneWidget);
    });

    testWidgets('renders planned reminders by section', (tester) async {
      final today = dateOnly(DateTime.now());
      await tester.runAsync(() async {
        await db.insertReminder(
          CareReminder(
            date: today,
            title: 'Restock supplies',
            note: 'The one from the shop',
            createdAt: DateTime.now(),
          ),
        );
        await db.insertReminder(
          CareReminder(
            date: today.add(const Duration(days: 2)),
            title: 'A quiet evening',
            createdAt: DateTime.now(),
          ),
        );
      });

      final reminders = RemindersProvider(database: db)..load();
      await pumpScreen(tester, const RemindersScreen(), reminders: reminders);

      expect(tester.takeException(), isNull);
      expect(find.text('Care reminders'), findsOneWidget);
      expect(find.text('Restock supplies'), findsOneWidget);
      expect(find.text('A quiet evening'), findsOneWidget);
      // The reminder note is shown.
      expect(find.text('The one from the shop'), findsOneWidget);
      // The empty state is gone.
      expect(find.text('Nothing planned yet'), findsNothing);
    });
  });
}
