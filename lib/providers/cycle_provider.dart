import 'package:flutter/foundation.dart';
import '../data/database_helper.dart';
import '../data/date_keys.dart';
import '../data/models/cycle_entry.dart';

class CycleProvider extends ChangeNotifier {
  CycleProvider({DatabaseHelper? database, DateTime Function()? clock})
    : _database = database ?? DatabaseHelper.instance,
      _clock = clock ?? DateTime.now;

  /// A provider holding [cycles] and touching no database.
  ///
  /// For the lookups that are pure list arithmetic - which period covers a day,
  /// what the latest start was - so those can be tested without spinning up
  /// sqlite. It does not load, save or notify; anything that writes must use the
  /// real constructor.
  CycleProvider.forTesting({
    List<CycleEntry> cycles = const [],
    DateTime Function()? clock,
  }) : _database = DatabaseHelper.instance,
       _cycles = List<CycleEntry>.from(cycles),
       _clock = clock ?? DateTime.now;
  final DatabaseHelper _database;
  final DateTime Function() _clock;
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
    if (day.isAfter(dateOnly(_clock()))) {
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
      // Update the in-memory list directly instead of re-fetching every
      // cycle. The write is already durable; a full `load()` here rebuilt
      // the whole list (and every screen watching it) on every log.
      _upsertInMemory(stored);
      _revision++;
      _lastError = null;
      notifyListeners();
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

  /// Inserts or replaces [entry] in the in-memory list, keeping it sorted
  /// oldest-to-newest so `latest` and the calendar read the same order a
  /// fresh `load()` would produce.
  void _upsertInMemory(CycleEntry entry) {
    // Match on the row id first. A *moved* start keeps its id and changes its
    // date, so matching only on `startDate` appended a second entry and left
    // the old date in the list as a phantom period - `moveStartDate` then
    // reported `cycles.single` failing with "Too many elements", and Today
    // would have counted a period that no longer exists. Falling back to the
    // date still makes this an upsert for a freshly inserted row (which
    // arrives with an id, but not always the same one the list knows yet).
    var index = entry.id == null
        ? -1
        : _cycles.indexWhere((e) => e.id == entry.id);
    if (index < 0) {
      index = _cycles.indexWhere(
        (e) => isSameDay(e.startDate, entry.startDate),
      );
    }
    final next = [..._cycles];
    if (index >= 0) {
      next[index] = entry;
    } else {
      next.add(entry);
    }
    next.sort((a, b) => a.startDate.compareTo(b.startDate));
    _cycles = next;
  }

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
      final updated = existing.copyWith(
        duration: duration,
        clearDuration: duration == null,
      );
      await _database.updateCycle(updated);
      _upsertInMemory(updated);
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not update the period: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> moveStartDate(int id, DateTime newStartDate) async {
    final day = dateOnly(newStartDate);
    if (day.isAfter(dateOnly(_clock()))) {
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
      final moved = existing.copyWith(startDate: day);
      await _database.updateCycle(moved);
      _upsertInMemory(moved);
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not move that date: $error';
      notifyListeners();
      return false;
    }
  }

  /// The recorded period that *covers* [date], including days that are not its
  /// start.
  ///
  /// A period of five days puts five days on the calendar, and every one of
  /// them shows the day sheet's record actions. [entryOn] only matches the start
  /// date, so on day three of a period Move and Remove found nothing, returned
  /// early, and read as dead buttons - "button doesn't work". This is the lookup
  /// those actions should have used.
  CycleEntry? entryCovering(DateTime date) {
    final day = dateOnly(date);
    for (final cycle in _cycles) {
      final start = dateOnly(cycle.startDate);
      // A start with no length recorded still owns its own day.
      final span = (cycle.duration ?? 1) - 1;
      final end = addCalendarDays(start, span);
      if (!day.isBefore(start) && !day.isAfter(end)) return cycle;
    }
    return null;
  }

  CycleEntry? entryOn(DateTime date) {
    final day = dateOnly(date);
    for (final cycle in _cycles) {
      // `isSameDay`, not `==`. `DateTime.==` compares the instant to the
      // microsecond, so a start carrying any time component - which a restored
      // row or an older insert can - never matched the midnight the calendar
      // passes in. The lookup returned null, every caller did
      // `if (entry == null) return;`, and Remove/Move silently did nothing.
      if (isSameDay(cycle.startDate, day)) return cycle;
    }
    return null;
  }

  Future<bool> deleteCycle(int id) async {
    try {
      await _database.deleteCycle(id);
      _cycles = _cycles.where((e) => e.id != id).toList(growable: false);
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not delete the period: $error';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCycleByStartDate(DateTime startDate) async {
    final day = dateOnly(startDate);
    try {
      await _database.deleteCycleByStartDate(day);
      _cycles = _cycles
          .where((e) => e.startDate != day)
          .toList(growable: false);
      _revision++;
      _lastError = null;
      notifyListeners();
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
      _cycles = const [];
      _revision++;
      _lastError = null;
      notifyListeners();
      return true;
    } catch (error) {
      _lastError = 'Could not clear the cycle history: $error';
      notifyListeners();
      return false;
    }
  }
}
