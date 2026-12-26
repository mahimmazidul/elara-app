import 'package:flutter/foundation.dart';
import '../data/database_helper.dart';
import '../data/models/preference.dart';
import '../utils/voice.dart';

class PreferencesProvider extends ChangeNotifier {
  PreferencesProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;
  final DatabaseHelper _database;
  List<Preference> _all = const [];
  bool _isLoading = false;
  bool _isLoaded = false;
  String? _lastError;

  int _revision = 0;
  List<Preference> get all => List.unmodifiable(_all);
  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get lastError => _lastError;
  int get revision => _revision;
  bool get isEmpty => _all.isEmpty;

  List<Preference> get observations => List.unmodifiable(
    _all.where((p) => p.source == PreferenceSource.partnerObservation),
  );

  List<Preference> get herAnswers => List.unmodifiable(
    _all.where((p) => p.source == PreferenceSource.herAnswer),
  );

  List<Preference> get sharedAnswers =>
      List.unmodifiable(_all.where((p) => p.isHerOwn && p.shared));
  bool get hasSharedAnswers => sharedAnswers.isNotEmpty;

  String get summary {
    if (_all.isEmpty) return 'Nothing recorded yet';
    final hers = herAnswers.length;
    final mine = observations.length;
    final parts = <String>[
      if (hers > 0) Voice.current.statedCount(hers),
      if (mine > 0) Voice.current.noticedCount(mine),
    ];
    return parts.join(' \u00b7 ');
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _all = await _database.getAllPreferences();
      _isLoaded = true;
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not load preferences: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addObservation({
    required PreferenceCategory category,
    required String value,
    bool confirmedByHer = false,
  }) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _lastError = 'Write something first.';
      notifyListeners();
      return false;
    }
    return _write(
      Preference(
        category: category,
        value: trimmed,
        source: PreferenceSource.partnerObservation,
        status: confirmedByHer
            ? PreferenceStatus.confirmed
            : PreferenceStatus.unconfirmed,

        shared: true,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<bool> addHerAnswer({
    required PreferenceCategory category,
    required String value,
    required bool share,
  }) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _lastError = 'Write something first.';
      notifyListeners();
      return false;
    }
    return _write(
      Preference(
        category: category,
        value: trimmed,
        source: PreferenceSource.herAnswer,

        status: PreferenceStatus.confirmed,
        shared: share,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<bool> _write(Preference preference) async {
    try {
      await _database.insertPreference(preference);
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not save: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> update(Preference preference) async {
    if (preference.value.trim().isEmpty) {
      _lastError = 'Write something first.';
      notifyListeners();
      return false;
    }
    try {
      await _database.updatePreference(
        preference.copyWith(value: preference.value.trim()),
      );
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not save the change: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> setShared(Preference preference, bool shared) async {
    if (!preference.isHerOwn) return false;
    return update(preference.copyWith(shared: shared));
  }

  Future<bool> confirm(Preference preference) async {
    return update(preference.copyWith(status: PreferenceStatus.confirmed));
  }

  Future<bool> delete(int id) async {
    try {
      await _database.deletePreference(id);
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not remove that: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAll() async {
    try {
      await _database.deleteAllPreferences();
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not clear preferences: $error';
      notifyListeners();
      return false;
    }
  }
}
