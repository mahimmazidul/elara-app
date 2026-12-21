import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/screens/settings/notifications_page.dart';
import 'package:elara_app/services/notification_service.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'test_scroll_behavior.dart';

/// Permission is the user's to give, at the moment they ask for reminders —
/// not the app's to take on a frame callback.
///
/// The prompt used to fire from `main.dart` on first frame and on every
/// resume, so Android could ask for notification permission while the consent
/// gate was still on screen, before the user had asked for a single
/// reminder. These tests hold the replacement contract: the OS is asked only
/// after an explicit "Enable notifications", only after the app's own
/// explanation, and a refusal keeps the user's intent while saying where the
/// way back is.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
  late SettingsProvider settings;
  late _RecordingRescheduler rescheduler;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = DatabaseHelper.instance;
    db.overridePath = inMemoryDatabasePath;
    await db.close();
    settings = SettingsProvider(database: db)..load();
    rescheduler = _RecordingRescheduler();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  Switch masterSwitch(WidgetTester tester) =>
      tester.widget<Switch>(find.byType(Switch).first);

  /// The settings write is real sqflite work, which the fake test clock does
  /// not advance; let it finish before asserting on what came after it.
  Future<void> settleDb(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 150)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpPage(WidgetTester tester) async {
    // The switch defaults to on; these tests are about the moment it is
    // turned on deliberately, so start from the off state — the one where
    // the OS ask is owed.
    await tester.runAsync(() => settings.setNotificationsEnabled(false));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsProvider>.value(value: settings),
          Provider<NotificationRescheduler>.value(value: rescheduler),
        ],
        child: MaterialApp(
          theme: ElaraTheme.light(),
          scrollBehavior: const NoOverscrollScrollBehavior(),
          home: const NotificationsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(masterSwitch(tester).value, isFalse);
  }

  testWidgets('the OS is asked only after the user says continue', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    // The app explains itself first...
    expect(find.text('Let Elara send reminders?'), findsOneWidget);
    expect(
      find.textContaining('nothing sent anywhere'),
      findsOneWidget,
    );
    // ...and Android has not been asked anything yet.
    expect(rescheduler.calls, isEmpty);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    // "Not now" backs out cleanly: the switch never turned on, nothing was
    // requested, nothing was scheduled.
    expect(masterSwitch(tester).value, isFalse);
    expect(rescheduler.calls, isEmpty);
  });

  testWidgets('continue asks Android, and keeps the switch on when it refuses',
      (tester) async {
    rescheduler.permissionAnswer = false;
    await pumpPage(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await settleDb(tester);

    expect(rescheduler.calls, ['requestPermission', 'reschedule']);
    // The intent stands even when Android refuses...
    expect(masterSwitch(tester).value, isTrue);
    // ...and the way back is named.
    expect(
      find.textContaining('Android is still blocking'),
      findsOneWidget,
    );
  });

  testWidgets('a grant schedules reminders without a complaint', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await settleDb(tester);

    expect(rescheduler.calls, ['requestPermission', 'reschedule']);
    expect(masterSwitch(tester).value, isTrue);
    expect(find.textContaining('Android is still blocking'), findsNothing);
  });

  testWidgets('turning reminders off never asks again and tears down', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await settleDb(tester);
    rescheduler.calls.clear();

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    await settleDb(tester);

    expect(masterSwitch(tester).value, isFalse);
    expect(
      rescheduler.calls,
      ['reschedule'],
      reason: 'an off switch needs the schedule rebuilt (to nothing), never '
          'the permission asked again',
    );
    expect(find.text('Let Elara send reminders?'), findsNothing);
  });
}

/// Records the app's requests of the reminder schedule and the OS prompt.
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
