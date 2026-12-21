import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_entry.dart';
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
/// actions, and the on-this-phone note — and the withdrawal contract: what
/// the confirmation text promises about the reminder schedule must be what
/// the code does, in the order it says it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late ConsentProvider consent;
  late SettingsProvider settings;
  late CycleProvider cycles;
  late _RecordingRescheduler rescheduler;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
    consent = ConsentProvider(database: db);
    settings = SettingsProvider(database: db);
    cycles = CycleProvider(database: db);
    // Awaited, not fire-and-forget: a load() racing a later insert decides
    // "legacy acknowledgement due" from a row count it was not meant to see.
    await consent.load();
    await settings.load();
    await cycles.load();
    rescheduler = _RecordingRescheduler();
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
          Provider<NotificationRescheduler>.value(value: rescheduler),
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

  testWidgets('withdrawing consent clears the reminder schedule, and only '
      'clears it — it never rebuilds it', (tester) async {
    await tester.runAsync(
      () => db.insertCycle(
        CycleEntry(startDate: DateTime(2026, 11, 2), duration: 5),
      ),
    );
    final seeded = await tester.runAsync(db.countCycles);
    expect(seeded, 1, reason: 'the seed must be in the database before the flow');
    await pump(tester);

    await tester.tap(find.text('Delete everything'));
    await tester.pumpAndSettle();
    expect(find.text('Withdraw consent?'), findsOneWidget);
    expect(
      find.textContaining('clears the reminder schedule'),
      findsOneWidget,
      reason: 'the confirmation promises the schedule is cleared',
    );

    await tester.enterText(find.byType(TextField), 'withdraw');
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Withdraw'));
    });
    // The withdrawal is real sqflite work begun inside the tap handler, so
    // its continuations live on the fake clock while the database answers on
    // the real one. Each turn below does both halves of that handshake: let
    // the real loop deliver the database's answer, then let the test clock
    // drain the continuation that awaits it — cancel first, delete second,
    // record the withdrawal third.
    for (var i = 0;
        i < 60 && consent.state != ConsentState.revoked;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(
      rescheduler.calls,
      ['cancelEverything'],
      reason: 'the schedule is torn down — and no reschedule runs from the '
          'history that was just deleted, which is what used to leave '
          'notifications and the background alarm alive after withdrawal',
    );
    final remaining = await tester.runAsync(db.countCycles);
    expect(remaining, 0, reason: 'the history the dialog promised is gone');
    expect(
      consent.state,
      ConsentState.revoked,
      reason: 'revoke() should have recorded the withdrawal; '
          'busy: ${consent.isBusy}, lastError: ${consent.lastError}',
    );
  });
}

/// Records what the app asked of the reminder schedule, and in what order.
/// The real NotificationService talks to Android; the contract under test is
/// the call sequence around consent withdrawal.
class _RecordingRescheduler implements NotificationRescheduler {
  final List<String> calls = [];
  bool permissionAnswer = true;

  @override
  Future<void> reschedule() async => calls.add('reschedule');

  @override
  Future<bool> requestPermission() async {
    calls.add('requestPermission');
    return permissionAnswer;
  }

  @override
  Future<void> cancelEverything() async => calls.add('cancelEverything');
}
