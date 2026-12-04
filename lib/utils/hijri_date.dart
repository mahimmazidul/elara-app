import 'package:hijri/hijri_calendar.dart';

class HijriDate {
  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
    required this.monthName,
  });
  final int year;
  final int month;
  final int day;
  final String monthName;

  String get formatted => '$day $monthName $year';

  String get short => '$day $monthName $year';

  factory HijriDate.forDate(DateTime date) {
    try {
      final hijri = HijriCalendar.fromDate(date);
      return HijriDate(
        year: hijri.hYear,
        month: hijri.hMonth,
        day: hijri.hDay,
        monthName: hijri.getLongMonthName(),
      );
    } catch (_) {
      return const HijriDate(
        year: 0,
        month: 0,
        day: 0,
        monthName: 'Hijri date unavailable',
      );
    }
  }
  @override
  String toString() => formatted;
}

const List<String> hijriMonthNames = [
  'Muharram',
  'Safar',
  "Rabi' al-awwal",
  "Rabi' al-thani",
  'Jumada al-awwal',
  'Jumada al-thani',
  'Rajab',
  "Sha'ban",
  'Ramadan',
  'Shawwal',
  "Dhu al-Qi'dah",
  'Dhu al-Hijjah',
];
