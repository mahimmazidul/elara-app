import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/primitives.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two reports from the phone, pinned so they cannot come back.
///
/// 1. "when i swipe see the images, it goes way too much to the left ... one
///    swipe stops at the corner" - `PageScrollPhysics` pages by the viewport,
///    not by the card, so a flick overshot a 72% card.
/// 2. "ways to help ... not readable properly, but ways to avoid is totally
///    okay" - the dashed tone filled with the page colour, so the estimate
///    cards had no surface at all.
void main() {
  /// 1080 physical at 2.75 = 393dp logical, the user's Note 13.
  const logicalWidth = 393.0;

  test('the snap pitch is the card plus the gap, never the viewport', () {
    // One card at 72% plus a 12 gap. A flick of one pitch must land exactly on
    // the next card's left edge, which is what "stops at the corner" means.
    const viewport = logicalWidth;
    final pitch = viewport * kWaysCardRatio + kWaysCardGap;
    expect(pitch, closeTo(294.96, 0.01));
    // Two pitches is two cards along, and the first card is fully gone while
    // the next is flush - not half of each.
    expect(pitch * 2, closeTo(589.92, 0.01));
  });

  /// The snap is a physics, so it can be tested without a widget tree at all -
  /// which is exactly why it was moved there after the notification-based
  /// version silently never fired.
  test('a hard flick moves exactly one card', () {
    const physics = CardSnapPhysics(parent: ClampingScrollPhysics());
    const viewport = logicalWidth;
    final step = viewport * kWaysCardRatio + kWaysCardGap;
    ScrollMetrics metrics(double pixels) => FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: step * 3,
      pixels: pixels,
      viewportDimension: viewport,
      axisDirection: AxisDirection.right,
      devicePixelRatio: 1,
    );

    // From rest at card 0, a leftward flick (negative velocity on this axis is
    // "forward" here) must land a whole step away, not 1.4 steps.
    for (final start in <double>[0, step, step * 2]) {
      final sim = physics.createBallisticSimulation(metrics(start), 900)!;
      final end = sim.x(double.infinity);
      expect(end, closeTo(start + step, 0.5), reason: 'flick from $start');
    }

    // A nudge from 40% into a card settles forward or back to the nearest
    // edge; it must never rest between two cards.
    final nudge = physics.createBallisticSimulation(metrics(step * 0.4), 20)!;
    final nudgeEnd = nudge.x(double.infinity);
    expect(nudgeEnd % step, closeTo(0, 0.5));
  });

  test('the last card cannot park under the right edge', () {
    const physics = CardSnapPhysics(parent: ClampingScrollPhysics());
    const viewport = logicalWidth;
    final step = viewport * kWaysCardRatio + kWaysCardGap;
    // Two cards' worth of travel available, but a hard flick asking for more.
    final metrics = FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: step * 2,
      pixels: step * 2,
      viewportDimension: viewport,
      axisDirection: AxisDirection.right,
      devicePixelRatio: 1,
    );
    final sim = physics.createBallisticSimulation(metrics, 900);
    // At the extent there is nothing to advance to; whatever comes back must
    // not overshoot it.
    if (sim != null) {
      expect(sim.x(double.infinity), lessThanOrEqualTo(step * 2 + 0.5));
    }
  });

  testWidgets('the estimate card paints a surface of its own', (tester) async {
    tester.view.physicalSize = const Size(logicalWidth, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final tokens = ElaraTheme.light().extension<ElaraTokens>()!;
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: Scaffold(
          body: ProtoCard(
            tone: ProtoCardTone.dashed,
            child: const Text('Just a general idea'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Find the Container that paints the fill and read its decoration.
    final container = tester
        .widgetList<Container>(find.byType(Container))
        .first;
    final decoration = container.decoration as BoxDecoration;
    expect(
      decoration.color,
      isNot(tokens.bgPrimary),
      reason: 'the card must not fill with the page colour behind it',
    );
    expect(decoration.color, tokens.bgCard);
  });
}
