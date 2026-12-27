import 'package:elara_app/utils/voice.dart';
import 'package:elara_app/data/database_helper.dart';
import 'package:elara_app/data/models/cycle_mode.dart';
import 'package:elara_app/providers/cycle_provider.dart';
import 'package:elara_app/providers/settings_provider.dart';
import 'package:elara_app/screens/settings/appearance_page.dart';
import 'package:elara_app/screens/settings/cycle_mode_section.dart';
import 'package:elara_app/screens/settings/location_page.dart';
import 'package:elara_app/screens/settings/notifications_page.dart';
import 'package:elara_app/services/notification_service.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/prototype_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Widget tests for the §15 redesigned settings sections: cycle mode,
/// notifications, location and appearance.
///
/// Exercises the prototype-language rendering over the real settings and
/// notification providers and schema.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseHelper db;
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
    settings = SettingsProvider(database: db)..load();
    cycles = CycleProvider(database: db)..load();
  });

  tearDown(() async {
    await db.close();
    db.overridePath = null;
  });

  Future<Widget> wrap(Widget child) async {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsProvider>.value(value: settings),
        ChangeNotifierProvider<CycleProvider>.value(value: cycles),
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
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> pump(WidgetTester tester, Widget widget) async {
    await tester.pumpWidget(await wrap(widget));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 120)),
    );
    await tester.pump();
  }

  testWidgets('cycle mode renders the header, modes and pause reasons', (
    tester,
  ) async {
    await pump(tester, const CycleModeSection());

    expect(tester.takeException(), isNull);
    // The three mode choices. The wording is the prototype's: the cards carry
    // the whole explanation, so there is no separate section header or "MODE"
    // group label above them.
    expect(find.text('Estimate from recorded history'), findsOneWidget);
    expect(
      // The card names the mode as this release states it: her build is on it,
      // the partner build's partner is.
      find.text(Voice.current.contraceptionModeTitle),
      findsOneWidget,
    );
    expect(find.text('Pause the forecast'), findsOneWidget);
    // Each card explains itself rather than relying on a caption elsewhere.
    expect(
      find.textContaining('Three estimators run on the period starts'),
      findsOneWidget,
    );
    expect(
      find.textContaining('bleeding you log is kept'),
      findsOneWidget,
    );
  });

  testWidgets('cycle mode shows pause reasons when prediction is paused', (
    tester,
  ) async {
    await tester.runAsync(() => settings.setCycleMode(CycleMode.paused));
    await pump(tester, const CycleModeSection());

    expect(tester.takeException(), isNull);
    // The reasons are chips under the paused card, shown only while paused.
    expect(find.text('Pregnancy'), findsOneWidget);
    expect(find.text('After a loss'), findsOneWidget);
    expect(find.text('After a birth'), findsOneWidget);
    expect(find.text('Rather not say'), findsOneWidget);
  });

  testWidgets('notifications renders the reminders group and toggles', (
    tester,
  ) async {
    await pump(tester, const NotificationsPage());

    expect(tester.takeException(), isNull);
    expect(find.text('REMINDERS'), findsOneWidget);
    expect(find.text('Enable notifications'), findsOneWidget);
    expect(find.text('Daily briefing'), findsOneWidget);
    expect(find.text('PMS warning'), findsOneWidget);
    expect(find.text('Ovulation window'), findsOneWidget);
    expect(find.text('Period start'), findsOneWidget);
    expect(find.text('Climate spike'), findsOneWidget);
  });

  testWidgets('location renders the district and coordinates groups', (
    tester,
  ) async {
    await pump(tester, const LocationPage());

    expect(tester.takeException(), isNull);
    expect(find.text('Bangladesh district'), findsOneWidget);
    expect(find.text('Division'), findsOneWidget);
    expect(find.text('District'), findsOneWidget);
    expect(find.text('Coordinates'), findsOneWidget);
    expect(find.text('Latitude'), findsOneWidget);
    expect(find.text('Longitude'), findsOneWidget);
    expect(find.text('Use Dhaka'), findsOneWidget);
    expect(find.text('Save location'), findsOneWidget);
  });

  testWidgets('appearance renders the theme, mode and palette groups', (
    tester,
  ) async {
    await pump(tester, const AppearancePage());

    expect(tester.takeException(), isNull);
    expect(find.text('Theme'), findsOneWidget);
    expect(find.text('MODE'), findsOneWidget);
    // The mode choices are chips; the palette preview also carries "Light"/
    // "Dark" headings, so the mode labels are scoped to the chips.
    expect(
      find.descendant(of: find.byType(ProtoChip), matching: find.text('System')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(ProtoChip), matching: find.text('Light')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(ProtoChip), matching: find.text('Dark')),
      findsOneWidget,
    );
    expect(find.text('Palette'), findsOneWidget);
  });
}
