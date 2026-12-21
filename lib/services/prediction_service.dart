import 'package:elara_core/elara_core.dart' as core;
import 'package:flutter/foundation.dart';

import '../data/database_helper.dart';
import '../data/date_keys.dart';
import '../data/models/cycle_entry.dart';
import '../data/models/cycle_mode.dart';
import '../data/models/climate_snapshot.dart';
import '../models/elara_result.dart';
import 'climate_service.dart';

/// Payload and snapshot for the prediction isolate. Every type here is
/// `@immutable` so it can cross the `compute()` boundary; the non-immutable
/// `elara_core` objects are reconstructed on the main isolate in
/// [PredictionService._fromSnapshot].
@immutable
class _HistoryRow {
  const _HistoryRow(this.startMillis, this.duration);
  final int startMillis;
  final int? duration;
}

@immutable
class _ClimateRow {
  const _ClimateRow(
    this.heatIndex,
    this.pm25,
    this.aqiCategory,
    this.sunshineHours,
    this.seasonIndex,
    this.humidityPercent,
  );
  final double heatIndex;
  final double pm25;
  final int aqiCategory;
  final double sunshineHours;
  final int seasonIndex;
  final double? humidityPercent;
}

@immutable
class _PredictionPayload {
  const _PredictionPayload({
    required this.history,
    required this.dateMillis,
    required this.climate,
  });
  final List<_HistoryRow> history;
  final int dateMillis;
  final _ClimateRow climate;
}

@immutable
class _EngineRow {
  const _EngineRow(
    this.engineName,
    this.predictedDateMillis,
    this.predictedLength,
    this.confidence,
    this.windowDays,
    this.observedStart,
  );
  final String engineName;
  final int predictedDateMillis;
  final double predictedLength;
  final double confidence;
  final int windowDays;
  final bool observedStart;
}

@immutable
class _PhaseRow {
  const _PhaseRow(
    this.phaseIndex,
    this.phaseDay,
    this.cycleDay,
    this.ovulationDay,
    this.fertileStartMillis,
    this.fertileEndMillis,
    this.isFertile,
    this.lutealSubphaseIndex,
    this.daysUntilPeriod,
    this.daysUntilOvulation,
  );
  final int phaseIndex;
  final int? phaseDay;
  final int cycleDay;
  final int ovulationDay;
  final int fertileStartMillis;
  final int fertileEndMillis;
  final bool? isFertile;
  final int? lutealSubphaseIndex;
  final int daysUntilPeriod;
  final int daysUntilOvulation;
}

@immutable
class _ModifierRow {
  const _ModifierRow(this.name, this.value);
  final String name;
  final double value;
}

@immutable
class _SeverityRow {
  const _SeverityRow(
    this.severityScore,
    this.baseSeverity,
    this.modifier,
    this.hydrationMultiplier,
    this.modifiersApplied,
  );
  final double severityScore;
  final double baseSeverity;
  final double modifier;
  final double hydrationMultiplier;
  final List<_ModifierRow> modifiersApplied;
}

@immutable
class _CardRow {
  const _CardRow(this.title, this.body);
  final String title;
  final String body;
}

@immutable
class _ActionRow {
  const _ActionRow(
    this.conversationScore,
    this.romanceScore,
    this.foodSuggestions,
    this.cards,
  );
  final int conversationScore;
  final int romanceScore;
  final List<String> foodSuggestions;
  final List<_CardRow> cards;
}

@immutable
class _PredictionSnapshot {
  const _PredictionSnapshot({
    required this.predictedDateMillis,
    required this.cycleLength,
    required this.confidence,
    required this.windowDays,
    required this.isObserved,
    required this.engines,
    this.phase,
    this.severity,
    this.action,
    this.reason,
  });
  final int predictedDateMillis;
  final int cycleLength;
  final double confidence;
  final int windowDays;
  final bool isObserved;
  final List<_EngineRow> engines;
  final _PhaseRow? phase;
  final _SeverityRow? severity;
  final _ActionRow? action;
  final String? reason;
}

/// Runs the whole CPU side of a prediction off the UI thread. `compute()`
/// serializes [_PredictionPayload] into a fresh isolate, so nothing here may
/// capture the main isolate's state: the engines and classifiers are built
/// from the payload alone.
_PredictionSnapshot? _computePrediction(_PredictionPayload payload) {
  try {
    final history = payload.history
        .map((row) => core.CycleRecord(
              startDate:
                  DateTime.fromMillisecondsSinceEpoch(row.startMillis, isUtc: true),
              periodDuration: row.duration,
            ))
        .toList(growable: false);
    if (history.isEmpty) return null;
    // The payload carries calendar days in the engine's representation (UTC
    // midnight of the day each value means), not instants. Reconstructing with
    // `isUtc: true` hands the engine back exactly the day fields that were
    // packed at the boundary, in every zone.
    final date =
        DateTime.fromMillisecondsSinceEpoch(payload.dateMillis, isUtc: true);

    final conditions = core.EnvironmentConditions(
      heatIndex: payload.climate.heatIndex,
      pm25: payload.climate.pm25,
      aqiCategory: payload.climate.aqiCategory,
      sunshineHours: payload.climate.sunshineHours,
      season: core.Season.values[payload.climate.seasonIndex],
      hydrationLevel: 2,
      humidityPercent: payload.climate.humidityPercent,
    );

    return _computeSnapshot(history, date, conditions, core.ElaraFusion());
  } catch (_) {
    return null;
  }
}

