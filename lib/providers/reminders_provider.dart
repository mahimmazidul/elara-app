import 'package:flutter/foundation.dart';
import '../data/database_helper.dart';
import '../data/date_keys.dart';
import '../data/models/care_reminder.dart';

class RemindersProvider extends ChangeNotifier {
  RemindersProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;
  final DatabaseHelper _database;
  List<CareReminder> _window = const [];
  bool _isLoading = false;
  bool _isLoaded = false;
  String? _lastError;
  int _revision = 0;

  /// `load()` awaits a database read, and the tree that asked for it can be
  /// torn down while that read is in flight - `ChangeNotifierProvider` disposes
  /// the notifier with the widget. Notifying after that trips Flutter's
  /// use-after-dispose assertion, so every notification goes through `_notify`.
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  static const int windowDays = 60;

  static const int horizonDays = 365;
  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  String? get lastError => _lastError;
  int get revision => _revision;
  bool get isEmpty => _window.isEmpty;

  List<CareReminder> get all => List.unmodifiable(_window);

  List<CareReminder> on(DateTime date) {
    final day = dateOnly(date);
    return _window.where((r) => dateOnly(r.date) == day).toList();
  }

  Set<DateTime> markerDays() => {
    for (final reminder in _window) dateOnly(reminder.date),
  };

  List<CareReminder> upcoming({DateTime? from, int days = 7}) {
    final start = dateOnly(from ?? DateTime.now());
    final end = addCalendarDays(start, days);
    return _window
        .where((r) => !r.done)
        .where((r) => !dateOnly(r.date).isBefore(start))
        .where((r) => !dateOnly(r.date).isAfter(end))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  List<CareReminder> get dueNow {
    final today = dateOnly(DateTime.now());
    return _window
        .where((r) => !r.done)
        .where((r) => !dateOnly(r.date).isAfter(today))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  Future<void> load() async {
    _isLoading = true;
    _notify();
    try {
      final today = dateOnly(DateTime.now());
      _window = await _database.getRemindersBetween(
        addCalendarDays(today, -windowDays),
        addCalendarDays(today, horizonDays),
      );
      _isLoaded = true;
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not load reminders: $error';
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  Future<bool> add({
    required DateTime date,
    required String title,
    String? note,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      _lastError = 'Write what you want to remember.';
      _notify();
      return false;
    }
    final day = dateOnly(date);
    final today = dateOnly(DateTime.now());
    if (day.isBefore(addCalendarDays(today, -windowDays)) ||
        day.isAfter(addCalendarDays(today, horizonDays))) {
      _lastError = 'That date is outside the range Elara keeps.';
      _notify();
      return false;
    }
    try {
      await _database.insertReminder(
        CareReminder(
          date: day,
          title: trimmed,
          note: (note == null || note.trim().isEmpty) ? null : note.trim(),
          createdAt: DateTime.now(),
        ),
      );
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not save that: $error';
      _notify();
      return false;
    }
  }

  Future<bool> update(CareReminder reminder) async {
    if (reminder.title.trim().isEmpty) {
      _lastError = 'Write what you want to remember.';
      _notify();
      return false;
    }
    try {
      await _database.updateReminder(
        reminder.copyWith(
          title: reminder.title.trim(),
          note: (reminder.note == null || reminder.note!.trim().isEmpty)
              ? null
              : reminder.note!.trim(),
          clearNote: reminder.note == null || reminder.note!.trim().isEmpty,
        ),
      );
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not save the change: $error';
      _notify();
      return false;
    }
  }

  Future<bool> setDone(CareReminder reminder, bool done) =>
      update(reminder.copyWith(done: done));
  Future<bool> delete(int id) async {
    try {
      await _database.deleteReminder(id);
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not remove that: $error';
      _notify();
      return false;
    }
  }

  Future<bool> deleteAll() async {
    try {
      await _database.deleteAllReminders();
      await load();
      _revision++;
      return true;
    } catch (error) {
      _lastError = 'Could not clear reminders: $error';
      _notify();
      return false;
    }
  }

  String get summary {
    final pending = _window.where((r) => !r.done).length;
    if (pending == 0) return 'Nothing planned';
    return pending == 1 ? '1 thing planned' : '$pending things planned';
  }
}
