import 'package:flutter/foundation.dart';
import '../data/database_helper.dart';
import '../data/date_keys.dart';
import '../data/models/symptom.dart';

class SymptomsProvider extends ChangeNotifier {
  SymptomsProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;
  final DatabaseHelper _database;
  List<Symptom> _recent = const [];
  bool _isLoading = false;
  bool _isLoaded = false;
  String? _lastError;
  int _revision = 0;

  static const int windowDays = 60;

  List<Symptom> get recent => List.unmodifiable(_recent);
  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get lastError => _lastError;
  int get revision => _revision;
  bool get isEmpty => _recent.isEmpty;

  List<Symptom> on(DateTime date) {
    final day = dateOnly(date);
    return _recent.where((s) => s.date == day).toList();
  }

  Set<DateTime> markerDays() => {
    for (final symptom in _recent) dateOnly(symptom.date),
  };

  String get summary {
    if (_recent.isEmpty) return 'Nothing recorded';
    final days = markerDays().length;
    return days == 1 ? 'Recorded on 1 day' : 'Recorded on $days days';
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      final today = dateOnly(DateTime.now());
      _recent = await _database.getSymptomsBetween(
        today.subtract(const Duration(days: windowDays)),
        today,
      );
      _isLoaded = true;
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not load symptoms: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> log({
    required DateTime date,
    required SymptomKind kind,
    int severity = 2,
    String? note,
    Symptom? replacing,
  }) async {
    final day = dateOnly(date);
    if (day.isAfter(dateOnly(DateTime.now()))) {
      _lastError = 'A symptom cannot be recorded for a future day.';
      notifyListeners();
      return false;
    }
    if (severity < 1 || severity > 3) {
      _lastError = 'Choose how bad it was.';
      notifyListeners();
      return false;
    }
    try {
      final replacesId = replacing?.id;
      if (replacesId != null) {
        await _database.deleteSymptom(replacesId);
      }
      await _database.upsertSymptom(
        Symptom(
          date: day,
          kind: kind,
          severity: severity,
          note: (note == null || note.trim().isEmpty) ? null : note.trim(),
          createdAt: DateTime.now(),
        ),
      );
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not save that: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      await _database.deleteSymptom(id);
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
      await _database.deleteAllSymptoms();
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not clear symptoms: $error';
      notifyListeners();
      return false;
    }
  }
}
