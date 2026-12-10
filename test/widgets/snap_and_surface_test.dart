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

  testWidgets('a flick settles on a card edge, not halfway', (tester) async {
    tester.view.physicalSize = const Size(logicalWidth, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final controller = ScrollController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: logicalWidth,
            child: NotificationListener<ScrollEndNotification>(
              onNotification: (n) {
                snapCardsToNearest(controller, n.metrics);
                return false;
              },
              child: SingleChildScrollView(
                controller: controller,
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Row(
                  children: [
                    for (var i = 0; i < 4; i++)
                      SizedBox(
                        width: logicalWidth * kWaysCardRatio,
                        height: 200,
                        child: Padding(
                          padding: const EdgeInsets.only(right: kWaysCardGap),
                          child: ColoredBox(color: Color(0xFF000000 + i)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pitch =
        tester
                .widget<SingleChildScrollView>(
                  find.byType(SingleChildScrollView),
                )
                .controller!
                .position
                .viewportDimension *
            kWaysCardRatio +
        kWaysCardGap;

    // A drag of 1.4 pitches - a real thumb, which neither lands on a card nor
    // reverts - must settle at exactly one pitch.
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-410, 0),
    );
    await tester.pumpAndSettle();
    final landed = controller.position.pixels;
    expect(landed % pitch, closeTo(0, 0.5), reason: 'settled off-card');
    expect(landed / pitch, closeTo((410 / pitch).roundToDouble(), 0.01));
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