/// The CPU core: ensemble forecast, phase classification, severity and action
/// rules. Shared by the `compute()` isolate and the injected-fusion path so
/// both produce identical snapshots. [fusion] is built inside the isolate
/// from the payload, or passed in when a custom fusion is injected for tests.
_PredictionSnapshot? _computeSnapshot(
  List<core.CycleRecord> history,
  DateTime date,
  core.EnvironmentConditions conditions,
  core.ElaraFusion fusion,
) {
  try {
    final prediction = fusion.predict(history);
    if (prediction == null) return null;

    final severity = core.SeverityModifier().calculate(conditions);
    final classification = _classifyInIsolate(
      history: history,
      cycleLength: prediction.cycleLength,
      date: date,
    );
    final phase = classification.phase;
    final reason = classification.reason;

    core.ActionResult? action;
    if (phase != null) {
      action = core.ActionEngine().recommend(phase: phase, severity: severity);
    }

    return _PredictionSnapshot(
      predictedDateMillis: prediction.predictedDate.millisecondsSinceEpoch,
      cycleLength: prediction.cycleLength,
      confidence: prediction.confidence,
      windowDays: prediction.windowDays,
      isObserved: prediction.isObserved,
      engines: prediction.contributingEngines
          .map((engine) => _EngineRow(
                engine.engineName,
                engine.predictedDate.millisecondsSinceEpoch,
                engine.predictedLength,
                engine.confidence,
                engine.windowDays,
                engine.observedStart,
              ))
          .toList(growable: false),
      phase: phase == null
          ? null
          : _PhaseRow(
              phase.phase.index,
              phase.phaseDay,
              phase.cycleDay,
              phase.ovulationDay,
              phase.fertileWindow.start.millisecondsSinceEpoch,
              phase.fertileWindow.end.millisecondsSinceEpoch,
              phase.isFertile,
              phase.lutealSubphase?.index,
              phase.daysUntilPeriod,
              phase.daysUntilOvulation,
            ),
      severity: _SeverityRow(
        severity.severityScore,
        severity.baseSeverity,
        severity.modifier,
        severity.hydrationMultiplier,
        severity.modifiersApplied
            .entries
            .map((entry) => _ModifierRow(entry.key, entry.value))
            .toList(growable: false),
      ),
      action: action == null
          ? null
          : _ActionRow(
              action.conversationScore,
              action.romanceScore,
              action.foodSuggestions,
              action.cards
                  .map((card) => _CardRow(card.title, card.body))
                  .toList(growable: false),
            ),
      reason: reason,
    );
  } catch (_) {
    return null;
  }
}

