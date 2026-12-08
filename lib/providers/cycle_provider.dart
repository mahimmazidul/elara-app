import 'package:flutter/foundation.dart';
import '../data/database_helper.dart';
import '../data/date_keys.dart';
import '../data/models/cycle_entry.dart';

class CycleProvider extends ChangeNotifier {
  CycleProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;
  final DatabaseHelper _database;
  List<CycleEntry> _cycles = const [];
  bool _isLoading = false;
  String? _lastError;

  int _revision = 0;

  List<CycleEntry> get cycles => List.unmodifiable(_cycles);
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  int get revision => _revision;
  bool get isEmpty => _cycles.isEmpty;
  int get count => _cycles.length;
  CycleEntry? get latest => _cycles.isEmpty ? null : _cycles.last;

  List<int> get completedLengths {
    final lengths = <int>[];
    for (var i = 1; i < _cycles.length; i++) {
      final length = daysBetween(
        _cycles[i - 1].startDate,
        _cycles[i].startDate,
      );
      if (length > 0) lengths.add(length);
    }
    return lengths;
  }

  Future<void>? _inFlight;

  /// Loads the stored cycles, and is safe to call at any time.
  ///
  /// A load that starts while another is already running is *not* dropped: it
  /// waits for the one in flight and then reloads. Dropping it was a real
  /// hang — `main` kicks off a load at startup, and anything that wrote a
  /// cycle while that first read was still in flight (the onboarding card's
  /// Confirm, most easily) called `load()` from `addCycle` and got an early
  /// return. `_cycles` stayed empty with `isLoading` false, Today sat on its
  /// spinner, and nothing ever taught it otherwise. The dashboard looked
  /// frozen: the date had been saved, the date field had not moved, and the
  /// app appeared not to take the date at all.
  Future<void> load() async {
    final running = _inFlight;
    if (running != null) {
      await running;
    }
    final future = _load();
    _inFlight = future;
    try {
      await future;
    } finally {
      if (identical(_inFlight, future)) _inFlight = null;
    }
  }

  Future<void> _load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _cycles = await _database.getAllCycles();
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not load cycles: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  static const int minimumPlausibleCycleDays = 10;

  Future<CycleEntry?> addCycle({
    required DateTime startDate,
    int? duration,
  }) async {
    if (duration != null && duration < 1) {
      _lastError = 'A period duration must be at least one day.';
      notifyListeners();
      return null;
    }
    final day = dateOnly(startDate);
    if (day.isAfter(dateOnly(DateTime.now()))) {
      _lastError = 'A period cannot start in the future.';
      notifyListeners();
      return null;
    }

    final previous = _latestBefore(day);
    if (previous != null) {
      final gap = daysBetween(previous.startDate, day);
      if (gap > 0 && gap < minimumPlausibleCycleDays) {
        _lastError =
            'That is only $gap '
            '${gap == 1 ? 'day' : 'days'} after the last start on '
            '${_formatShort(previous.startDate)}. If this is the same period, '
            'change the earlier date instead.';
        notifyListeners();
        return null;
      }
    }
    try {
      final stored = await _database.upsertCycle(
        CycleEntry(startDate: day, duration: duration),
      );
      await load();
      _revision++;
      _lastError = null;
      return stored;
    } catch (error) {
      _lastError = 'Could not save the period: $error';
      notifyListeners();
      return null;
    }
  }

  CycleEntry? _latestBefore(DateTime day) {
    CycleEntry? best;
    for (final entry in _cycles) {
      if (entry.startDate.isBefore(day) &&
          (best == null || entry.startDate.isAfter(best.startDate))) {
        best = entry;
      }
    }
    return best;
  }

  static String _formatShort(DateTime date) => '${date.day}/${date.month}';

  Future<bool> updateDuration(int id, int? duration) async {
    if (duration != null && duration < 1) {
      _lastError = 'A period duration must be at least one day.';
      notifyListeners();
      return false;
    }
    try {
      final existing = await _database.getCycleById(id);
      if (existing == null) {
        _lastError = 'That period no longer exists.';
        notifyListeners();
        return false;
      }
      await _database.updateCycle(
        existing.copyWith(duration: duration, clearDuration: duration == null),
      );
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not update the period: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> moveStartDate(int id, DateTime newStartDate) async {
    final day = dateOnly(newStartDate);
    if (day.isAfter(dateOnly(DateTime.now()))) {
      _lastError = 'A period cannot start in the future.';
      notifyListeners();
      return false;
    }
    try {
      final existing = await _database.getCycleById(id);
      if (existing == null) {
        _lastError = 'That period no longer exists.';
        notifyListeners();
        return false;
      }
      if (day == existing.startDate) {
        _lastError = null;
        return true;
      }
      final collision = await _database.getCycleByStartDate(day);
      if (collision != null && collision.id != id) {
        _lastError = 'There is already a period recorded on that date.';
        notifyListeners();
        return false;
      }
      await _database.updateCycle(existing.copyWith(startDate: day));
      await load();
      _revision++;
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = 'Could not move that date: $error';
      notifyListeners();
      return false;
    }
  }

  CycleEntry? entryOn(DateTime date) {
    final day = dateOnly(date);
    for (final cycle in _cycles) {
      if (cycle.startDate == day) return cycle;
    }
    return null;
  }

  Future<bool> deleteCycle(int id) async {
    try {
      await _database.deleteCycle(id);
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not delete the period: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCycleByStartDate(DateTime startDate) async {
    try {
      await _database.deleteCycleByStartDate(startDate);
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not delete the period: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteAll() async {
    try {
      await _database.deleteAllCycles();
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not clear the cycle history: $error';
      notifyListeners();
      return false;
    }
  }
}
