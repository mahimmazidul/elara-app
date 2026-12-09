import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/services/care_recommender.dart';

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

      // The second card's *text* starts left of the screen edge, which is only
      // possible if the card itself is partly inside the viewport.
      expect(
        second.left,
        lessThan(width),
        reason:
            'the second card must begin before the right edge at ${width}dp, '
            'otherwise the row reads as a single card',
      );

      // The first card must not fill the row. 0.72 of the width, with a small
      // tolerance for the gap arithmetic.
      final cardWidth = second.left - first.left - kWaysCardGap;
      expect(
        cardWidth / width,
        closeTo(kWaysCardRatio, 0.02),
        reason:
            'a card is a fraction of the row at every width, not a constant: '
            'got ${(cardWidth / width).toStringAsFixed(3)} at ${width}dp',
      );
    });
  }
}
