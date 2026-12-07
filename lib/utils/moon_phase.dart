import 'dart:math' as math;

class MoonPhase {
  const MoonPhase({
    required this.date,
    required this.phaseFraction,
    required this.illumination,
    required this.elongationDegrees,
    required this.moonLongitude,
    required this.sunLongitude,
  });

  final DateTime date;

  final double phaseFraction;

  final double illumination;

  final double elongationDegrees;
  final double moonLongitude;
  final double sunLongitude;

  int get bucketIndex {
    final f = phaseFraction;
    if (f < 0.033 || f >= 0.967) return 0;
    if (f < 0.216) return 1;
    if (f < 0.284) return 2;
    if (f < 0.467) return 3;
    if (f < 0.533) return 4;
    if (f < 0.716) return 5;
    if (f < 0.784) return 6;
    return 7;
  }

  String get name => _englishNames[bucketIndex];

  String get nameBangla => _banglaNames[bucketIndex];
  static const List<String> _englishNames = [
    'New moon',
    'Waxing crescent',
    'First quarter',
    'Waxing gibbous',
    'Full moon',
    'Waning gibbous',
    'Last quarter',
    'Waning crescent',
  ];
  static const List<String> _banglaNames = [
    'অমাবস্যা',
    'শুক্লপক্ষের সরু চাঁদ',
    'প্রথম চতুর্থাংশ',
    'শুক্লপক্ষের প্রায় পূর্ণ চাঁদ',
    'পূর্ণিমা',
    'কৃষ্ণপক্ষের প্রায় পূর্ণ চাঁদ',
    'শেষ চতুর্থাংশ',
    'কৃষ্ণপক্ষের সরু চাঁদ',
  ];

  String get illuminationLabel => '$illuminationPercent% illuminated';

  int get illuminationPercent => (illumination * 100).round();

  bool get isWaxing => phaseFraction < 0.5;

  factory MoonPhase.forDate(DateTime date) {
    final utc = date.toUtc();
    final jd = julianDate(utc);
    final moonLongitude = moonEclipticLongitude(jd);
    final sunLongitude = sunEclipticLongitude(jd);

    var elongation = (moonLongitude - sunLongitude) % 360;
    if (elongation < 0) elongation += 360;
    final fraction = elongation / 360.0;

    final illumination = (1 - math.cos(elongation * math.pi / 180)) / 2;
    return MoonPhase(
      date: utc,
      phaseFraction: fraction,
      illumination: illumination.clamp(0.0, 1.0),
      elongationDegrees: elongation,
      moonLongitude: moonLongitude,
      sunLongitude: sunLongitude,
    );
  }

  static double synodicEstimate(DateTime date) {
    const synodicMonth = 29.530588853;
    const referenceNewMoonJd = 2451550.26;
    final days = julianDate(date.toUtc()) - referenceNewMoonJd;
    final cycles = days / synodicMonth;
    return cycles - cycles.floorToDouble();
  }
}

double julianDate(DateTime date) {
  final utc = date.toUtc();
  return utc.millisecondsSinceEpoch / 86400000.0 + 2440587.5;
}

double _centuries(double jd) => (jd - 2451545.0) / 36525.0;
double _norm360(double degrees) {
  final d = degrees % 360;
  return d < 0 ? d + 360 : d;
}

double _sinDeg(double degrees) => math.sin(degrees * math.pi / 180);
double moonEclipticLongitude(double jd) {
  final t = _centuries(jd);

  final lPrime = _norm360(
    218.3164477 + 481267.88123421 * t - 0.0015786 * t * t + t * t * t / 538841,
  );

  final d = _norm360(
    297.8501921 + 445267.1114034 * t - 0.0018819 * t * t + t * t * t / 545868,
  );

  final mPrime = _norm360(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t);

  final m = _norm360(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t);

  final f = _norm360(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t);

  final series = <(double, double)>[
    (6.288774, m),
    (1.274027, 2 * d - m),
    // Meeus, Astronomical Algorithms 2nd ed., table 47.A: the third-largest
    // term of the Moon's mean longitude is 0.658314*sin(2D), not sin(D).
    // Dropping the 2 gave an elongation error up to 1.16 degrees, which was
    // enough to put ~10 days a year in the wrong named phase and to disagree
    // with the web prototype, which uses 2D.
    (0.658314, 2 * d),
    (0.213618, 2 * m),
    (-0.185116, mPrime),
    (-0.114332, 2 * f),
    (0.058793, 2 * d - 2 * m),
    (0.057066, 2 * d - mPrime - m),
    (0.053322, 2 * d + m),
    (0.045758, 2 * d - mPrime),
    (-0.040923, mPrime - m),
    (-0.034720, d),
    (-0.030383, mPrime + m),
    (0.015327, 2 * d - 2 * f),
    (-0.012528, m + 2 * f),
    (0.010980, m - 2 * f),
    (0.010675, 4 * d - m),
    (0.010034, 3 * m),
    (0.008548, 4 * d - 2 * m),
    (-0.007888, 2 * d + mPrime - m),
    (-0.006766, m + mPrime),
  ];
  var sum = 0.0;
  for (final (coefficient, argument) in series) {
    sum += coefficient * _sinDeg(argument);
  }
  return _norm360(lPrime + sum);
}

double sunEclipticLongitude(double jd) {
  final t = _centuries(jd);
  final l0 = _norm360(280.46646 + 36000.76983 * t + 0.0003032 * t * t);
  final m = _norm360(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
  final c =
      (1.914602 - 0.004817 * t - 0.000014 * t * t) * _sinDeg(m) +
      (0.019993 - 0.000101 * t) * _sinDeg(2 * m) +
      0.000289 * _sinDeg(3 * m);
  final trueLongitude = l0 + c;

  final omega = 125.04 - 1934.136 * t;
  final apparent = trueLongitude - 0.00569 - 0.00478 * _sinDeg(omega);
  return _norm360(apparent);
}
