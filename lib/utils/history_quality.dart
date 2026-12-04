import 'dart:math' as math;
import '../data/date_keys.dart';

enum HistoryNoteKind { spread, recordingGap }

class HistoryNote {
  const HistoryNote(this.kind, this.message);
  final HistoryNoteKind kind;
  final String message;
}

class HistoryQuality {
  const HistoryQuality._();

  static const int minimumIntervalsForSpread = 3;

  static const int wideWindowDays = 8;

  static const double gapRatio = 2.0;

  static List<HistoryNote> notesFor({
    required List<DateTime> starts,
    required int windowDays,
  }) {
    final notes = <HistoryNote>[];
    final intervals = <int>[];
    for (var i = 1; i < starts.length; i++) {
      final length = daysBetween(dateOnly(starts[i - 1]), dateOnly(starts[i]));
      if (length > 0) intervals.add(length);
    }
    if (intervals.length >= minimumIntervalsForSpread &&
        windowDays >= wideWindowDays) {
      final median = _median(intervals);
      notes.add(
        HistoryNote(
          HistoryNoteKind.spread,
          'Her recorded intervals vary around $median days, so Elara is giving a '
          'range rather than a day. That range is the estimate.',
        ),
      );
    }
    if (intervals.length >= 2) {
      final latest = intervals.last;
      final median = _median(intervals);
      if (median > 0 && latest >= median * gapRatio && latest >= 30) {
        notes.add(
          HistoryNote(
            HistoryNoteKind.recordingGap,
            'The last gap was $latest days, about twice her usual $median. A '
            'period may not have been recorded, or her pattern may have changed. '
            'Check the dates before relying on this estimate.',
          ),
        );
      }
    }
    return notes;
  }

  static int _median(List<int> values) {
    final sorted = [...values]..sort();
    final middle = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[middle];
    return ((sorted[middle - 1] + sorted[middle]) / 2).round();
  }
}

int medianInterval(List<int> intervals) {
  if (intervals.isEmpty) return 0;
  final sorted = [...intervals]..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : ((sorted[middle - 1] + sorted[middle]) / 2).round();
}

int gapThresholdFor(int medianDays) =>
    math.max(30, (medianDays * HistoryQuality.gapRatio).round());
