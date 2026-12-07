import 'package:elara_app/app_info.dart';
import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/providers/update_provider.dart';
import 'package:elara_app/screens/settings/about_section.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the §12 redesigned About section.
///
/// Exercises the prototype-language rendering: the ProtoSectionHeader
/// header, the detail/link ProtoGroups, the limitations card, and the
/// updates group with its toggle.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late SettingsProvider settings;
  late UpdateProvider updates;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
    settings = SettingsProvider(database: db)..load();
    updates = UpdateProvider();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider<UpdateProvider>.value(value: updates),
        ],
        child: MaterialApp(
          theme: ElaraTheme.light(),
          scrollBehavior: const NoOverscrollScrollBehavior(),
          home: Scaffold(
            body: SafeArea(
              child: SizedBox(
                height: 800,
                width: double.infinity,
                child: SingleChildScrollView(
                  child: AboutSection(),
                ),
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

  testWidgets('renders the header, detail, link and updates groups', (
    tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    // ProtoSectionHeader title.
    expect(find.text(AppInfo.name), findsOneWidget);
    expect(find.text(AppInfo.tagline), findsOneWidget);
    // The ProtoGroup labels (ElaraOverline uppercases them).
    expect(find.text('ABOUT'), findsOneWidget);
    expect(find.text('FIND IT'), findsOneWidget);
    expect(find.text('UPDATES'), findsOneWidget);
    // Detail rows.
    expect(find.text('Licence'), findsOneWidget);
    expect(find.text(AppInfo.license), findsOneWidget);
    expect(find.text('Developer'), findsOneWidget);
    // Link rows.
    expect(find.text('Source code'), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
    // Limitations card heading.
    expect(
      find.text('An estimate, and how far to trust it'),
      findsOneWidget,
    );
    // Update check row.
    expect(find.text('Check for updates'), findsOneWidget);
    expect(find.text('Check on start-up'), findsOneWidget);
  });
}
