import 'package:material_ui/material_ui.dart';

import '../data/database_helper.dart';
import '../data/models/cycle_mode.dart';
import 'settings_keys.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;
  final DatabaseHelper _database;
  Map<String, String> _values = const {};
  bool _isLoading = false;
  bool _isLoaded = false;
  String? _lastError;

  int _revision = 0;
  Map<String, String> get values => Map.unmodifiable(_values);
  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get lastError => _lastError;
  int get revision => _revision;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _values = await _database.getAllSettings();
      _isLoaded = true;
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not read settings: $error';

      _values = {...DatabaseHelper.defaultSettings, ..._values};
      _isLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  double get latitude =>
      _readDouble(SettingsKeys.latitude, SettingsKeys.defaultLatitude);

  double get longitude =>
      _readDouble(SettingsKeys.longitude, SettingsKeys.defaultLongitude);

  String get locationLabel => _values[SettingsKeys.locationLabel] ?? '';

  String get locationSummary {
    final label = locationLabel;
    if (label.isNotEmpty) return label;
    return '${latitude.toStringAsFixed(3)}, ${longitude.toStringAsFixed(3)}';
  }

  ThemeMode get themeMode {
    switch (_values[SettingsKeys.themeMode]) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      default:
        return ThemeMode.system;
    }
  }

  String get themeModeKey =>
      _values[SettingsKeys.themeMode] ?? SettingsKeys.defaultThemeMode;
  bool get privacyCardDismissed =>
      _values[SettingsKeys.privacyCardDismissed] == 'true';

  Future<bool> dismissPrivacyCard() =>
      setValue(SettingsKeys.privacyCardDismissed, 'true');

  bool get notificationsEnabled => _readBool(
    SettingsKeys.notificationEnabled,
    SettingsKeys.defaultNotificationEnabled,
  );
  double _readDouble(String key, double fallback) {
    final raw = _values[key];
    if (raw == null) return fallback;
    final parsed = double.tryParse(raw);
    if (parsed == null || !parsed.isFinite) return fallback;
    return parsed;
  }

  bool get notifyDailyBriefing => _readBool(
    SettingsKeys.notifyDailyBriefing,
    SettingsKeys.defaultNotifyDailyBriefing,
  );
  bool get notifyPmsWarning => _readBool(
    SettingsKeys.notifyPmsWarning,
    SettingsKeys.defaultNotifyPmsWarning,
  );
  bool get notifyOvulationWindow => _readBool(
    SettingsKeys.notifyOvulationWindow,
    SettingsKeys.defaultNotifyOvulationWindow,
  );
  bool get notifyPeriodStart => _readBool(
    SettingsKeys.notifyPeriodStart,
    SettingsKeys.defaultNotifyPeriodStart,
  );
  bool get notifyClimateSpike => _readBool(
    SettingsKeys.notifyClimateSpike,
    SettingsKeys.defaultNotifyClimateSpike,
  );

  int get enabledReminderCount => [
    notifyDailyBriefing,
    notifyPmsWarning,
    notifyOvulationWindow,
    notifyPeriodStart,
    notifyClimateSpike,
  ].where((on) => on).length;

  bool get notifyPreviewDetails => _readBool(
    SettingsKeys.notifyPreviewDetails,
    SettingsKeys.defaultNotifyPreviewDetails,
  );

  bool get updatesAutoCheck => _readBool(
    SettingsKeys.updatesAutoCheck,
    SettingsKeys.defaultUpdatesAutoCheck,
  );
  Future<bool> setUpdatesAutoCheck(bool value) =>
      setValue(SettingsKeys.updatesAutoCheck, value ? 'true' : 'false');

  static const Duration updateCheckInterval = Duration(hours: 6);

  DateTime? get lastUpdateCheck {
    final raw = _values[SettingsKeys.lastUpdateCheck];
    return raw == null ? null : DateTime.tryParse(raw);
  }

  bool get updateCheckDue {
    final last = lastUpdateCheck;
    if (last == null) return true;
    return DateTime.now().subtract(updateCheckInterval).isAfter(last);
  }

  Future<bool> setLastUpdateCheck(DateTime when) =>
      setValue(SettingsKeys.lastUpdateCheck, when.toIso8601String());
  Future<bool> setNotifyPreviewDetails(bool value) =>
      setValue(SettingsKeys.notifyPreviewDetails, value ? 'true' : 'false');
  Future<bool> setNotifyDailyBriefing(bool value) =>
      setValue(SettingsKeys.notifyDailyBriefing, value ? 'true' : 'false');
  Future<bool> setNotifyPmsWarning(bool value) =>
      setValue(SettingsKeys.notifyPmsWarning, value ? 'true' : 'false');
  Future<bool> setNotifyOvulationWindow(bool value) =>
      setValue(SettingsKeys.notifyOvulationWindow, value ? 'true' : 'false');
  Future<bool> setNotifyPeriodStart(bool value) =>
      setValue(SettingsKeys.notifyPeriodStart, value ? 'true' : 'false');
  Future<bool> setNotifyClimateSpike(bool value) =>
      setValue(SettingsKeys.notifyClimateSpike, value ? 'true' : 'false');

  CycleMode get cycleMode =>
      CycleMode.fromStorageKey(_values[SettingsKeys.cycleMode]);

  PauseReason? get pauseReason =>
      PauseReason.fromStorageKey(_values[SettingsKeys.pauseReason]);

  DateTime? get pauseSince {
    final raw = _values[SettingsKeys.pauseSince];
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  /// The day she last said her period had not started, or null when that answer
  /// does not belong to [estimate].
  ///
  /// Comparing against the estimate is the whole expiry rule: a "Not yet" about
  /// the period that was due on the 3rd says nothing about a cycle that has since
  /// been logged and re-forecast.
  DateTime? periodAbsentAsOf(DateTime estimate) {
    final raw = _values[SettingsKeys.periodAbsentOn];
    if (raw == null) return null;
    final on = DateTime.tryParse(raw);
    if (on == null) return null;
    final about = DateTime.tryParse(
      _values[SettingsKeys.periodAbsentAbout] ?? '',
    );
    if (about == null) return null;
    return _sameDay(about, estimate) ? on : null;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Records "the period has not started as of [on], about the estimate
  /// [about]". Nothing else changes: the forecast is untouched, the count keeps
  /// running. What changes is that the app now knows this from her, not from a
  /// model, and can say so and check back instead of going silent.
  Future<bool> markPeriodAbsent({
    required DateTime on,
    required DateTime about,
  }) {
    String day(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
    // Two writes rather than one. If the second fails the pair no longer
    // matches, and the failure direction is the safe one: an answer the app
    // cannot tie to an estimate is dropped, not trusted.
    return setValue(
      SettingsKeys.periodAbsentAbout,
      day(about),
    ).then((ok) => ok ? setValue(SettingsKeys.periodAbsentOn, day(on)) : false);
  }

  Future<bool> setCycleMode(
    CycleMode mode, {
    PauseReason? reason,
    DateTime? since,
  }) async {
    if (mode.predicts) {
      final ok = await setValue(SettingsKeys.cycleMode, mode.storageKey);
      if (!ok) return false;
      await setValue(SettingsKeys.pauseReason, '');
      await setValue(SettingsKeys.pauseSince, '');
      return true;
    }
    final started = (since ?? DateTime.now());
    final day =
        '${started.year.toString().padLeft(4, '0')}-'
        '${started.month.toString().padLeft(2, '0')}-'
        '${started.day.toString().padLeft(2, '0')}';
    try {
      await _database.setSettings({
        SettingsKeys.cycleMode: mode.storageKey,
        SettingsKeys.pauseReason: reason?.storageKey ?? '',
        SettingsKeys.pauseSince: day,
      });
      _values = {
        ..._values,
        SettingsKeys.cycleMode: mode.storageKey,
        SettingsKeys.pauseReason: reason?.storageKey ?? '',
        SettingsKeys.pauseSince: day,
      };
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not save the cycle mode: $error';
      notifyListeners();
      return false;
    }
  }

  bool _readBool(String key, bool fallback) {
    final raw = _values[key];
    if (raw == null) return fallback;
    if (raw == 'true') return true;
    if (raw == 'false') return false;
    return fallback;
  }

  Future<bool> setThemeMode(ThemeMode mode) {
    final stored = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    return setValue(SettingsKeys.themeMode, stored);
  }

  Future<bool> setNotificationsEnabled(bool enabled) =>
      setValue(SettingsKeys.notificationEnabled, enabled ? 'true' : 'false');

  Future<bool> setLocation({
    required double latitude,
    required double longitude,
    String? label,
  }) async {
    if (!latitude.isFinite || !longitude.isFinite) {
      _lastError = 'Coordinates must be finite numbers.';
      notifyListeners();
      return false;
    }
    if (latitude.abs() > 90 || longitude.abs() > 180) {
      _lastError = 'Coordinates are out of range.';
      notifyListeners();
      return false;
    }
    try {
      final write = <String, String>{
        SettingsKeys.latitude: latitude.toString(),
        SettingsKeys.longitude: longitude.toString(),
        SettingsKeys.locationLabel: label ?? '',
      };
      await _database.setSettings(write);
      _values = {..._values, ...write};
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not save location: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> setValue(String key, String value) async {
    if (key.trim().isEmpty) {
      _lastError = 'A settings key cannot be empty.';
      notifyListeners();
      return false;
    }
    try {
      await _database.setSetting(key, value);
      _values = {..._values, key: value};
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not save "$key": $error';
      notifyListeners();
      return false;
    }
  }
}
