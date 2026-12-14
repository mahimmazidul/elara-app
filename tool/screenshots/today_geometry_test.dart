import 'package:elara_app/screens/root_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'device_screenshots_test.dart' as harness;

/// Seeds the real database and pumps the real app at this phone's size.
Future<void> _openToday(WidgetTester tester, {bool dark = false}) async {
  tester.view.physicalSize = const Size(1080 / 2.7515, 2400 / 2.7515);
  tester.view.devicePixelRatio = 2.7515;
  tester.view.padding = const FakeViewPadding(top: 30, bottom: 48);
  tester.view.viewPadding = const FakeViewPadding(top: 30, bottom: 48);
  addTearDown(tester.view.reset);
  await harness.debugSeed!(tester);
  await harness.debugPump!(tester, dark: dark);
  await harness.settle(tester);
}

Future<void> _settle(WidgetTester tester) => harness.settle(tester);

/// Geometry assertions for the two things the screenshots keep failing on:
///
///  * a band of empty page between the last card and the floating navigation
///    bar - reported as "still the bottom has white space ... upper of button
///    has white space why? blocking the texts";
///  * the "Ways to avoid" row rendering as nothing at all, which has now been
///    reported twice and fixed twice without the picture agreeing.
///
/// These are measurements taken from the laid-out tree, not from a rendered
/// PNG, so a failure prints the actual numbers instead of leaving the next
/// person to squint at an image. They live in `tool/` because they make a
/// device-sized window and drive the real app.
void main() {
  /// Every card in the row is inside the row's own viewport, and the row has a
  /// real height. Both were false: the viewport was narrower than its own
  /// padding, so the first card sat outside it and the measured height came
  /// back as a card nobody could see.
  testWidgets('the avoid row has a height and shows its first card', (
    tester,
  ) async {
    await _openToday(tester);

    await tester.scrollUntilVisible(
      find.text('Ways to avoid'),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await _settle(tester);

    final heading = tester.getRect(find.text('Ways to avoid'));
    // The row's scroll view: the only horizontal one below the heading.
    final scrollers = tester
        .widgetList<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .where((w) => w.scrollDirection == Axis.horizontal)
        .toList();
    expect(
      scrollers.length,
      greaterThanOrEqualTo(2),
      reason: 'both rows should exist (help and avoid)',
    );

    // The first avoid card, by its title text.
    final firstCard = find.textContaining('explain her body').first;
    expect(
      firstCard,
      findsOneWidget,
      reason: 'the avoid row drew no cards at all',
    );
    final cardRect = tester.getRect(firstCard);
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;

    // ignore: avoid_print
    print(
      'GEOMETRY avoid: heading=$heading card=$cardRect screen=$screen '
      'scrollers=${scrollers.length}',
    );

    expect(
      cardRect.width,
      greaterThan(80),
      reason: 'the first avoid card is a sliver: $cardRect',
    );
    expect(
      cardRect.left,
      greaterThanOrEqualTo(-1),
      reason: 'the first avoid card starts off the left edge: $cardRect',
    );
    expect(
      cardRect.right,
      lessThanOrEqualTo(screen.width + 1),
      reason: 'the first avoid card runs off the right edge: $cardRect',
    );
  });

  /// The page runs out of content just above the bar, not a fifth of a screen
  /// above it. Any band of empty page there is what was reported as "the upper
  /// of the button has white space".
  testWidgets('the page ends just above the nav bar, not above a gap', (
    tester,
  ) async {
    await _openToday(tester);
    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -4000),
    );
    await _settle(tester);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);

    final bar = tester.getRect(find.byType(ElaraNavBar));
    // The last thing on the page: the disclaimer that closes Today.
    final last = find.textContaining('estimates from recorded history').first;
    expect(last, findsOneWidget, reason: 'the closing line is not on the page');
    final lastRect = tester.getRect(last);

    // ignore: avoid_print
    print(
      'GEOMETRY bottom: lastLine=$lastRect barTop=${bar.top} '
      'gap=${(bar.top - lastRect.bottom).toStringAsFixed(1)}',
    );

    // The gap is allowed to be breathing room, not a band. 88dp was measured
    // between the card and the bar, which reads as a hole in the page.
    expect(
      bar.top - lastRect.bottom,
      lessThan(56),
      reason:
          'the page stops ${(bar.top - lastRect.bottom).toStringAsFixed(0)}dp '
          'above the nav bar - a band of empty page the height of a button',
    );
  });
}
