library;

String dateKey(DateTime date) {
  final day = dateOnly(date);
  final month = day.month.toString().padLeft(2, '0');
  final dayOfMonth = day.day.toString().padLeft(2, '0');
  return '${day.year}-$month-$dayOfMonth';
}

String timestampKey(DateTime instant) => instant.toIso8601String();
DateTime parseDateKey(String value) {
  final parsed = DateTime.parse(value);
  return DateTime(parsed.year, parsed.month, parsed.day);
}

/// The calendar day a value stands for, as the local midnight that starts it.
///
/// An instant — a clock reading, `generatedAt`, `fetchedAt`, a UTC timestamp
/// from a restored export — is a point in time; the day it belongs to is
/// decided by the reader's zone, so it is converted first. (Engine calendar
/// values are normalized to local midnights at the ElaraResult boundary and
/// never need this rule; see `elara_result.dart`.)
DateTime dateOnly(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// [days] calendar days away from [date]'s day, landing on that day's local
/// midnight.
///
/// `Duration(days: n)` is exactly n×24 hours, but a calendar day is not —
/// daylight saving days are 23 or 25 hours long. Adding plain durations to
/// local midnights across a transition lands on 23:00 or 01:00 of a
/// neighboring day, and every day-level comparison made against it is off
/// by one. That off-by-one hid in a gap counter in Pacific/Chatham (+12:45)
/// on the first run of the date-zones CI matrix; this helper is the
/// arithmetic the day grid actually means.
DateTime addCalendarDays(DateTime date, int days) {
  final day = dateOnly(date);
  return DateTime(day.year, day.month, day.day + days);
}

/// Calendar days from [start] to [end], counted on the calendar, not the
/// clock.
///
/// The obvious `dateOnly(end).difference(dateOnly(start)).inDays` is wrong
/// twice over. A calendar day that contains a daylight-saving transition is 23
/// or 25 hours long, and `.inDays` floors elapsed hours: across a
/// spring-forward, 8 March → 9 March measures 23 hours and returns **0**. The
/// calendar has no 23-hour days — 8 March to 9 March is one day in every zone.
/// So compare the two days as UTC ordinals, where every day is exactly 24
/// hours and the difference is the true count. This was found on
/// `America/New_York`; Asia/Dhaka has no DST and never saw it.
int daysBetween(DateTime start, DateTime end) =>
    _utcOrdinal(dateOnly(end)).difference(_utcOrdinal(dateOnly(start))).inDays;

/// The day [localMidnight] falls on, expressed as a UTC date whose day fields
/// are that calendar day. Days are 24 hours apart in UTC, so ordinal
/// differences are exact day counts.
DateTime _utcOrdinal(DateTime localMidnight) =>
    DateTime.utc(localMidnight.year, localMidnight.month, localMidnight.day);

/// The calendar day [localInstant] falls on **in the reader's own zone**,
/// carried in the representation `elara_core` uses for dates: UTC midnight of
/// that day (see `calendarDate` in elara_core).
///
/// This is the only correct way to hand "which day is it?" to the engine. An
/// instant (`now.millisecondsSinceEpoch`) is not a day: before the UTC offset
/// hour — 02:00 in Asia/Dhaka is still 20:00 UTC *yesterday* — the instant's
/// UTC fields name the wrong day, and the classifier then reads the
/// classification date as preceding the period start and gives up.
DateTime utcCalendarDay(DateTime localInstant) =>
    DateTime.utc(localInstant.year, localInstant.month, localInstant.day);

/// Whether two instants fall on the same local calendar day.
bool isSameDay(DateTime a, DateTime b) => dateOnly(a) == dateOnly(b);

const List<String> _monthNamesFull = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Parses a typed date string in several common formats and returns the
/// date-only [DateTime], or null if it cannot be read.
///
/// Accepts `d MMM yyyy` ("2 Dec 2026"), `dd/MM/yyyy` ("02/12/2026"),
/// `d-M-yyyy` ("2-12-2026"), and `MMMM d, yyyy` ("December 2, 2026").
/// Shared by the onboarding card's date field and the date sheet, so one
/// parser means one set of accepted formats everywhere.
DateTime? parseFlexibleDate(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  DateTime? parsed;

  // d MMM yyyy  e.g. "2 Dec 2026"
  final re1 = RegExp(r'^(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})$');
  final m1 = re1.firstMatch(trimmed);
  if (m1 != null) {
    final abbr = m1.group(2)!.toLowerCase();
    final monthIdx = _monthNamesFull.indexWhere(
      (e) => e.toLowerCase().substring(0, 3) == abbr,
    );
    if (monthIdx != -1) {
      parsed = DateTime(
        int.parse(m1.group(3)!),
        monthIdx + 1,
        int.parse(m1.group(1)!),
      );
    }
  }

  // MMMM d, yyyy  e.g. "December 2, 2026"
  if (parsed == null) {
    final re2 = RegExp(r'^([A-Za-z]+)\s+(\d{1,2}),?\s+(\d{4})$');
    final m2 = re2.firstMatch(trimmed);
    if (m2 != null) {
      final full = m2.group(1)!.toLowerCase();
      final monthIdx = _monthNamesFull.indexWhere((e) => e.toLowerCase() == full);
      if (monthIdx != -1) {
        parsed = DateTime(
          int.parse(m2.group(3)!),
          monthIdx + 1,
          int.parse(m2.group(2)!),
        );
      }
    }
  }

  // dd/MM/yyyy or d/M/yyyy  e.g. "02/12/2026"
  if (parsed == null) {
    final re3 = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');
    final m3 = re3.firstMatch(trimmed);
    if (m3 != null) {
      final day = int.parse(m3.group(1)!);
      final month = int.parse(m3.group(2)!);
      if (month >= 1 && month <= 12) {
        parsed = DateTime(int.parse(m3.group(3)!), month, day);
      }
    }
  }

  // d-M-yyyy  e.g. "2-12-2026"
  if (parsed == null) {
    final re4 = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$');
    final m4 = re4.firstMatch(trimmed);
    if (m4 != null) {
      final day = int.parse(m4.group(1)!);
      final month = int.parse(m4.group(2)!);
      if (month >= 1 && month <= 12) {
        parsed = DateTime(int.parse(m4.group(4)!), month, day);
      }
    }
  }

  if (parsed == null) return null;
  return dateOnly(parsed);
}
