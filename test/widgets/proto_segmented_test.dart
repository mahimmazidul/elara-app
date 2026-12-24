import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/prototype_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpSegmented(
    WidgetTester tester, {
    required String value,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: Center(
          child: SizedBox(
            width: 304,
            child: ProtoSegmented<String>(
              options: const [
                (value: 'one', label: 'One', icon: null),
                (value: 'two', label: 'Two', icon: null),
                (value: 'three', label: 'Three', icon: null),
              ],
              value: value,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('the pill uses the option count and the inner width', (
    tester,
  ) async {
    await pumpSegmented(tester, value: 'two');

    final pillFinder = find
        .descendant(
          of: find.byType(ProtoSegmented<String>),
          matching: find.byType(AnimatedContainer),
        )
        .first;
    final pill = tester.widget<AnimatedContainer>(pillFinder);
    final segmentWidth = (304 - 8) / 3;
    // `AnimatedContainer` keeps the geometry in `constraints` (it has no
    // `width` getter), and `Container(width:)` makes those constraints tight,
    // so maxWidth is the pill width. The rendered box cannot be used: `margin`
    // is applied as outer padding, so `getSize` reports pill + margin - twice
    // the segment width at index 1.
    expect(pill.constraints?.maxWidth, closeTo(segmentWidth, 0.001));
    expect(pill.margin, EdgeInsets.only(left: segmentWidth));
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unmatched value does not paint a selected pill', (
    tester,
  ) async {
    await pumpSegmented(tester, value: 'missing');

    expect(
      find.descendant(
        of: find.byType(ProtoSegmented<String>),
        matching: find.byType(AnimatedContainer),
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });
}
