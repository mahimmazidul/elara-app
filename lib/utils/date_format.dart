library;

/// The few date formats the UI repeats: the long form ("5 December 2026")
/// and the short form ("5 Dec 2026") used for day-like references.

const List<String> _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String formatLongDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

String formatShortDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1].substring(0, 3)} ${date.year}';

/// The day and abbreviated month, with **no year**: "27 Dec".
///
/// The prototype's `fmtDM`. The hero's "Estimated" column uses it — with the
/// year attached ("27 Dec 2026 ± 2 days") the string needs two lines at 15px
/// inside a phone-width hero and pushes the footer over the tab bar.
String formatDayMonthShort(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1].substring(0, 3)}';

const List<String> _weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// The full weekday name, e.g. "Monday".
String formatWeekday(DateTime date) => _weekdayNames[date.weekday - 1];

/// The day and month, e.g. "5 December" - the day-panel's heading form.
String formatDayMonth(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]}';
