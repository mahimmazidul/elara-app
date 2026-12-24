import 'dart:async';
import 'dart:ui' show DartPluginRegistrant;
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:elara_core/elara_core.dart' as core;
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../data/database_helper.dart';
import '../data/date_keys.dart';
import '../models/elara_result.dart';
import '../providers/settings_keys.dart';
import '../utils/phase_timeline.dart';
import 'notification_privacy.dart';
import 'notification_router.dart';
import 'prediction_service.dart';

enum ElaraNotificationType {
  dailyBriefing(idBase: 1000, settingKey: SettingsKeys.notifyDailyBriefing),
  pmsWarning(idBase: 2000, settingKey: SettingsKeys.notifyPmsWarning),
  ovulationWindow(idBase: 3000, settingKey: SettingsKeys.notifyOvulationWindow),
  periodStart(idBase: 4000, settingKey: SettingsKeys.notifyPeriodStart),
  climateSpike(idBase: 5000, settingKey: SettingsKeys.notifyClimateSpike);

  const ElaraNotificationType({required this.idBase, required this.settingKey});

  final int idBase;

  final String settingKey;

  String get channelId => 'elara_$name';
  String get channelName {
    switch (this) {
      case ElaraNotificationType.dailyBriefing:
        return 'Daily briefing';
      case ElaraNotificationType.pmsWarning:
        return 'PMS warning';
      case ElaraNotificationType.ovulationWindow:
        return 'Ovulation window';
      case ElaraNotificationType.periodStart:
        return 'Period start';
      case ElaraNotificationType.climateSpike:
        return 'Climate spike';
    }
  }

  Iterable<int> get ids => Iterable<int>.generate(64, (i) => idBase + i);
}

abstract class NotificationRescheduler {
  Future<void> reschedule();

  /// The OS permission ask, which belongs to a deliberate user action —
  /// turning reminders on — and to nothing else. Never call this from a
  /// frame callback or a resume: the prompt used to appear while the consent
  /// gate was on screen, before the user had asked for a single reminder.
  Future<bool> requestPermission();

  /// Tears the schedule down: every pending notification and the background
  /// reschedule alarm. Consent withdrawal must leave nothing behind to fire.
  /// "Reschedule" is not "clear" — a reschedule run over the history that is
  /// about to be deleted only rebuilds the queue it was meant to empty.
  Future<void> cancelEverything();
}

class NotificationService implements NotificationRescheduler {
  NotificationService({
    DatabaseHelper? database,
    PredictionService? predictionService,
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function()? clock,
  }) : _database = database ?? DatabaseHelper.instance,
       _predictionService = predictionService ?? PredictionService(),
       _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _clock = clock ?? DateTime.now;
  final DatabaseHelper _database;
  final PredictionService _predictionService;
  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _clock;

  static const int horizonDays = 7;

  static const int cycleHorizonDays = 45;
  static const int briefingHour = 8;
  static const int climateHour = 14;

  static const double climateSpikeThreshold = 40;
  static const int _backgroundAlarmId = 900;

  static const String notificationIconName = 'ic_stat_elara';

  static const AndroidInitializationSettings _androidInit =
      AndroidInitializationSettings(notificationIconName);
  bool _initialised = false;

  bool _previewDetails = SettingsKeys.defaultNotifyPreviewDetails;

  Future<void> init() async {
    if (_initialised) return;
    tzdata.initializeTimeZones();
    tz.setLocalLocation(_resolveLocalLocation());
    await _plugin.initialize(
      settings: const InitializationSettings(android: _androidInit),
      onDidReceiveNotificationResponse: (response) {
        if (response.notificationResponseType ==
            NotificationResponseType.notificationDismissed) {
          return;
        }
        NotificationRouter.handlePayload(response.payload);
      },
    );
    // A notification can launch a cold app before any widget or navigator
    // exists. Preserve that request for the consent gate/root to consume.
    try {
      final launch = await _plugin.getNotificationAppLaunchDetails();
      final response = launch?.notificationResponse;
      if (launch?.didNotificationLaunchApp == true && response != null &&
          response.notificationResponseType !=
              NotificationResponseType.notificationDismissed) {
        NotificationRouter.handlePayload(response.payload);
      }
    } catch (_) {
      // Launch details are platform-specific. A missing implementation must
      // not prevent the rest of notification initialization or scheduling.
    }
    await _createChannels();
    _initialised = true;
  }

