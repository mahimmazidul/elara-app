import 'package:elara_app/data/date_keys.dart';
import 'package:elara_app/services/notification_router.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(NotificationRouter.reset);
  tearDown(NotificationRouter.reset);

  test('briefing, PMS, ovulation and climate open Today on their payload day', () {
    for (final type in ['briefing', 'pms', 'ovulation', 'climate']) {
      final request = NotificationRouter.parse('$type:2026-12-21');
      expect(request?.destination, NotificationDestination.today, reason: type);
      expect(request?.date, DateTime(2026, 12, 21), reason: type);
    }
  });

  test('period start opens Calendar on the predicted start date', () {
    final request = NotificationRouter.parse('period:2027-01-04');
    expect(request?.destination, NotificationDestination.calendar);
    expect(request?.date, DateTime(2027, 1, 4));
  });

  test('unknown, malformed and impossible payloads are ignored', () {
    for (final payload in [
      null,
      '',
      'unknown:2026-12-21',
      'period',
      'period:not-a-date',
      'period:2026-02-30',
      'period:2026-12-21T10:00:00',
    ]) {
      expect(NotificationRouter.parse(payload), isNull, reason: '$payload');
    }
  });

  test('a delivered request is consumed only once', () {
    NotificationRouter.handlePayload('period:${dateKey(DateTime(2026, 12, 21))}');
    expect(NotificationRouter.request.value?.destination,
        NotificationDestination.calendar);
    expect(NotificationRouter.consume()?.date, DateTime(2026, 12, 21));
    expect(NotificationRouter.request.value, isNull);
    expect(NotificationRouter.consume(), isNull);
  });
}
