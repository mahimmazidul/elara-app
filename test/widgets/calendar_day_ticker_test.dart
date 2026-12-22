import 'package:elara_app/widgets/calendar_day_ticker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('checks each minute and cancels when disposed', (tester) async {
    var checks = 0;

    await tester.pumpWidget(
      CalendarDayTicker(
        onCalendarDayChanged: () => checks++,
        child: const SizedBox.shrink(),
      ),
    );
    expect(checks, 0);

    await tester.pump(const Duration(minutes: 1));
    expect(checks, 1);
    await tester.pump(const Duration(minutes: 2));
    expect(checks, 3);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(minutes: 2));
    expect(checks, 3, reason: 'a disposed shell must not keep checking');
    expect(tester.takeException(), isNull);
  });
}
