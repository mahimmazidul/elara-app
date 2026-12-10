import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/services/care_recommender.dart';
import 'package:elara_app/widgets/primitives.dart';

/// The "Ways to help" row, measured.
///
/// This exists because the row was reported as showing "single item" three
/// times, and each fix was verified by looking at one render. The card width is
/// now a pure ratio with no upper cap, so the only honest test is to lay the
/// row out at several real widths and assert a second card is actually on
/// screen - not that some constant holds a particular value.
///
/// If this passes and a phone still shows one card, then the row is not the
/// cause and the build on the phone is not this code.
void main() {
  final suggestions = <CareSuggestion>[
    for (var i = 0; i < 4; i++)
      CareSuggestion(
        title: 'Suggestion number ${i + 1}',
        body: 'A short body so the card is laid out at its natural height.',
        basis: CareBasis.herPreference,
        kind: CareKind.comfort,
      ),
  ];

  Widget harness({required double width}) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: Size(width, 900), devicePixelRatio: 1),
        child: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: width,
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
  }

  /// The widths that matter: a small phone, the phone the bug was reported on
  /// (393dp), and a tablet. A ratio gives the same fraction at all three; a
  /// 300px cap would break the tablet.
  const widths = <double>[320, 393, 800];

  for (final width in widths) {
    testWidgets('a second card is on screen at ${width.toInt()}dp', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(harness(width: width));
      await tester.pump(const Duration(milliseconds: 400));

      // Every card renders; the row is a list, so they all exist in the tree,
      // but what matters is how much of the second one is inside the viewport.
      expect(find.text('Suggestion number 2'), findsOneWidget);

      final first = tester.getRect(find.text('Suggestion number 1'));
      final second = tester.getRect(find.text('Suggestion number 2'));

      // The second card's page *starts* before the right edge - that is the
      // sliver that says "there is more this way". Its text may sit a little
      // past the edge, since the sliver is narrower than the text's inset.
      expect(
        // The second card's page begins one gap after the first card's left
        // edge, so that is where the sliver starts.
        first.left + (second.left - first.left) - kWaysCardGap,
        lessThan(width),
        reason:
            'the second card must begin before the right edge at ${width}dp, '
            'otherwise the row reads as a single card',
      );

      // The first card must not fill the row. It is the ratio of the screen
      // less its own inset padding, so the point of the assertion is that it
      // scales with the width instead of being a constant.
      final pitch = second.left - first.left;
      expect(
        pitch / width,
        inInclusiveRange(0.6, 0.95),
        reason:
            'a card is a fraction of the row at every width, not a constant: '
            'got ${(pitch / width).toStringAsFixed(3)} at ${width}dp',
      );

      // At rest, before any swipe, the row is at its start: the first card is
      // flush to the left inset and is only centred once the row is moved. What
      // must hold here is that the whole card is on screen - not that it is
      // centred yet.
      final card = tester.getRect(
        find.ancestor(
          of: find.text('Suggestion number 1'),
          matching: find.byType(ProtoCard),
        ),
      );
      // `greaterThanOrEqualTo(0)` is not enough on its own: a shadow extends
      // the painted rect, and a card can be inside the display while its edge
      // ink is clipped by it. A clear gutter is what stops the "chopped" look.
      expect(
        card.left,
        greaterThanOrEqualTo(8),
        reason: 'the card must leave a clear gutter at the display edge',
      );
      expect(
        card.right,
        lessThanOrEqualTo(width - 8),
        reason:
            'the whole card must be on screen; a card running past the display '
            'edge is the "half broken" look',
      );
      // The card is the ratio of the screen it was drawn on, less the gutter it
      // keeps clear of the display edge and its own inset padding.
      expect(
        card.width / width,
        inInclusiveRange(0.6, 0.95),
        reason: 'the card is a large fraction of the row, not all of it',
      );
      // The left inset is half of the leftover width, which is what makes a
      // snapped card land in the middle. This is the arithmetic the centring
      // rests on, and it is the one thing that would silently stop working if
      // the row went back to trailing the gutter.
      expect(card.left, closeTo((width - card.width) / 2, 1));
    });
  }
}
