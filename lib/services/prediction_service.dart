import 'package:elara_core/elara_core.dart' as core;
import '../data/database_helper.dart';
import '../data/models/cycle_entry.dart';
import '../data/models/cycle_mode.dart';
import '../models/elara_result.dart';
import 'climate_service.dart';

class PredictionService {
  PredictionService({
    DatabaseHelper? database,
    ClimateService? climateService,
    core.ElaraFusion? fusion,
    DateTime Function()? clock,
  }) : _database = database ?? DatabaseHelper.instance,
       _climateService = climateService ?? ClimateService(),
       _fusion = fusion ?? core.ElaraFusion(),
       _clock = clock ?? DateTime.now;
  final DatabaseHelper _database;
  final ClimateService _climateService;
  final core.ElaraFusion _fusion;
  final DateTime Function() _clock;

  static const int minimumClassifiableCycleLength = 15;

  Future<bool> isPredicting() async {
    try {
      return cycleModeFromSettings(await _database.getAllSettings()).predicts;
    } catch (_) {
      return true;
    }
  }

  Future<ElaraResult?> predict({DateTime? date}) async {
    final now = date ?? _clock();

    if (!await isPredicting()) return null;
    final List<CycleEntry> entries;
    try {
      entries = await _database.getAllCycles();
    } catch (_) {
      return null;
    }
    if (entries.isEmpty) return null;
    final history = _toCycleRecords(entries);
    if (history.isEmpty) return null;
    final core.PredictionResult? prediction;
    try {
      prediction = _fusion.predict(history);
    } catch (_) {
      return null;
    }
    if (prediction == null) return null;
    final environment = await _climateService.getTodayClimate(date: now);

    core.SeverityResult? severity;
    try {
      severity = core.SeverityModifier().calculate(
        environment.toEnvironmentConditions(),
      );
    } catch (_) {
      severity = null;
    }
    final classification = _classify(
      history: history,
      lastEntry: entries.last,
      cycleLength: prediction.cycleLength,
      date: now,
    );
    core.ActionResult? action;
    if (classification.phase != null && severity != null) {
      try {
        action = core.ActionEngine().recommend(
          phase: classification.phase!,
          severity: severity,
        );
      } catch (_) {
        action = null;
      }
    }
    return ElaraResult(
      prediction: prediction,
      environment: environment,
      generatedAt: now,
      phase: classification.phase,
      severity: severity,
      action: action,
      unavailableReason: classification.reason,
    );
  }

  List<core.CycleRecord> _toCycleRecords(List<CycleEntry> entries) {
    final records = <core.CycleRecord>[];
    DateTime? previous;
    for (final entry in entries) {
      final duration = entry.duration;

      final safeDuration = (duration != null && duration >= 1)
          ? duration
          : null;
      try {
        final record = core.CycleRecord(
          startDate: entry.startDate,
          periodDuration: safeDuration,
        );

        if (previous != null && !record.startDate.isAfter(previous)) continue;
        records.add(record);
        previous = record.startDate;
      } catch (_) {
        continue;
      }
    }
    return records;
  }

  ({core.PhaseResult? phase, String? reason}) _classify({
    required List<core.CycleRecord> history,
    required CycleEntry lastEntry,
    required int cycleLength,
    required DateTime date,
  }) {
    if (cycleLength < minimumClassifiableCycleLength) {
      return (
        phase: null,
        reason:
            'The estimated cycle is shorter than '
            '$minimumClassifiableCycleLength days, so no phase can be assigned.',
      );
    }
    final duration = lastEntry.duration;
    if (duration != null && duration > cycleLength) {
      return (
        phase: null,
        reason:
            'The recorded period is longer than the estimated cycle, '
            'so the phases would overlap.',
      );
    }
    try {
      final phase = core.PhaseClassifier().classify(
        lastPeriod: history.last,
        cycleLength: cycleLength,
        date: date,
      );
      return (phase: phase, reason: null);
    } on ArgumentError catch (error) {
      return (phase: null, reason: error.message.toString());
    } catch (_) {
      return (
        phase: null,
        reason: 'The current date could not be placed in the cycle.',
      );
    }
  }

  void dispose() => _climateService.dispose();
}
