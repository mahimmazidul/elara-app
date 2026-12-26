import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app_info.dart';
import 'data/database_helper.dart';
import 'providers/climate_provider.dart';
import 'providers/consent_provider.dart';
import 'providers/cycle_provider.dart';
import 'providers/prediction_provider.dart';
import 'providers/preferences_provider.dart';
import 'providers/reminders_provider.dart';
import 'providers/symptoms_provider.dart';
import 'providers/update_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/consent/consent_gate.dart';
import 'services/backup_service.dart';
import 'services/care_recommender.dart';
import 'services/notification_service.dart';
import 'utils/phase_timeline.dart';
import 'theme/elara_theme.dart';
import 'theme/system_overlay_style.dart';
import 'widgets/calendar_day_ticker.dart';
import 'widgets/shell_observer.dart';

void main() {
  // A release assembled with a misspelled ELARA_AUDIENCE is a third application
  // that no release feed has artifacts for, so it could never update itself.
  // Saying so at startup beats discovering it in the field; the updater already
  // fails closed by offering nothing.
  assert(
    AppInfo.audiences.contains(AppInfo.audience),
    'ELARA_AUDIENCE must be one of ${AppInfo.audiences}, got '
    '"${AppInfo.audience}".',
  );
  WidgetsFlutterBinding.ensureInitialized();
  _registerVerificationChannel();
  runApp(const ElaraApp());
}

void _registerVerificationChannel() {
  if (!kDebugMode) return;
  const channel = MethodChannel('elara/verification');
  channel.setMethodCallHandler((call) async {
    if (call.method != verificationMethod) {
      throw MissingPluginException('Unknown method ${call.method}');
    }
    final action = call.arguments as String? ?? '';
    debugPrint('Elara: the verification action "$action" was asked for');
    try {
      await handleVerificationCall(action);
      debugPrint('Elara: the verification action "$action" was carried out');
    } catch (error, stack) {
      debugPrint('Elara: the verification action "$action" failed: $error');
      debugPrintStack(stackTrace: stack);
      rethrow;
    }
    return true;
  });
}

const String verificationMethod = 'handleVerification';
Future<void> handleVerificationCall(String action) async {
  if (action == 'showTestNotification') {
    await NotificationService().showNow();
  }
}

class ElaraApp extends StatelessWidget {
  const ElaraApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DatabaseHelper>.value(value: DatabaseHelper.instance),

        Provider<NotificationService>(create: (_) => NotificationService()),

        Provider<NotificationRescheduler>(
          create: (context) => context.read<NotificationService>(),
        ),
        Provider<BackupService>(create: (_) => BackupService()),
        Provider<CareRecommender>(create: (_) => const CareRecommender()),

        ChangeNotifierProvider<ConsentProvider>(
          create: (_) => ConsentProvider()..load(),
        ),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider()..load(),
        ),
        ChangeNotifierProvider<CycleProvider>(
          create: (_) => CycleProvider()..load(),
        ),
        ChangeNotifierProvider<PreferencesProvider>(
          create: (_) => PreferencesProvider()..load(),
        ),
        ChangeNotifierProvider<SymptomsProvider>(
          create: (_) => SymptomsProvider()..load(),
        ),
        ChangeNotifierProvider<RemindersProvider>(
          create: (_) => RemindersProvider()..load(),
        ),
        ChangeNotifierProvider<UpdateProvider>(
          create: (context) => UpdateProvider(
            onChecked: (checkedAt) =>
                context.read<SettingsProvider>().setLastUpdateCheck(checkedAt),
          ),
        ),
        ChangeNotifierProvider<ClimateProvider>(
          create: (_) => ClimateProvider()..load(),
        ),

        ChangeNotifierProxyProvider2<
          CycleProvider,
          SettingsProvider,
          PredictionProvider
        >(
          create: (_) => PredictionProvider(),
          update: (_, cycles, settings, prediction) {
            prediction!.syncDependencies(
              cycleRevision: cycles.revision,
              settingsRevision: settings.revision,
            );
            return prediction;
          },
        ),
      ],
      child: const _ElaraRoot(),
    );
  }
}

