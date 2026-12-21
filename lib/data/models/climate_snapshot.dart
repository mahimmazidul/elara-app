import 'dart:math' as math;
import 'package:elara_core/elara_core.dart' as core;
import '../date_keys.dart';

class HeatIndexCalculator {
  HeatIndexCalculator._();

  static double steadman({
    required double temperatureCelsius,
    required double relativeHumidity,
  }) {
    if (!temperatureCelsius.isFinite) return 0;
    if (!relativeHumidity.isFinite) return temperatureCelsius;
    final t = temperatureCelsius;
    final rh = relativeHumidity.clamp(0.0, 100.0).toDouble();
    final vapourPressure =
        (rh / 100) * 6.105 * math.exp(17.27 * t / (237.7 + t));
    const assumedWindSpeed = 1.0;
    final apparent = t + 0.33 * vapourPressure - 0.70 * assumedWindSpeed - 4.00;
    return apparent.isFinite ? apparent : t;
  }
}

class ClimateSnapshot {
  ClimateSnapshot({
    this.id,
    required DateTime date,
    required this.temperature,
    required this.humidity,
    required this.heatIndex,
    required this.sunshineHours,
    required this.pm25,
    required this.aqiCategory,
    DateTime? fetchedAt,
    this.isFallback = false,
    this.seasonNote,
  }) : date = dateOnly(date),
       fetchedAt = fetchedAt ?? DateTime.now();
  final int? id;

  final DateTime date;

  final double temperature;

  final double humidity;

  final double heatIndex;

  final double sunshineHours;

  final double pm25;

  final String aqiCategory;

  final DateTime fetchedAt;

  final bool isFallback;

  final String? seasonNote;
  static const Duration cacheTtl = Duration(hours: 3);

  bool isFreshAt(DateTime now) {
    final age = now.difference(fetchedAt);

    return !age.isNegative && age < cacheTtl;
  }

  core.EnvironmentConditions toEnvironmentConditions({
    int hydrationLevel = 2,
    core.Season? seasonOverride,
  }) {
    return core.EnvironmentConditions(
      heatIndex: heatIndex,
      pm25: pm25,
      aqiCategory: aqiBandFromLabel(aqiCategory),
      sunshineHours: sunshineHours.clamp(0, 24).toDouble(),
      season: seasonOverride ?? seasonFor(date),
      hydrationLevel: hydrationLevel.clamp(1, 3),
      humidityPercent: humidity.clamp(0, 100).toDouble(),
    );
  }

  static core.Season seasonFor(DateTime date) {
    final month = date.month;
    if (month == 12 || month <= 2) return core.Season.winter;
    if (month <= 5) return core.Season.preMonsoon;
    if (month <= 9) return core.Season.monsoon;
    return core.Season.postMonsoon;
  }

  static String aqiCategoryFor(double pm25) {
    if (pm25 <= 12.0) return 'Good';
    if (pm25 <= 35.4) return 'Moderate';
    if (pm25 <= 55.4) return 'Unhealthy for Sensitive Groups';
    if (pm25 <= 150.4) return 'Unhealthy';
    if (pm25 <= 250.4) return 'Very Unhealthy';
    return 'Hazardous';
  }

  static int aqiBandFromLabel(String label) {
    switch (label) {
      case 'Good':
        return 1;
      case 'Moderate':
        return 2;
      case 'Unhealthy for Sensitive Groups':
        return 3;
      case 'Unhealthy':
        return 4;
      case 'Very Unhealthy':
      case 'Hazardous':
        return 5;
      default:
        return 2;
    }
  }

  factory ClimateSnapshot.seasonalFallback(DateTime date, {DateTime? now}) {
    final month = date.month;
    final String season;
    final double temperature;
    final double humidity;
    final double sunshine;
    final double pm25;
    if (month == 12 || month <= 2) {
      season = 'Winter';
      temperature = 18;
      humidity = 65;
      sunshine = 7.5;
      pm25 = 80;
    } else if (month <= 5) {
      season = 'Pre-monsoon';
      temperature = 32;
      humidity = 75;
      sunshine = 6;
      pm25 = 60;
    } else if (month <= 9) {
      season = 'Monsoon';
      temperature = 29;
      humidity = 90;
      sunshine = 3.5;
      pm25 = 35;
    } else {
      season = 'Post-monsoon';
      temperature = 26;
      humidity = 78;
      sunshine = 7;
      pm25 = 50;
    }
    return ClimateSnapshot(
      date: dateOnly(date),
      temperature: temperature,
      humidity: humidity,
      heatIndex: HeatIndexCalculator.steadman(
        temperatureCelsius: temperature,
        relativeHumidity: humidity,
      ),
      sunshineHours: sunshine,
      pm25: pm25,
      aqiCategory: aqiCategoryFor(pm25),
      fetchedAt: now ?? DateTime.now(),
      isFallback: true,
      seasonNote: season,
    );
  }
  factory ClimateSnapshot.fromMap(Map<String, Object?> map) {
    double readDouble(String column) {
      final value = map[column];
      return value == null ? 0 : (value as num).toDouble();
    }

    return ClimateSnapshot(
      id: map['id'] as int?,
      date: parseDateKey(map['date']! as String),
      temperature: readDouble('temperature'),
      humidity: readDouble('humidity'),
      heatIndex: readDouble('heat_index'),
      sunshineHours: readDouble('sunshine_hours'),
      pm25: readDouble('pm25'),
      aqiCategory: (map['aqi_category'] as String?) ?? 'Unknown',
      fetchedAt: DateTime.parse(map['fetched_at']! as String),
      // Provenance is persisted with the numbers. It used to be dropped by
      // this round trip, so a partially estimated snapshot reloaded from the
      // cache claimed to be live measurements for up to three hours —
      // seasonal PM2.5 presented as if an instrument had read it.
      isFallback: (map['is_fallback'] as int? ?? 0) != 0,
      seasonNote: map['season_note'] as String?,
    );
  }
  Map<String, Object?> toMap({bool includeId = false}) => {
    if (includeId && id != null) 'id': id,
    'date': dateKey(date),
    'temperature': temperature,
    'humidity': humidity,
    'heat_index': heatIndex,
    'sunshine_hours': sunshineHours,
    'pm25': pm25,
    'aqi_category': aqiCategory,
    'fetched_at': timestampKey(fetchedAt),
    'is_fallback': isFallback ? 1 : 0,
    'season_note': seasonNote,
  };
  @override
  String toString() =>
      'ClimateSnapshot(${dateKey(date)}: ${temperature.toStringAsFixed(1)}C, '
      '${humidity.toStringAsFixed(0)}% RH, '
      'HI ${heatIndex.toStringAsFixed(1)}, '
      '${sunshineHours.toStringAsFixed(1)}h sun, '
      'PM2.5 ${pm25.toStringAsFixed(0)} '
      '[${isFallback ? 'fallback' : 'live'}])';
}
