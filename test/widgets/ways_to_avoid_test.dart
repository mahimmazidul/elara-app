import 'package:elara_app/data/ways_copy.dart';
import 'package:elara_app/screens/today/proto_ways.dart';
import 'package:elara_app/services/care_recommender.dart';
import 'package:elara_app/theme/elara_layout.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/primitives.dart';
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
        home: MediaQuery(
          data: MediaQueryData(size: Size(width, 900), devicePixelRatio: 1),
          child: Scaffold(
            body: Builder(
              builder: (context) {
                final gutter = ElaraSpacing.pageInsets(context).left;
                return SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: gutter),
                    child: ProtoAvoid(phaseKey: phase),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('every state has a skip list to draw from', () {
    // All nine hand-written sets - four phases and five non-predicting modes.
    // Predicting uses the phase sets. The rows used to draw their avoid cards
    // from the phase guide, which only knew about the four phases, so in a
    // pregnancy or on contraception this row had nothing to say at all.
    for (final key in waysKeys) {
      final items = waysAvoidItems(key);
      expect(items, isNotEmpty, reason: '$key has no avoid items');
      // Two, so the row always shows a peek rather than a lone card.
      expect(items.length, greaterThan(1), reason: '$key has one');
      for (final item in items) {
        expect(item.title.trim(), isNotEmpty);
      }
    }
  });

  test('every state has help cards too, and every one cites something', () {
    for (final key in waysKeys) {
      final help = waysHelpSuggestions(key);
      expect(help.length, greaterThanOrEqualTo(3), reason: '$key has too few');
      for (final card in help) {
        expect(card.title.trim(), isNotEmpty);
        expect(card.body.trim(), isNotEmpty);
        // The footer is the citation, separate from the chip at the top.
        expect(card.source, isNotNull, reason: '${card.title} has no source');
        expect(card.detail, isNotNull, reason: '${card.title} has no chip');
      }
    }
  });

  test('the app phase keys select phase-specific rows', () {
    for (final key in ['menstrual', 'follicular', 'ovulatory', 'luteal']) {
      final help = waysHelpSuggestions(key);
      expect(
        help.map((suggestion) => suggestion.detail),
        everyElement('Written for this phase'),
        reason: '$key was treated as a mode instead of a phase',
      );
      expect(
        help.first.title,
        isNot(waysHelpSuggestions('unsure').first.title),
        reason: '$key silently fell back to the generic set',
      );
    }

    expect(
      waysHelpSuggestions('ovulatory').first.title,
      'Treat the window as a guess',
    );
    expect(
      waysAvoidItems('ovulatory').first.title,
      "Don't use it as a diagnosis",
    );
    // Keep the old spelling working at the content boundary as well.
    expect(
      waysHelpSuggestions('ovulation').first.title,
      waysHelpSuggestions('ovulatory').first.title,
    );
  });

  test('mode rows are not labelled as phase estimates', () {
    for (final key in [
      'contraception',
      'pregnancy',
      'loss',
      'postpartum',
      'unsure',
    ]) {
      final help = waysHelpSuggestions(key);
      expect(
        help.map((suggestion) => suggestion.basis),
        everyElement(CareBasis.general),
      );
      expect(
        help.map((suggestion) => suggestion.detail),
        everyElement('Written for this mode'),
      );
    }
  });

  test('contraception says the things it must say', () {
    // The four claims this set exists for.
    final help = waysHelpSuggestions(
      'contraception',
    ).map((s) => '${s.title} ${s.body}').join(' ').toLowerCase();
    expect(help, contains('hiv'));
    expect(help, contains('99'));
    expect(help, contains('87'));
    expect(help, contains('emergency'));
    final avoid = waysAvoidItems(
      'contraception',
    ).map((s) => '${s.title} ${s.body}').join(' ').toLowerCase();
    expect(avoid, contains('infertility'));
  });

  test('loss never opens with "at least"', () {
    for (final item in waysHelpSuggestions('loss')) {
      final text = '${item.title} ${item.body}'.toLowerCase();
      expect(text.startsWith('at least'), isFalse);
    }
    final avoid = waysAvoidItems('loss').first;
    expect(avoid.title.toLowerCase(), contains('at least'));
  });

  testWidgets('renders the heading and the phase items', (tester) async {
    await pump(tester, 'menstrual');
    expect(find.text('Ways to avoid'), findsOneWidget);
    expect(find.text('Avoid'), findsWidgets);
    expect(find.text('From the phase guide'), findsWidgets);
    final first = waysAvoidItems('menstrual').first;
    expect(find.text(first.title), findsOneWidget);
  });

  testWidgets('a mode avoid row does not cite the phase guide', (tester) async {
    await pump(tester, 'contraception');
    expect(find.text('Written for this mode'), findsWidgets);
    expect(find.text('From the phase guide'), findsNothing);
  });

  testWidgets('an unknown key falls back to the "rather not say" set', (
    tester,
  ) async {
    // It used to render nothing at all, because the only avoid copy in the app
    // belonged to the four phases. That left a woman who has not told the app
    // her state with an empty half of the page - and she is exactly the person
    // the generic set was written for.
    await pump(tester, 'not-a-phase');
    expect(find.text('Ways to avoid'), findsOneWidget);
    expect(find.text(waysAvoidItems('unsure').first.title), findsOneWidget);
  });

  for (final width in <double>[320, 393, 800, 1200]) {
    testWidgets('lays out at ${width.toInt()}dp', (tester) async {
      await pump(tester, 'luteal', width: width);
      final first = waysAvoidItems('luteal').first;
      final card = tester.getRect(
        find.ancestor(
          of: find.text(first.title),
          matching: find.byType(ProtoCard),
        ),
      );
      final heading = tester.getRect(find.text('Ways to avoid'));
      expect(card.left, closeTo(heading.left, 1));
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in <double>[320, 393, 800]) {
    testWidgets('swipes settle on whole cards at ${width.toInt()}dp', (
      tester,
    ) async {
      await pump(tester, 'loss', width: width);
      final layout = ElaraLayout.fromMedia(
        MediaQueryData(size: Size(width, 900), devicePixelRatio: 1),
      );
      final cardWidth = rowCardWidth(
        layout.rowMaxWidth,
        ratio: kWaysCardReadableRatio,
      );
      final pitch = cardWidth + kWaysCardGap;
      final controller = tester
          .widget<SingleChildScrollView>(find.byKey(avoidRowKey))
          .controller!;

      for (var swipe = 1; swipe <= 2; swipe++) {
        await tester.fling(
          find.byKey(avoidRowKey),
          Offset(-cardWidth * 0.86, 0),
          900,
        );
        await tester.pumpAndSettle();
        final index = controller.offset / pitch;
        expect(index, closeTo(swipe, 0.02));

        final first = waysAvoidItems('loss')[swipe];
        final card = tester.getRect(
          find.ancestor(
            of: find.text(first.title),
            matching: find.byType(ProtoCard),
          ),
        );
        final heading = tester.getRect(find.text('Ways to avoid'));
        expect(card.left, closeTo(heading.left, 1));
        expect(card.right, lessThanOrEqualTo(width));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