class _ElaraRoot extends StatefulWidget {
  const _ElaraRoot();
  @override
  State<_ElaraRoot> createState() => _ElaraRootState();
}

class _ElaraRootState extends State<_ElaraRoot> with WidgetsBindingObserver {
  (ThemeMode, String?)? _themeCacheKey;
  ThemeData? _lightTheme;
  ThemeData? _darkTheme;

  late final NotificationService _notifications;
  late final ValueNotifier<double> _shellProgress;
  late final ShellNavigatorObserver _shellObserver;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notifications = context.read<NotificationService>();
    _shellProgress = ValueNotifier<double>(0);
    _shellObserver = ShellNavigatorObserver(progress: _shellProgress);

    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshSchedule());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshSchedule();
    }
  }

  Future<void> _refreshSchedule() async {
    try {
      // No permission prompt here. This runs on first frame and on every
      // resume, which used to ask Android for notification permission before
      // the user had asked for a single reminder — while the consent gate was
      // on screen, of all places. Permission is requested only from the
      // notifications page, when the user turns reminders on: the one moment
      // the ask is theirs to answer. `rescheduleAll` already checks both the
      // in-app master switch and the OS state and tears everything down when
      // either says no.
      await _notifications.rescheduleAll();
    } catch (error) {
      debugPrint('Elara: reminder refresh failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.select<SettingsProvider, ThemeMode>(
      (settings) => settings.themeMode,
    );

    final phaseKey = context.select<PredictionProvider, String?>(
      (prediction) => phaseKeyOfResult(prediction.result),
    );
    // Building both themes is not cheap: each assembles a full ThemeData with
    // a custom text theme and colour extensions. Doing it unconditionally in
    // `build` meant every notification from `SettingsProvider` or
    // `PredictionProvider` — including every tab change that touches either —
    // paid for two whole ThemeData constructions. Cache on the inputs that
    // actually change the output.
    if (_themeCacheKey != (themeMode, phaseKey)) {
      _themeCacheKey = (themeMode, phaseKey);
      _lightTheme = ElaraTheme.light(phaseKey: phaseKey);
      _darkTheme = ElaraTheme.dark(phaseKey: phaseKey);
    }
    final lightTheme = _lightTheme;
    final darkTheme = _darkTheme;
    return ListenableProvider<ValueNotifier<double>>.value(
      value: _shellProgress,
      child: MaterialApp(
        title: AppInfo.name,
        debugShowCheckedModeBanner: false,
        themeMode: themeMode,
        theme: lightTheme,
        darkTheme: darkTheme,

        // Resolve the system-bar brightness from the same inputs `MaterialApp`
        // itself resolves its theme with — `themeMode` plus the platform
        // brightness — and NOT from `Theme.of(context)`. This builder's context
        // sits inside `AnimatedTheme`, so `Theme.of` reads the *interpolating*
        // theme: during any theme rebuild it can report the outgoing brightness
        // while `MaterialApp._themeBuilder` already reports the incoming one.
        // The two then hand `SystemChrome.setSystemUIOverlayStyle` disagreeing
        // values, the style is re-sent alternately, and the status-bar and
        // navigation-bar icons strobe — light icons over a page that never
        // changed colour.
        builder: (_, child) => CalendarDayTicker(
          // A phone left open does not necessarily receive a lifecycle event
          // at midnight. The shell owns this minute timer, not the provider.
          onCalendarDayChanged: () =>
              context.read<PredictionProvider>().checkCalendarDay(),
          child: ElaraSystemUiRegion(
            brightness: switch (themeMode) {
              ThemeMode.dark => Brightness.dark,
              ThemeMode.light => Brightness.light,
              ThemeMode.system => MediaQuery.platformBrightnessOf(context),
            },
            child: child ?? const SizedBox.shrink(),
          ),
        ),
        navigatorObservers: [_shellObserver],
        home: const ConsentGate(),
      ),
    );
  }

  @override
  void dispose() {
    _shellProgress.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
