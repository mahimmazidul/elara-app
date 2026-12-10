library;

String dateKey(DateTime date) {
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  return '${local.year}-$month-$day';
}

String timestampKey(DateTime instant) => instant.toIso8601String();
DateTime parseDateKey(String value) {
  final parsed = DateTime.parse(value);
  return DateTime(parsed.year, parsed.month, parsed.day);
}

DateTime dateOnly(DateTime value) {
  final local = value.toLocal();
  return DateTime(local.year, local.month, local.day);
}

int daysBetween(DateTime start, DateTime end) =>
    dateOnly(end).difference(dateOnly(start)).inDays;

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
