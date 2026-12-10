import 'package:elara_app/data/partner_phases.dart';
import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Ways to avoid" - the row that was described in the plan for weeks and not
/// written until now. It is below the fold in the CI captures, so it is pinned
/// here instead of by eye.
void main() {
  Future<void> pump(
    WidgetTester tester,
    String phase, {
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(ElaraSpacing.xl),
              child: ProtoAvoid(phaseKey: phase),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('every phase has a skip list to draw from', () {
    for (final phase in partnerPhases) {
      final items = partnerAvoidFor(phase.phaseKey);
      expect(items, isNotEmpty, reason: '${phase.phaseKey} has no avoid items');
      // Two, so the row always shows a peek rather than a lone card.
      expect(items.length, greaterThan(1), reason: '${phase.phaseKey} has one');
      for (final item in items) {
        expect(item.title.trim(), isNotEmpty);
      }
    }
  });

  testWidgets('renders the heading and the phase items', (tester) async {
    await pump(tester, 'menstrual');
    expect(find.text('Ways to avoid'), findsOneWidget);
    expect(find.text('Avoid'), findsWidgets);
    final first = partnerAvoidFor('menstrual').first;
    expect(find.text(first.title), findsOneWidget);
  });

  testWidgets('renders nothing for an unknown phase', (tester) async {
    await pump(tester, 'not-a-phase');
    expect(find.text('Ways to avoid'), findsNothing);
  });

  for (final width in <double>[320, 393, 800]) {
    testWidgets('lays out at ${width.toInt()}dp', (tester) async {
      await pump(tester, 'luteal', width: width);
      expect(tester.takeException(), isNull);
    });
  }
}
