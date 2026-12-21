import 'dart:math' as math;
import '../../data/date_keys.dart';
import '../../data/models/climate_snapshot.dart';
import '../../models/elara_result.dart';
import '../../providers/cycle_provider.dart';
import '../../utils/phase_timeline.dart';

class InsightsStats {
  const InsightsStats._();
  static double mean(List<int> values) {
    if (values.isEmpty) return 0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  static double sampleSd(List<int> values) {
    if (values.length < 2) return 0;
    final average = mean(values);
    final sumSquares = values
        .map((v) => (v - average) * (v - average))
        .reduce((a, b) => a + b);
    return math.sqrt(sumSquares / (values.length - 1));
  }

  static List<({DateTime date, double heatIndex})> heatPoints(
    List<ClimateSnapshot>? history, {
    DateTime? today,
    int days = 30,
  }) {
    final snapshots = history ?? const <ClimateSnapshot>[];
    if (snapshots.isEmpty) return const [];
    final cutoff = addCalendarDays(today ?? DateTime.now(), -days);
    return [
      for (final snapshot in snapshots)
        if (!snapshot.date.isBefore(cutoff))
          (date: snapshot.date, heatIndex: snapshot.heatIndex),
    ];
  }

  static List<({int startIndex, int endIndex, String phaseKey})> bandsFor({
    required ElaraResult? result,
    required CycleProvider cycles,
    required List<({DateTime date, double heatIndex})> points,
    DateTime? today,
  }) {
    final latest = cycles.latest;
    if (points.isEmpty || latest == null || result == null) return const [];
    final timeline = PhaseTimeline(
      lastPeriodStart: latest.startDate,
      cycleLength: result.cycleLength,
      periodDuration: latest.duration,
      today: today ?? DateTime.now(),
    );
    final bands = <({int startIndex, int endIndex, String phaseKey})>[];
    var runStart = 0;
    var currentKey = timeline.dayFor(points.first.date).key;
    for (var i = 1; i < points.length; i++) {
      final key = timeline.dayFor(points[i].date).key;
      if (key != currentKey) {
        bands.add((
          startIndex: runStart,
          endIndex: i - 1,
          phaseKey: currentKey,
        ));
        runStart = i;
        currentKey = key;
      }
    }
    bands.add((
      startIndex: runStart,
      endIndex: points.length - 1,
      phaseKey: currentKey,
    ));
    return bands;
  }

  static String cycleSummary(List<int> lengths) {
    if (lengths.isEmpty) return 'No completed cycles yet';
    if (lengths.length == 1) {
      return '1 completed cycle · nothing to compare yet';
    }
    final average = mean(lengths).toStringAsFixed(1);
    return '${lengths.length} completed cycles · $average days on average';
  }

  static String spreadSummary(List<int> lengths) {
    if (lengths.length < 2) return 'Needs two completed cycles';
    return 'Spread ${sampleSd(lengths).toStringAsFixed(1)} days (1 SD)';
  }
}