  static tz.Location _resolveLocalLocation() {
    final now = DateTime.now();
    final nowOffset = now.timeZoneOffset;
    final laterInstant = now.add(const Duration(days: 182));
    final laterOffset = laterInstant.timeZoneOffset;
    tz.Location? partialMatch;
    for (final location in tz.timeZoneDatabase.locations.values) {
      final atNow = tz.TZDateTime.from(now, location).timeZoneOffset;
      if (atNow != nowOffset) continue;
      final atLater = tz.TZDateTime.from(laterInstant, location).timeZoneOffset;
      if (atLater == laterOffset) return location;
      partialMatch ??= location;
    }
    return partialMatch ?? tz.UTC;
  }

  Future<void> _createChannels() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    for (final type in ElaraNotificationType.values) {
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          type.channelId,
          type.channelName,
          description: 'Elara reminders: ${type.channelName.toLowerCase()}',
          importance: Importance.defaultImportance,
        ),
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    try {
      return await android.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> areNotificationsEnabled() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    try {
      return await android.areNotificationsEnabled() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canScheduleExact() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return false;
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestExactAlarmPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    try {
      await android?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  @override
  Future<void> reschedule() => rescheduleAll();

  @override
  Future<void> cancelEverything() async {
    try {
      await init();
      await cancelAll();
      await cancelBackgroundReschedule();
    } catch (error, stack) {
      debugPrint('Elara: cancelEverything failed: $error\n$stack');
    }
  }

  Future<void> rescheduleAll() async {
    try {
      await init();
      await cancelAll();
      _previewDetails = await _settingBool(
        SettingsKeys.notifyPreviewDetails,
        SettingsKeys.defaultNotifyPreviewDetails,
      );
      if (!await _notificationsAllowed()) {
        await cancelBackgroundReschedule();
        return;
      }
      final result = await _currentPrediction();
      if (result == null) return;
      final latestStart = await _latestStartDate(result);
      if (latestStart == null) return;
      final timeline = PhaseTimeline(
        lastPeriodStart: latestStart,
        cycleLength: result.cycleLength,
        today: _clock(),
      );
      final mode = (await canScheduleExact())
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      final severity = result.severity;
      if (await _isTypeEnabled(ElaraNotificationType.dailyBriefing)) {
        await _scheduleDailyBriefings(result, timeline, severity, mode);
      }
      if (await _isTypeEnabled(ElaraNotificationType.pmsWarning)) {
        await _schedulePmsWarning(timeline, mode);
      }
      if (await _isTypeEnabled(ElaraNotificationType.ovulationWindow)) {
        await _scheduleOvulationWindow(timeline, mode);
      }
      if (await _isTypeEnabled(ElaraNotificationType.periodStart)) {
        await _schedulePeriodStart(result, mode);
      }
      if (await _isTypeEnabled(ElaraNotificationType.climateSpike)) {
        await _scheduleClimateSpike(result, mode);
      }
      await _ensureBackgroundReschedule(mode);
    } catch (error, stack) {
      debugPrint('Elara: rescheduleAll failed: $error\n$stack');
    }
  }

  Future<bool> _notificationsAllowed() async {
    if (!await _settingBool(SettingsKeys.notificationEnabled, true)) {
      return false;
    }
    return areNotificationsEnabled();
  }

  Future<bool> _isTypeEnabled(ElaraNotificationType type) =>
      _settingBool(type.settingKey, _defaultFor(type));
  static bool _defaultFor(ElaraNotificationType type) {
    switch (type) {
      case ElaraNotificationType.dailyBriefing:
        return SettingsKeys.defaultNotifyDailyBriefing;
      case ElaraNotificationType.pmsWarning:
        return SettingsKeys.defaultNotifyPmsWarning;
      case ElaraNotificationType.ovulationWindow:
        return SettingsKeys.defaultNotifyOvulationWindow;
      case ElaraNotificationType.periodStart:
        return SettingsKeys.defaultNotifyPeriodStart;
      case ElaraNotificationType.climateSpike:
        return SettingsKeys.defaultNotifyClimateSpike;
    }
  }

  Future<bool> _settingBool(String key, bool fallback) async {
    try {
      final raw = await _database.getSetting(key);
      if (raw == 'true') return true;
      if (raw == 'false') return false;
      return fallback;
    } catch (_) {
      return fallback;
    }
  }

  Future<ElaraResult?> _currentPrediction() async {
    try {
      return await _predictionService.predict();
    } catch (_) {
      return null;
    }
  }

  Future<DateTime?> _latestStartDate(ElaraResult result) async {
    try {
      final latest = await _database.getLatestCycle();
      if (latest != null) return latest.startDate;
    } catch (_) {}
    return result.nextPeriodDate.subtract(Duration(days: result.cycleLength));
  }

  static String briefingBody(core.ActionResult? action) {
    if (action == null) {
      return 'No guidance for today \u2014 the phase could not be '
          'classified.';
    }
    final body = StringBuffer();
    body.write(
      action.cards.isNotEmpty
          ? '${action.cards.first.title}.'
          : 'A quiet check-in might be welcome today.',
    );
    if (action.foodSuggestions.isNotEmpty) {
      body.write(
        ' ${_lowerFirst(action.foodSuggestions.first)} could be a kind idea.',
      );
    }
    return body.toString();
  }

  static String _lowerFirst(String value) {
    if (value.isEmpty) return value;
    return value[0].toLowerCase() + value.substring(1);
  }

  Future<void> _scheduleDailyBriefings(
    ElaraResult result,
    PhaseTimeline timeline,
    core.SeverityResult? severity,
    AndroidScheduleMode mode,
  ) async {
    final today = dateOnly(_clock());
    for (var offset = 0; offset < horizonDays; offset++) {
      final day = today.add(Duration(days: offset));
      final fireAt = _atHour(day, briefingHour);
      if (!fireAt.isAfter(_clock())) continue;
      final phaseDay = timeline.dayFor(day);
      final action = _actionFor(phaseDay.phaseResult, severity);
      final phaseLabel = phaseDay.phaseResult == null
          ? 'Elara'
          : phaseLabelOf(phaseDay.phase);
      final cycleDay = phaseDay.phaseResult?.cycleDay;
      await _schedule(
        id: ElaraNotificationType.dailyBriefing.idBase + offset,
        type: ElaraNotificationType.dailyBriefing,
        title: cycleDay == null
            ? phaseLabel
            : '$phaseLabel \u00b7 Day $cycleDay',
        body: briefingBody(action),
        when: fireAt,
        mode: mode,
        payload: 'briefing:${dateKey(day)}',
      );
    }
  }

  Future<void> _schedulePmsWarning(
    PhaseTimeline timeline,
    AndroidScheduleMode mode,
  ) async {
    final today = dateOnly(_clock());
    for (var offset = 0; offset < cycleHorizonDays; offset++) {
      final day = today.add(Duration(days: offset));
      final fireAt = _atHour(day, briefingHour);
      if (!fireAt.isAfter(_clock())) continue;
      if (timeline.dayFor(day).phase != core.CyclePhase.lutealLate) continue;
      await _schedule(
        id: ElaraNotificationType.pmsWarning.idBase,
        type: ElaraNotificationType.pmsWarning,
        title: 'The late luteal phase is starting',
        body:
            'The days before a period can be harder. Offer support without '
            'assuming what is needed.',
        when: fireAt,
        mode: mode,
        payload: 'pms:${dateKey(day)}',
      );
      return;
    }
  }

  Future<void> _scheduleOvulationWindow(
    PhaseTimeline timeline,
    AndroidScheduleMode mode,
  ) async {
    final today = dateOnly(_clock());
    for (var offset = 0; offset < cycleHorizonDays; offset++) {
      final day = today.add(Duration(days: offset));
      final fireAt = _atHour(day, briefingHour);
      if (!fireAt.isAfter(_clock())) continue;
      if (timeline.dayFor(day).phase != core.CyclePhase.ovulatory) continue;
      await _schedule(
        id: ElaraNotificationType.ovulationWindow.idBase,
        type: ElaraNotificationType.ovulationWindow,
        title: 'Ovulatory phase begins',
        body:
            'The estimated fertile window opens today. This is a calendar '
            'estimate, not confirmation of ovulation.',
        when: fireAt,
        mode: mode,
        payload: 'ovulation:${dateKey(day)}',
      );
      return;
    }
  }

  Future<void> _schedulePeriodStart(
    ElaraResult result,
    AndroidScheduleMode mode,
  ) async {
    final predicted = dateOnly(result.nextPeriodDate);
    final fireAt = _atHour(predicted, briefingHour);
    if (!fireAt.isAfter(_clock())) return;
    final window = result.windowDays;
    await _schedule(
      id: ElaraNotificationType.periodStart.idBase,
      type: ElaraNotificationType.periodStart,
      title: 'Period expected today',
      body: window > 0
          ? 'Elara estimated this date with a \u00b1$window day window.'
          : 'Estimated from the recorded cycles.',
      when: fireAt,
      mode: mode,
      payload: 'period:${dateKey(predicted)}',
    );
  }

  Future<void> _scheduleClimateSpike(
    ElaraResult result,
    AndroidScheduleMode mode,
  ) async {
    final today = dateOnly(_clock());
    for (var offset = 0; offset < 2; offset++) {
      final day = today.add(Duration(days: offset));
      final fireAt = _atHour(day, climateHour);
      if (!fireAt.isAfter(_clock())) continue;
      final prediction = offset == 0 ? result : await _predictionForDate(day);
      if (prediction == null) continue;
      final heatIndex = prediction.environment.heatIndex;
      if (heatIndex <= climateSpikeThreshold) continue;
      final qualifier = prediction.environment.isFallback
          ? ' (seasonal estimate)'
          : '';
      await _schedule(
        id: ElaraNotificationType.climateSpike.idBase + offset,
        type: ElaraNotificationType.climateSpike,
        title:
            'Heat index above ${climateSpikeThreshold.toInt()}\u00b0C'
            '$qualifier',
        body:
            'Feels like ${heatIndex.toStringAsFixed(0)}\u00b0C today. '
            'Water and a cooler room may help.',
        when: fireAt,
        mode: mode,
        payload: 'climate:${dateKey(day)}',
      );
    }
  }

  Future<void> _schedule({
    required int id,
    required ElaraNotificationType type,
    required String title,
    required String body,
    required tz.TZDateTime when,
    required AndroidScheduleMode mode,
    String? payload,
  }) async {
    final shown = NotificationPrivacy(
      previewDetails: _previewDetails,
    ).apply(title: title, body: body);
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: shown.title,
        body: shown.body,
        scheduledDate: when,
        notificationDetails: NotificationDetails(
          android: androidDetailsFor(
            channelId: type.channelId,
            channelName: type.channelName,
          ),
        ),
        androidScheduleMode: mode,
        payload: payload,
      );
    } catch (error) {
      debugPrint('Elara: could not schedule $id (${type.name}): $error');
    }
  }

  Future<void> showNow({
    String title = 'Elara',
    String body = 'Notification icon check',
  }) async {
    await init();
    await _plugin.show(
      id: 999999,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          ElaraNotificationType.dailyBriefing.channelId,
          ElaraNotificationType.dailyBriefing.channelName,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          icon: notificationIconName,
          visibility: NotificationVisibility.public,
        ),
      ),
    );
  }

  Future<void> cancelType(ElaraNotificationType type) async {
    try {
      await init();
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (type.ids.contains(request.id)) {
          await _plugin.cancel(id: request.id);
        }
      }
    } catch (error) {
      debugPrint('Elara: could not cancel ${type.name}: $error');
    }
  }

  Future<void> cancelAll() async {
    try {
      await init();
      final pending = await _plugin.pendingNotificationRequests();
      for (final request in pending) {
        if (_isElaraId(request.id)) {
          await _plugin.cancel(id: request.id);
        }
      }
    } catch (error) {
      debugPrint('Elara: could not cancel reminders: $error');
    }
  }

  static bool _isElaraId(int id) =>
      ElaraNotificationType.values.any((type) => type.ids.contains(id));

  Future<void> _ensureBackgroundReschedule(AndroidScheduleMode mode) async {
    try {
      await AndroidAlarmManager.initialize();
      await AndroidAlarmManager.cancel(_backgroundAlarmId);
      await AndroidAlarmManager.periodic(
        const Duration(days: 1),
        _backgroundAlarmId,
        backgroundRescheduleCallback,

        startAt: _atHour(
          dateOnly(_clock()).add(const Duration(days: 1)),
          3,
        ).toLocal(),
        exact: mode == AndroidScheduleMode.exactAllowWhileIdle,
        wakeup: true,
        rescheduleOnReboot: true,
      );
    } catch (error) {
      debugPrint('Elara: background reschedule unavailable: $error');
    }
  }

  @pragma('vm:entry-point')
  static Future<void> backgroundRescheduleCallback() async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    await NotificationService().rescheduleAll();
  }

  Future<void> cancelBackgroundReschedule() async {
    try {
      await AndroidAlarmManager.cancel(_backgroundAlarmId);
    } catch (error) {
      debugPrint('Elara: could not cancel the background alarm: $error');
    }
  }

  Future<ElaraResult?> _predictionForDate(DateTime date) async {
    try {
      return await _predictionService.predict(date: date);
    } catch (_) {
      return null;
    }
  }

  static core.ActionResult? _actionFor(
    core.PhaseResult? phase,
    core.SeverityResult? severity,
  ) {
    if (phase == null || severity == null) return null;
    if (phase.phase == core.CyclePhase.unknown) return null;
    try {
      return core.ActionEngine().recommend(phase: phase, severity: severity);
    } catch (_) {
      return null;
    }
  }

  static tz.TZDateTime _atHour(DateTime day, int hour) =>
      tz.TZDateTime(tz.local, day.year, day.month, day.day, hour);

  void dispose() => _predictionService.dispose();
}
