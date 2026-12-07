import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/providers/consent_provider.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/screens/settings/privacy_data_section.dart';
import 'package:elara_app/services/backup_service.dart';
import 'package:elara_app/services/notification_service.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the §10 redesigned Privacy and data section.
///
/// Exercises the prototype-language rendering over the real providers and
/// schema: the consent group, the notification-privacy toggle, the backup
/// actions, and the on-this-phone note.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late ConsentProvider consent;
  late SettingsProvider settings;
  late CycleProvider cycles;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
    consent = ConsentProvider(database: db)..load();
    settings = SettingsProvider(database: db)..load();
    cycles = CycleProvider(database: db)..load();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ConsentProvider>.value(value: consent),
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          ChangeNotifierProvider<CycleProvider>.value(value: cycles),
          Provider<BackupService>.value(value: BackupService(database: db)),
          Provider<NotificationService>(create: (_) => NotificationService()),
          Provider<NotificationRescheduler>(
            create: (context) => context.read<NotificationService>(),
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
                child: SingleChildScrollView(
                  child: PrivacyDataSection(),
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

  testWidgets('renders the consent, privacy, backup and storage groups', (
    tester,
  ) async {
    await pump(tester);

    expect(tester.takeException(), isNull);
    // The four ProtoGroup labels render (ElaraOverline uppercases them).
    expect(find.text('CONSENT'), findsOneWidget);
    expect(find.text('NOTIFICATION PRIVACY'), findsOneWidget);
    expect(find.text('BACKUP'), findsOneWidget);
    // The consent status badge.
    expect(find.text('Not recorded'), findsOneWidget);
    // The notification-privacy row title.
    expect(find.text('Show cycle details in reminders'), findsOneWidget);
    // The backup action buttons.
    expect(find.text('Export'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    // The delete-everything action.
    expect(find.text('Delete everything'), findsOneWidget);
    // The on-this-phone heading.
    expect(find.text('On this phone'), findsOneWidget);
  });

  testWidgets('the notification-privacy toggle reflects the setting', (
    tester,
  ) async {
    await tester.runAsync(
      () => settings.setNotifyPreviewDetails(true),
    );
    await pump(tester);

    expect(tester.takeException(), isNull);
    // The description now reflects the enabled state.
    expect(
      find.textContaining('Reminders can say the phase'),
      findsOneWidget,
    );
  });
}
