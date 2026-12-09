import 'package:flutter_test/flutter_test.dart';
import 'package:elara_app/data/date_keys.dart';

/// `entryOn` is what every Remove / Move button uses to find the period start
/// for a tapped day. It matched with `DateTime.==`, which compares microseconds:
/// a start stored with any time component at all is a different instant from
/// the midnight the calendar hands it, so the lookup returned null. Every
/// caller then did `if (entry == null) return;` and the button did nothing -
/// "dialog closes, period stays".
void main() {
  group('date-key lookups ignore the time of day', () {
    test('a start carrying a time matches the same calendar day', () {
      // 2 December 2026 at 18:04, as a start could arrive from a restored
      // export or an older row, against the midnight the calendar passes in.
      final stored = DateTime(2026, 12, 2, 18, 4, 31);
      final tapped = DateTime(2026, 12, 2);

      // The old comparison, kept here as the documented failure.
      expect(
        stored == tapped,
        isFalse,
        reason: 'DateTime.== compares the instant, not the day',
      );

      // What the lookup must do instead.
      expect(isSameDay(stored, tapped), isTrue);
      expect(dateOnly(stored) == dateOnly(tapped), isTrue);
    });

    test('different days still do not match', () {
      expect(
        isSameDay(DateTime(2026, 12, 2, 23, 59), DateTime(2026, 12, 3)),
        isFalse,
      );
    });

    test('a UTC instant is compared as the local calendar day', () {
      // parseDateKey and dateOnly both go through toLocal(), so a start saved
      // from a UTC timestamp lands on the day the user saw.
      final fromUtc = DateTime.utc(2026, 12, 2, 20, 0);
      expect(
        isSameDay(fromUtc, DateTime(fromUtc.toLocal().year, fromUtc.toLocal().month, fromUtc.toLocal().day)),
        isTrue,
      );
    });
  });
}
