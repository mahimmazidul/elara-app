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

  DateTime get nextPeriodDate => prediction.predictedDate;

  int get daysUntilNextPeriod =>
      daysBetween(generatedAt, prediction.predictedDate);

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
