import 'package:elara_core/elara_core.dart' as core;
import '../data/date_keys.dart';
import '../data/models/climate_snapshot.dart';

class ElaraResult {
  const ElaraResult({
    required this.prediction,
    required this.environment,
    required this.generatedAt,
    this.phase,
    this.severity,
    this.action,
    this.unavailableReason,
  });

  final core.PredictionResult prediction;

  final ClimateSnapshot environment;
  final DateTime generatedAt;
  final core.PhaseResult? phase;
  final core.SeverityResult? severity;
  final core.ActionResult? action;

  final String? unavailableReason;

  /// The engine's dates are calendar values in UTC clothing: `elara_core`
  /// normalizes every date it touches (`calendarDate`) to UTC midnight of the
  /// day it means. Reading those with `.toLocal()` — as the shared date
  /// helpers do for instants — slides them into the neighbouring day in every
  /// zone that is not UTC, so the countdown could say "7 days" under a date
  /// eight days out. Every date that leaves this class for the UI is
  /// therefore rewritten as the local midnight of the same calendar day: same
  /// fields, app vocabulary.
  DateTime _appDay(DateTime engineDay) =>
      DateTime(engineDay.year, engineDay.month, engineDay.day);

  DateTime get nextPeriodDate => _appDay(prediction.predictedDate);

  /// The estimate's window, as the two local days it runs between.
  DateTime get windowStart => _appDay(prediction.window.start);
  DateTime get windowEnd => _appDay(prediction.window.end);

  int get daysUntilNextPeriod =>
      daysBetween(generatedAt, nextPeriodDate);

  core.DateRange get window => prediction.window;
  int get cycleLength => prediction.cycleLength;

  double get confidence => prediction.confidence;
  int get windowDays => prediction.windowDays;

  bool get isObserved => prediction.isObserved;
  core.CyclePhase get phaseOrUnknown => phase?.phase ?? core.CyclePhase.unknown;

  List<String> get contributingEngines => prediction.contributingEngines
      .map((engine) => engine.engineName)
      .toList(growable: false);

  bool get isFertileWindow => phase?.isFertile ?? false;
  bool get isOverdue => daysUntilNextPeriod < 0;
  bool get hasLowConfidence => confidence < 0.5;
  bool get isEnvironmentalFallback => environment.isFallback;
  @override
  String toString() =>
      'ElaraResult(next: ${dateKey(nextPeriodDate)}, '
      'len: $cycleLength, +/-$windowDays d, conf: '
      '${confidence.toStringAsFixed(3)}, phase: $phaseOrUnknown)';
}
