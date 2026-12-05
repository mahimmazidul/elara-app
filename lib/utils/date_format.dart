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
