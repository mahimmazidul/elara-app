import 'package:elara_app/data/date_keys.dart';
import 'package:flutter_test/flutter_test.dart';

/// The calendar helpers, held to one rule: a count of days is a count of
/// calendar days, in every zone, on every kind of day.
///
/// Two failures are being locked out here. `daysBetween` used to floor
/// elapsed hours between two local midnights, so the day containing a
/// daylight-saving change — 23 or 25 hours long — counted as zero or two; in
/// `America/New_York`, 8 March → 9 March returned **0**. And "which day is
/// it?" used to be answered from an instant's UTC fields at the engine
/// boundary, so between midnight and the UTC offset hour (02:00 in
/// Asia/Dhaka) the engine classified yesterday. Asia/Dhaka has no DST and
/// never saw the first; UTC CI never saw either. The numbers below must hold
/// in `TZ=UTC`, `TZ=Asia/Dhaka` and `TZ=America/New_York` alike — CI runs
/// this file in all three.
void main() {
  group('daysBetween counts calendar days, not elapsed hours', () {
    test('the day after is one day, however long that day was', () {
      // Around a spring-forward the gap is 23 hours. On a fall-back day it is
      // 25. The calendar counts 1 in both cases.
      expect(
        daysBetween(DateTime(2026, 3, 8), DateTime(2026, 3, 9)),
        1,
        reason: 'a 23-hour day is still one calendar day',
      );
      expect(
        daysBetween(DateTime(2026, 11, 1), DateTime(2026, 11, 2)),
        1,
        reason: 'a 25-hour day is still one calendar day',
      );
    });

    test('same day is zero', () {
      expect(
        daysBetween(DateTime(2026, 4, 10, 2), DateTime(2026, 4, 10, 21)),
        0,
      );
    });

    test('counts across months, years and leap days', () {
      expect(daysBetween(DateTime(2026, 2, 28), DateTime(2026, 3, 1)), 1);
      expect(daysBetween(DateTime(2028, 2, 28), DateTime(2028, 3, 1)), 2,
          reason: '2028 is a leap year');
      expect(daysBetween(DateTime(2026, 12, 30), DateTime(2027, 1, 2)), 3);
    });

    test('runs backwards as a negative count', () {
      expect(daysBetween(DateTime(2026, 4, 10), DateTime(2026, 4, 8)), -2);
    });

    test('ignores the time of day on both ends', () {
      expect(
        daysBetween(DateTime(2026, 4, 10, 23, 55), DateTime(2026, 4, 12, 0, 5)),
        2,
      );
    });
  });

  group('utcCalendarDay answers "which day is it?" on the wall clock', () {
    test('an early-morning instant keeps its own calendar day', () {
      // 02:00 local is still *yesterday* in UTC for every zone east of
      // Greenwich. The answer must be the day the reader is living in.
      final day = utcCalendarDay(DateTime(2026, 4, 10, 2, 0));
      expect(day.isUtc, isTrue);
      expect(day.hour, 0);
      expect(day.year, 2026);
      expect(day.month, 4);
      expect(day.day, 10);
    });

    test('an evening instant also keeps its own calendar day', () {
      // 21:00 local is already *tomorrow* in UTC for every zone west of
      // Greenwich. Same rule, other direction.
      final day = utcCalendarDay(DateTime(2026, 4, 10, 21, 0));
      expect((day.year, day.month, day.day), (2026, 4, 10));
    });

    test('survives the isolate round trip the prediction payload makes', () {
      // The payload crosses `compute()` as milliseconds; what comes back must
      // carry the same day fields, whatever the zone.
      final original = DateTime(2026, 4, 10, 2, 0);
      final millis = utcCalendarDay(original).millisecondsSinceEpoch;
      final rebuilt = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
      expect((rebuilt.year, rebuilt.month, rebuilt.day), (2026, 4, 10));
    });
  });

  group('dateKey and dateOnly read instants as the reader saw them', () {
    test('an instant maps to its local calendar day', () {
      expect(dateKey(DateTime(2026, 4, 10, 21, 30)), '2026-04-10');
      expect(dateOnly(DateTime(2026, 4, 10, 21, 30)), DateTime(2026, 4, 10));
    });

    test('a UTC timestamp from a restored export lands on the local day', () {
      // The day the reader saw when the row was written, not the day the
      // timestamp's UTC fields name — and never the instant itself.
      final fromUtc = DateTime.utc(2026, 12, 2, 20, 0);
      final local = fromUtc.toLocal();
      expect(
        dateOnly(fromUtc),
        DateTime(local.year, local.month, local.day),
        reason: 'the reader’s zone decides which day an instant belongs to',
      );
      expect(dateOnly(fromUtc).hour, 0);
      expect(isSameDay(fromUtc, local), isTrue);
    });

    test('parseDateKey and dateKey round-trip', () {
      expect(dateKey(parseDateKey('2026-04-10')), '2026-04-10');
    });
  });
}
