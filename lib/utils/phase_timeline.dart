import 'package:elara_core/elara_core.dart' as core;
import '../data/date_keys.dart';
import '../models/elara_result.dart';

String? phaseKeyOfResult(ElaraResult? result) {
  final phase = result?.phase;
  return phase == null ? null : phaseKeyOf(phase.phase);
}

String phaseKeyOf(core.CyclePhase phase) {
  switch (phase) {
    case core.CyclePhase.menstrual:
      return 'menstrual';
    case core.CyclePhase.follicular:
      return 'follicular';
    case core.CyclePhase.ovulatory:
      return 'ovulatory';
    case core.CyclePhase.lutealEarly:
    case core.CyclePhase.lutealLate:
      return 'luteal';
    case core.CyclePhase.unknown:
      return 'unknown';
  }
}

String phaseLabelOf(core.CyclePhase phase) {
  switch (phase) {
    case core.CyclePhase.menstrual:
      return 'Menstrual';
    case core.CyclePhase.follicular:
      return 'Follicular';
    case core.CyclePhase.ovulatory:
      return 'Ovulatory';
    case core.CyclePhase.lutealEarly:
      return 'Luteal (early)';
    case core.CyclePhase.lutealLate:
      return 'Luteal (late)';
    case core.CyclePhase.unknown:
      return 'Not classified';
  }
}

/// The label for an app-level phase *key* (the string vocabulary used by the
/// theme: 'menstrual', 'follicular', 'ovulatory', 'luteal', 'unknown'), which
/// is broader than `core.CyclePhase` — 'luteal' covers both luteal subphases.
String phaseLabelForKey(String? key) {
  switch (key) {
    case 'menstrual':
      return 'Menstrual';
    case 'follicular':
      return 'Follicular';
    case 'ovulatory':
      return 'Ovulatory';
    case 'luteal':
      return 'Luteal';
    default:
      return 'Not classified';
  }
}

/// What the hero calls the phase she is in.
///
/// `core` classifies a cycle that has run past its predicted length as
/// `CyclePhase.unknown`, and the label for that is "Not classified" - which was
/// being printed as the *phase name*. Ten days late then read
/// "Not classified · Day 29 of 29": the app saying it has no idea, when what it
/// knows is exact and ordinary. The luteal phase is still running; it is the
/// forecast that ran out, not the knowledge.
///
/// So a late cycle keeps the luteal name and the luteal colour, and only the
/// count changes ("10 days late"). A cycle that is on time is left exactly as
/// the engine classified it - this override is for lateness only.
/// [cycleRanOut] is true on the day the estimate lands *and* after it: the
/// engine cannot classify a cycle at or past its predicted length and returns
/// `unknown`, which is right for an engine and wrong to print at somebody. Both
/// of those days are still the luteal phase - it is the forecast that ran out,
/// not her body.
String heroPhaseLabel({
  required bool cycleRanOut,
  required String engineLabel,
}) => cycleRanOut ? 'Luteal' : engineLabel;

String heroPhaseKey({required bool cycleRanOut, required String engineKey}) =>
    cycleRanOut ? 'luteal' : engineKey;

class PhaseDay {
  const PhaseDay({
    required this.date,
    required this.phase,
    required this.cycleDay,
    required this.cycleIndex,
    required this.isRecorded,
    this.phaseResult,
  });
  final DateTime date;
  final core.CyclePhase phase;
  final int cycleDay;

  final int cycleIndex;

  final bool isRecorded;

  final core.PhaseResult? phaseResult;
  String get key => phaseKeyOf(phase);
  String get label => phaseLabelOf(phase);
}

class PhaseTimeline {
  PhaseTimeline({
    required DateTime lastPeriodStart,
    required this.cycleLength,
    this.periodDuration,
    this.today,
    List<DateTime> knownStarts = const [],
  }) : lastPeriodStart = dateOnly(lastPeriodStart),
       knownStarts = [for (final s in knownStarts) dateOnly(s)]..sort();
  final DateTime lastPeriodStart;
  final int cycleLength;
  final int? periodDuration;

  /// Every recorded period start, oldest first.
  ///
  /// The timeline used to be anchored to one date - the last recorded start -
  /// and anything before it was outside its reach, so stepping the calendar
  /// back a month turned the whole grid into "Not classified": cells that had a
  /// real recorded period in them, days that had been observed and stored,
  /// rendered as if the app knew nothing about them. That was the report.
  ///
  /// With the starts in hand, a day is placed in the cycle that was actually
  /// running when it happened, and only a day before the very first recorded
  /// start is genuinely unknown - which is the truth, and is what a gap before
  /// the first period the app ever saw should look like.
  final List<DateTime> knownStarts;

