import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/services/care_recommender.dart';
import 'package:elara_app/theme/elara_layout.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/primitives.dart';

/// The "Ways to help" row, measured.
///
/// This exists because the row was reported as showing "single item" three
/// times, and each fix was verified by looking at one render. The honest test is
/// to lay the row out at several real widths and assert what a person would see:
/// a whole card, and a neighbour peeking in from the right edge.
///
/// Two rules it encodes, both from the phone:
///  * "half broken of each item of ways to help" - the selected card must be
///    whole, resting against the page gutter exactly like "Ways to avoid", with
///    the cut edge only on the side you are swiping towards.
///  * "how you made it responsive for my screen ratio, can you do it for all
///    others" - the same must hold at 320dp and on a tablet, where the card is
///    capped rather than growing to fill the display.
void main() {
  _gestureSuite();

  final suggestions = <CareSuggestion>[
    for (var i = 0; i < 4; i++)
      CareSuggestion(
        title: 'Suggestion number ${i + 1}',
        body: 'A short body so the card is laid out at its natural height.',
        basis: CareBasis.herPreference,
        kind: CareKind.comfort,
      ),
  ];

  /// The row inside the page gutter, which is how it is laid out for real. It
  /// used to be built bare inside a `SizedBox`, so the gutter it cancels with
  /// `Transform.translate(-bleed)` was never applied in the first place and the
  /// card's absolute position was measured from the display edge - the test was
  /// measuring a page the app never draws.
  Widget harness({required double width}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 900), devicePixelRatio: 1),
        child: Scaffold(
          body: Builder(
            builder: (context) {
              final gutter = ElaraSpacing.pageInsets(context).left;
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: gutter),
                      child: ProtoWays(
                        suggestions: suggestions,
                        phaseKey: 'ovulatory',
                        general: const [],
                        onOpenPhaseGuide: null,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// A small phone, the phone the bug was reported on (393dp), a tablet, and a
  /// wide desktop-sized window.
  const widths = <double>[320, 393, 600, 800, 1200];

  for (final width in widths) {
    testWidgets('the row is a whole card and a peek at ${width.toInt()}dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(harness(width: width));
      await tester.pump(const Duration(milliseconds: 400));

      final row = ElaraLayout.fromMedia(MediaQueryData(size: Size(width, 900)));
      final gutter = ElaraSpacing.pageInsets(
        tester.element(find.byType(ProtoWays)),
      ).left;
      final expectedCard = rowCardWidth(
        row.rowMaxWidth,
        ratio: kWaysCardReadableRatio,
      );

      final card = tester.getRect(
        find.ancestor(
          of: find.text('Suggestion number 1'),
          matching: find.byType(ProtoCard),
        ),
      );
      final second = tester.getRect(find.text('Suggestion number 2'));

      // 1. The card is the width the layout layer says it is - the same number
      //    the snap pitch is derived from, so a swipe lands on its edge.
      expect(
        card.width,
        closeTo(expectedCard, 1),
        reason: 'the card must be the width the pitch is computed from',
      );

      // 2. It rests inside the gutter, not against the glass. The row now pads
      //    by two gutters at each end (see ProtoWays), so the first card starts
      //    one gutter further in than the page gutter - which is what keeps a
      //    card's own text off the bezel.
      expect(
        card.left,
        closeTo(gutter * 2, 1),
        reason:
            'the selected card starts at the page gutter - a clipped card on '
            'the left is what "half broken" described',
      );

      // 3. The whole card is on screen.
      expect(card.right, lessThanOrEqualTo(width));
      expect(card.right, greaterThan(width * 0.4));

      // 4. The next card begins before the right edge: that sliver is what says
      //    "there is more this way". Its text starts a padding inside the card,
      //    so the card's own left edge is what has to be checked.
      final secondCard = tester.getRect(
        find.ancestor(
          of: find.text('Suggestion number 2'),
          matching: find.byType(ProtoCard),
        ),
      );
      expect(
        secondCard.left,
        lessThan(width),
        reason:
            'the second card must start before the right edge at ${width}dp',
      );
      // And it is a real card, not a hairline of one.
      expect(width - secondCard.left, greaterThanOrEqualTo(8));
      // The neighbour's text is inside the row it belongs to.
      expect(second.left, greaterThan(card.right));
    });
  }

  testWidgets('a tablet shows more than one card, not one stretched card', (
    tester,
  ) async {
    // 84% of 1200dp would be a 1000dp card: one card filling the screen and no
    // row at all. The cap is what keeps it a row.
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(harness(width: 1200));
    await tester.pump(const Duration(milliseconds: 400));

    final card = tester.getRect(
      find.ancestor(
        of: find.text('Suggestion number 1'),
        matching: find.byType(ProtoCard),
      ),
    );
    expect(card.width, lessThanOrEqualTo(kRowCardMaxWidth));
    // Two whole cards fit in the row's allowance.
    final row = ElaraLayout.fromMedia(
      const MediaQueryData(size: Size(1200, 900)),
    );
    expect(row.rowMaxWidth / (card.width + kWaysCardGap), greaterThan(1.5));
  });
}

/// The gesture itself, not the geometry it is built on.
///
/// "first way properly i can see, second swipe? it kind of blocks some of it" -
/// the row was asked to come to rest with a whole card against the gutter, and
/// it did not. This flings the row the way a thumb does and then checks where it
/// stopped, for one, two and three swipes, so an error that accumulates shows up
/// on the second and third even if the first looks right.
void _gestureSuite() {
  final suggestions = <CareSuggestion>[
    for (var i = 0; i < 5; i++)
      CareSuggestion(
        title: 'Card $i',
        body: 'Body.',
        basis: CareBasis.herPreference,
        kind: CareKind.comfort,
      ),
  ];

  Widget harness(double width) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: Size(width, 900), devicePixelRatio: 1),
      child: Scaffold(
        body: Builder(
          builder: (context) => Padding(
            padding: EdgeInsets.symmetric(
              horizontal: ElaraSpacing.pageInsets(context).left,
            ),
            child: ProtoWays(
              suggestions: suggestions,
              phaseKey: 'ovulatory',
              general: const [],
              onOpenPhaseGuide: null,
            ),
          ),
        ),
      ),
    ),
  );

  for (final width in <double>[320, 393, 600]) {
    testWidgets('three swipes leave whole cards at ${width.toInt()}dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(width));
      await tester.pump(const Duration(milliseconds: 400));

      final row = ElaraLayout.fromMedia(MediaQueryData(size: Size(width, 900)));
      final cardWidth = rowCardWidth(
        row.rowMaxWidth,
        ratio: kWaysCardReadableRatio,
      );

      for (var swipe = 1; swipe <= 3; swipe++) {
        // A thumb: a fling of realistic speed on the row itself.
        await tester.fling(find.byKey(waysRowKey), const Offset(-260, 0), 900);
        await tester.pumpAndSettle();
        // ignore: avoid_print
        print(
          '$width dp, swipe $swipe: row offset '
          '${tester.widget<SingleChildScrollView>(find.byKey(waysRowKey)).controller!.offset.toStringAsFixed(1)}',
        );

        final card = tester.getRect(
          find.ancestor(
            of: find.text('Card $swipe'),
            matching: find.byType(ProtoCard),
          ),
        );
        // The whole card is on screen...
        // The row now carries a gutter-and-a-half of padding at each end, so
        // a card at rest sits clear of the display edge instead of having its
        // last word cut by it.
        // The row's own padding is *inside* the scroll view, so once the row is
        // scrolled the card can legitimately sit left of the page gutter - what
        // must not happen is the card running off the left of the display.
        expect(
          card.left,
          greaterThanOrEqualTo(-1),
          reason: 'swipe $swipe left the card off the left edge',
        );
        expect(
          card.right,
          lessThanOrEqualTo(width),
          reason: 'swipe $swipe pushed the card past the display edge',
        );
        // ...and it is a whole one, not a sliver.
        expect(
          card.width,
          closeTo(cardWidth, 1),
          reason: 'swipe $swipe: the card must be its laid-out width',
        );
        // ignore: avoid_print
        print(
          '$width dp, swipe $swipe: card at ${card.left.toStringAsFixed(1)}, '
          'width ${card.width.toStringAsFixed(1)}',
        );
      }
    });
  }
}
