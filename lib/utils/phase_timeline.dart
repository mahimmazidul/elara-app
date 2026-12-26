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

/// The luteal length the prediction engine itself models.
///
/// `PhaseClassifier` in elara_core sets `ovulation = cycleLength - 14`, so the
/// estimated period always lands fourteen days after the modelled ovulation.
/// This constant is not a second opinion on her cycle - it is a restatement of
/// what this app already assumed when it drew the estimate, and the bound below
/// is derived from it rather than picked.
const int modelledLutealDays = 14;

/// The top of the normal luteal range.
///
/// Unlike the follicular phase, the luteal phase barely varies month to month;
/// it is the fixed half of the cycle. The sources agree on the range: ASRM's
/// committee opinion on luteal phase deficiency gives "relatively fixed at
/// 12-14 days but may range from 11-17", Cleveland Clinic gives 12-14 typical
/// and 10-17 normal with anything past 17 worth a provider, and several fertility
/// references treat sixteen days without bleeding as the point to take a
/// pregnancy test. Sixteen is the conservative number inside all of them.
const int maxNormalLutealDays = 16;

/// How far past the estimate a cycle may run before the app stops calling it
/// luteal. Two days - because the estimate already sits at the top of the
/// typical range, so a cycle three days late is a cycle seventeen days past its
/// modelled ovulation, and no ordinary corpus luteum has lasted that long.
const int latePhaseGraceDays = maxNormalLutealDays - modelledLutealDays;

/// True while the cycle is at or past its estimate but still short enough for an
/// ordinary luteal phase to explain it.
///
/// The due day counts: the engine returns `unknown` from the day a cycle passes
/// its predicted length, which used to print "Not classified" above "Due today".
///
/// Only meaningful when [attestedAbsent] is false. See [isPeriodLate].
bool isLateWithinGrace(int daysUntilNextPeriod) =>
    daysUntilNextPeriod <= 0 && daysUntilNextPeriod >= -latePhaseGraceDays;

/// True when the app should say "Period late".
///
/// [attestedAbsent] is her own answer to "Has her period started?" - still
/// current for the estimate on screen, which is what `SettingsProvider
/// .periodAbsentAsOf` guarantees by tying it to that estimate's date.
///
/// The grace window exists because the app is *guessing*. It knows the luteal
/// phase runs 11-17 days and its own estimate already sits at 14 days past
/// ovulation, so one or two extra days are ordinary and calling them late would
/// be the app overreaching on a model. She has removed the guess. Once she has
/// said there is no blood, the wait is an observation rather than an inference,
/// and an observation from the person whose body it is outranks a population
/// range: from the day after the estimate, it is late.
///
/// The due day itself stays unlate either way. A period that is due today and has
/// not started this morning is normal, and `isLateWithinGrace` needs it to return
/// a phase word there so the page does not print the engine's "Not classified".
///
/// With no answer the constant is all the app has, and it is used unchanged.
bool isPeriodLate({
  required int daysUntilNextPeriod,
  bool attestedAbsent = false,
}) => attestedAbsent
    ? daysUntilNextPeriod < 0
    : daysUntilNextPeriod < -latePhaseGraceDays;

/// The cycle count in the words the app prints: `12 of 29` while the cycle is
/// inside its predicted length, and a bare `30` once it has run past it.
///
/// The engine never stopped counting. `phase_classifier.dart` sets
/// `cycleDay: day` from `elapsed + 1`, and on the day past the predicted length
/// it marks the *phase* unknown while keeping the count, on the stated ground
/// that it must "not silently wrap into a new cycle when no period was
/// recorded". So on the day after a 29-day estimate the app knows it is day 30.
///
/// The hero was flattening that to the denominator: the count was clamped into
/// the length it had just outgrown, so the card read "Day 29 of 29" under
/// "PERIOD IS 1 day late" - two lines on one card disagreeing about the same
/// day. The calendar's day panel had the mirror image of the same bug, "day 30
/// of 29", where the clamp was missing instead.
///
/// The denominator is dropped rather than exceeded, because "of N" is a claim
/// that the cycle ends at N. Past N it is the estimate that ran out, not the
/// count, and the estimate already has its own line on the hero. Two places
/// printed the honest form all along and are left alone: `PhaseChip` draws
/// "Day 30", and the reminders write "Luteal · Day 30".
String cycleCountPhrase({required int cycleDay, int? cycleLength}) {
  if (cycleLength == null || cycleLength <= 0) return '$cycleDay';
  // Past the estimate: the count stands, the promise about its end does not.
  if (cycleDay > cycleLength) return '$cycleDay';
  return '$cycleDay of $cycleLength';
}

/// The key for that state. A state, not a phase - which is why it has no colour
/// of its own and why `ElaraTheme.isCyclePhase` leaves it out.
const String latePeriodPhaseKey = 'late';

/// What the hero calls the phase she is in.
///
/// The rule used to be `daysUntilNextPeriod <= 0`, applied with no limit. That
/// is still true sixty days later, so every date far enough in the past read
/// "Luteal" and the phase on screen never moved - the report was "whatever date
/// I put, it counts in date but today page always luteal".
///
/// The replacement bound comes from physiology, and it is tighter than the
/// original reasoning assumed. The old comment argued that "the luteal phase is
/// still running; it is the forecast that ran out". For a few days that is true.
/// Past them it is backwards: because the luteal phase is the fixed half of the
/// cycle, a period that does not arrive usually means ovulation was late or did
/// not happen at all, which puts the extra days in the *follicular* phase.
/// Calling that luteal points at the wrong half of the cycle - the half where a
/// fertile window may still be open, which is exactly where this app's advice
/// about contraception could go wrong. So the app keeps the luteal word while a
/// corpus luteum could still explain the wait, and after that says the one thing
/// it knows and drops the claim.
///
/// Neither state prints the engine's word. The report that started this - ten
/// days late reading "Not classified · Day 29 of 29" - stays fixed.
/// A cycle that is on time is left exactly as the engine classified it.
String heroPhaseLabel({
  required int daysUntilNextPeriod,
  required String engineLabel,
  bool attestedAbsent = false,
}) {
  if (isPeriodLate(
    daysUntilNextPeriod: daysUntilNextPeriod,
    attestedAbsent: attestedAbsent,
  )) {
    return 'Period late';
  }
  if (isLateWithinGrace(daysUntilNextPeriod)) return 'Luteal';
  return engineLabel;
}

/// The phase key for the page - the same answer for the hero colour, the Today
/// sections and the topic selection, so a card cannot be tinted for one phase
/// while the guidance below it is chosen for another.
String heroPhaseKey({
  required int daysUntilNextPeriod,
  required String engineKey,
  bool attestedAbsent = false,
}) {
  if (isPeriodLate(
    daysUntilNextPeriod: daysUntilNextPeriod,
    attestedAbsent: attestedAbsent,
  )) {
    return latePeriodPhaseKey;
  }
  if (isLateWithinGrace(daysUntilNextPeriod)) return 'luteal';
  return engineKey;
}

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