  final DateTime? today;

  static const int minimumClassifiableCycleLength = 15;
  bool get canClassify => cycleLength >= minimumClassifiableCycleLength;

  PhaseDay dayFor(DateTime date) {
    final day = dateOnly(date);
    // The start that was actually in force on [day]: the most recent one on or
    // before it. Falling back to the last recorded start keeps the old
    // behaviour for callers that pass no history.
    final anchor = _anchorFor(day);
    if (!canClassify || anchor == null) {
      // Before the first period the app ever recorded. This is the one place
      // where "unknown" is the honest answer: there is nothing to count from.
      return PhaseDay(
        date: day,
        phase: core.CyclePhase.unknown,
        cycleDay: 0,
        cycleIndex: -1,
        isRecorded: false,
        phaseResult: null,
      );
    }
    final offset = daysBetween(anchor, day);
    // A day inside a cycle whose start the app actually recorded is *recorded*,
    // in the sense the calendar means: it is anchored to something that
    // happened, not extrapolated forward from today. Days after the most recent
    // recorded start, and days in a cycle the app inferred, are projections.
    // A day whose cycle began on *any* recorded start is anchored to something
    // that happened. The earlier version compared against the most recent start
    // only, so a period recorded in September was not "recorded" - which is the
    // previous-month report all over again, one layer down.
    final anchoredToRecordedStart = _knownStarts.contains(anchor);
    final cycleIndex = offset ~/ cycleLength;
    // Counted from the start that was in force, not from "the last start,
    // however many cycles ago that is". Those were the same thing while the
    // timeline only ever looked forward; backwards they are not.
    final cycleStart = dateOnly(
      anchor.add(Duration(days: cycleIndex * cycleLength)),
    );

    core.PhaseResult? result;
    try {
      result = core.PhaseClassifier().classify(
        lastPeriod: core.CycleRecord(
          startDate: cycleStart,
          periodDuration: _safeDuration,
        ),
        cycleLength: cycleLength,
        date: day,
      );
    } on ArgumentError {
      result = null;
    }
    // Recorded means "this day's cycle began on a date that is on record", and
    // the day is not still in the future. The old rule used today's date alone
    // as the divider, which labelled days in cycles that were merely
    // extrapolated backwards as recorded - and the old *anchor* rule made the
    // same days "Not classified" instead, which is the report.
    final referenceToday = today == null ? null : dateOnly(today!);
    final isRecorded =
        anchoredToRecordedStart &&
        (referenceToday == null || !day.isAfter(referenceToday));
    return PhaseDay(
      date: day,
      phase: result?.phase ?? core.CyclePhase.unknown,
      cycleDay: result?.cycleDay ?? (offset - cycleIndex * cycleLength) + 1,
      cycleIndex: cycleIndex,
      isRecorded: isRecorded,
      phaseResult: result,
    );
  }

  /// The last recorded start at or before [day], or null when [day] precedes
  /// every start on record.
  ///
  /// Null is meaningful: it is the one case where the app genuinely cannot say
  /// what phase a day was in, and returning anything else here (the day itself,
  /// the anchor) made every historical day look like day 1 of a cycle.
  DateTime? _anchorFor(DateTime day) {
    DateTime? anchor;
    for (final start in _knownStarts) {
      // `knownStarts` is sorted ascending at construction.
      if (start.isAfter(day)) break;
      anchor = start;
    }
    return anchor;
  }

  /// Every start on record, including the timeline's own anchor when no
  /// history was passed.
  List<DateTime> get _knownStarts =>
      knownStarts.isEmpty ? [lastPeriodStart] : knownStarts;

  int? get _safeDuration {
    final duration = periodDuration;
    if (duration == null || duration < 1) return null;

    return duration > cycleLength ? null : duration;
  }

  List<PhaseDay> daysInRange(DateTime from, DateTime to) {
    final start = dateOnly(from);
    final end = dateOnly(to);
    if (end.isBefore(start)) return const [];
    final total = daysBetween(start, end) + 1;
    return List<PhaseDay>.generate(total, (i) {
      return dayFor(start.add(Duration(days: i)));
    });
  }

  List<PhaseDay?> monthGrid(
    DateTime month, {
    int firstWeekday = DateTime.monday,
  }) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

    final leading = (firstOfMonth.weekday - firstWeekday + 7) % 7;
    final cells = <PhaseDay?>[];
    for (var i = 0; i < leading; i++) {
      cells.add(null);
    }
    for (var day = 1; day <= daysInMonth; day++) {
      cells.add(dayFor(DateTime(month.year, month.month, day)));
    }

    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }
}