({core.PhaseResult? phase, String? reason}) _classifyInIsolate({
  required List<core.CycleRecord> history,
  required int cycleLength,
  required DateTime date,
}) {
  if (cycleLength < PredictionService.minimumClassifiableCycleLength) {
    return (
      phase: null,
      reason: 'The estimated cycle is shorter than '
          '${PredictionService.minimumClassifiableCycleLength} days, so no '
          'phase can be assigned.',
    );
  }
  final duration = history.last.periodDuration;
  if (duration != null && duration > cycleLength) {
    return (
      phase: null,
      reason: 'The recorded period is longer than the estimated cycle, '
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

class PredictionService {
  PredictionService({
    DatabaseHelper? database,
    ClimateService? climateService,
    core.ElaraFusion? fusion,
    DateTime Function()? clock,
  })  : _database = database ?? DatabaseHelper.instance,
       _climateService = climateService ?? ClimateService(),
       _fusion = fusion,
       _clock = clock ?? DateTime.now;
  final DatabaseHelper _database;
  final ClimateService _climateService;

  /// A custom fusion can only run on the isolate that injected it, so when
  /// one is supplied (tests) the CPU core runs on the main isolate. In
  /// production `_fusion` is null and [predict] uses `compute()`.
  final core.ElaraFusion? _fusion;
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
    // "Which day is it?", asked of the reader's own wall clock and answered in
    // the engine's date representation (UTC midnight of that day). This is the
    // only "today" the engine may see. An instant is not a day: at 02:00 in
    // Asia/Dhaka `now.millisecondsSinceEpoch` still carries *yesterday's* UTC
    // date, and the classifier — which reads the UTC fields, as `calendarDate`
    // does — concluded the classification date preceded the period start and
    // returned no phase at all until the offset hour. The same instant also
    // drifts a day the other way in negative-offset zones after their evening
    // offset hour. Both isolate and non-isolate paths now classify the same
    // calendar day in every zone.
    final today = utcCalendarDay(now);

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
    final environment = await _climateService.getTodayClimate(date: now);
    final conditions = environment.toEnvironmentConditions();

    // The ensemble forecast, phase classification, severity and action
    // rules are pure CPU. In production they run through `compute()` on a
    // background isolate so a refresh never eats frame time. A custom fusion
    // (tests) can't cross the isolate boundary, so it runs the same core on
    // the main isolate.
    // `CycleRecord` has already normalized each start to the engine's
    // calendar representation, so the millis below are day values, and the
    // isolate rebuilds them as such. [today] is the reader's local calendar
    // day in the same representation.
    _HistoryRow toRow(core.CycleRecord record) => _HistoryRow(
          record.startDate.millisecondsSinceEpoch,
          record.periodDuration,
        );
    _PredictionSnapshot? snapshot;
    if (_fusion == null) {
      final payload = _PredictionPayload(
        history: history.map(toRow).toList(growable: false),
        dateMillis: today.millisecondsSinceEpoch,
        climate: _ClimateRow(
          conditions.heatIndex,
          conditions.pm25,
          conditions.aqiCategory,
          conditions.sunshineHours,
          core.Season.values.indexOf(conditions.season),
          conditions.humidityPercent,
        ),
      );
      snapshot = await compute(_computePrediction, payload);
    } else {
      snapshot = _computeSnapshot(history, today, conditions, _fusion);
    }
    if (snapshot == null) return null;
    return _fromSnapshot(snapshot, environment, now);
  }

  ElaraResult _fromSnapshot(
    _PredictionSnapshot snapshot,
    ClimateSnapshot environment,
    DateTime now,
  ) {
    final prediction = core.PredictionResult(
      predictedDate: DateTime.fromMillisecondsSinceEpoch(
        snapshot.predictedDateMillis,
        isUtc: true,
      ),
      cycleLength: snapshot.cycleLength,
      confidence: snapshot.confidence,
      windowDays: snapshot.windowDays,
      contributingEngines: snapshot.engines
          .map((engine) => core.EngineOutput(
                engineName: engine.engineName,
                predictedDate: DateTime.fromMillisecondsSinceEpoch(
                  engine.predictedDateMillis,
                  isUtc: true,
                ),
                predictedLength: engine.predictedLength,
                confidence: engine.confidence,
                windowDays: engine.windowDays,
                observedStart: engine.observedStart,
              ))
          .toList(growable: false),
      isObserved: snapshot.isObserved,
    );

    final phase = snapshot.phase == null
        ? null
        : core.PhaseResult(
            phase: core.CyclePhase.values[snapshot.phase!.phaseIndex],
            phaseDay: snapshot.phase!.phaseDay,
            cycleDay: snapshot.phase!.cycleDay,
            ovulationDay: snapshot.phase!.ovulationDay,
            fertileWindow: core.DateRange(
              DateTime.fromMillisecondsSinceEpoch(
                snapshot.phase!.fertileStartMillis,
                isUtc: true,
              ),
              DateTime.fromMillisecondsSinceEpoch(
                snapshot.phase!.fertileEndMillis,
                isUtc: true,
              ),
            ),
            isFertile: snapshot.phase!.isFertile,
            lutealSubphase: snapshot.phase!.lutealSubphaseIndex == null
                ? null
                : core.LutealSubphase.values[
                    snapshot.phase!.lutealSubphaseIndex!],
            daysUntilPeriod: snapshot.phase!.daysUntilPeriod,
            daysUntilOvulation: snapshot.phase!.daysUntilOvulation,
          );

    final severity = snapshot.severity == null
        ? null
        : core.SeverityResult(
            severityScore: snapshot.severity!.severityScore,
            baseSeverity: snapshot.severity!.baseSeverity,
            modifier: snapshot.severity!.modifier,
            hydrationMultiplier: snapshot.severity!.hydrationMultiplier,
            modifiersApplied: snapshot.severity!.modifiersApplied.fold<
                Map<String, double>>(
                {},
                (map, row) => map..[row.name] = row.value,
              ),
          );

    final action = snapshot.action == null
        ? null
        : core.ActionResult(
            conversationScore: snapshot.action!.conversationScore,
            romanceScore: snapshot.action!.romanceScore,
            foodSuggestions: snapshot.action!.foodSuggestions,
            cards: snapshot.action!.cards
                .map((card) => core.ActionCard(title: card.title, body: card.body))
                .toList(growable: false),
          );

    return ElaraResult(
      prediction: prediction,
      environment: environment,
      generatedAt: now,
      phase: phase,
      severity: severity,
      action: action,
      unavailableReason: snapshot.reason,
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

  void dispose() => _climateService.dispose();
}
