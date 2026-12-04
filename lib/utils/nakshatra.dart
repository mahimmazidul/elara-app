import 'moon_phase.dart';

class Nakshatra {
  const Nakshatra({
    required this.index,
    required this.name,
    required this.longitude,
    required this.degreesInto,
  });

  final int index;

  final String name;

  final double longitude;

  final double degreesInto;

  int get number => index + 1;

  static const double segmentWidth = 360 / 27;

  static const List<String> names = [
    'Ashwini',
    'Bharani',
    'Krittika',
    'Rohini',
    'Mrigashira',
    'Ardra',
    'Punarvasu',
    'Pushya',
    'Ashlesha',
    'Magha',
    'Purva Phalguni',
    'Uttara Phalguni',
    'Hasta',
    'Chitra',
    'Swati',
    'Vishakha',
    'Anuradha',
    'Jyeshtha',
    'Mula',
    'Purva Ashadha',
    'Uttara Ashadha',
    'Shravana',
    'Dhanishta',
    'Shatabhisha',
    'Purva Bhadrapada',
    'Uttara Bhadrapada',
    'Revati',
  ];

  factory Nakshatra.forDate(DateTime date) {
    final utc = date.toUtc();
    final jd = julianDate(utc);
    final tropical = moonEclipticLongitude(jd);
    final sidereal = _norm360(tropical - laharAyanamsa(jd));
    return Nakshatra.fromSiderealLongitude(sidereal);
  }

  factory Nakshatra.fromSiderealLongitude(double siderealLongitude) {
    final longitude = _norm360(siderealLongitude);
    final rawIndex = longitude / segmentWidth;
    var index = rawIndex.floor();
    if (index >= names.length) index = names.length - 1;
    if (index < 0) index = 0;
    return Nakshatra(
      index: index,
      name: names[index],
      longitude: longitude,
      degreesInto: longitude - index * segmentWidth,
    );
  }
  @override
  String toString() =>
      'Nakshatra($name, #$number, ${degreesInto.toStringAsFixed(2)}° in)';
}

double laharAyanamsa(double jd) {
  final years = (jd - 2451545.0) / 365.25;
  return 23.85 + 0.013972 * years;
}

double _norm360(double degrees) {
  final d = degrees % 360;
  return d < 0 ? d + 360 : d;
}
