import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Today's header: order, and what it is not.
///
/// "Today" is the heading and the date is what it describes, so the heading
/// goes first - the order was once the other way round and was changed on
/// request.
///
/// The other half of this test guards the *other* defect reported on the same
/// block: a pinned bar with an opaque band behind it, which drew the date line
/// across the hero card and cut the bottom off the "y" in "Today". The header is
/// a plain sliver now that scrolls away with the page, so there is no band to
/// be translucent about. If someone reintroduces a pinned `SliverAppBar` here,
/// both reports come back, and this fails with that in the message.
void main() {
  final source = File('lib/screens/today/today_screen.dart').readAsStringSync();
  final quiet = File('lib/screens/today/quiet_today.dart').readAsStringSync();

  test('"Today" renders before the dateline', () {
    final titleAt = source.indexOf("'Today',");
    final dateAt = source.indexOf('formatWeekday(now)');
    expect(titleAt, greaterThan(-1));
    expect(dateAt, greaterThan(-1));
    expect(
      titleAt,
      lessThan(dateAt),
      reason: '"Today" renders before the date it describes',
    );
  });

  test('the header never pins a band over the content', () {
    // The report: the date line drawn across the hero card, and the bottom of
    // the "y" in "Today" cut off. Both came from an opaque bar painted *over*
    // the scroll view. A `SliverAppBar` here would put it back, and so would an
    // opaque band positioned over the list.
    for (final (name, body) in [
      ('today_screen.dart', source),
      // Quiet Today is the same screen in a different state. Fixing the band on
      // one and not the other is how it survived a round of fixes.
      ('quiet_today.dart', quiet),
    ]) {
      expect(
        body.contains('SliverAppBar('),
        isFalse,
        reason:
            '$name must not pin a bar over Today: the band behind it is what '
            'put the date across the hero and clipped the title',
      );
    }
  });

  test('the fixed title is the shared compact bar, not a second band', () {
    // "keep date and today in the top" is served by the same widget Settings
    // uses, so the two cannot drift: one ramp, one measured height, one place
    // where the opaque part ends.
    expect(
      source.contains('ElaraCompactBar('),
      isTrue,
      reason: 'Today must reuse the shared bar rather than roll its own',
    );
    // And the bar it reuses must size its opaque span from the title's own line
    // box and bottom padding, which is the fix for "broken in half / top gone".
    final bar = File('lib/widgets/elara_screen.dart').readAsStringSync();
    // Flattened before matching: the expression is long enough that `dart
    // format` wraps `_compactBarTitleTop +` onto its own line, and a line
    // break there must not read as a regression in how the band is sized.
    final flat = bar.replaceAll(RegExp(r'\s+'), ' ');
    expect(
      flat.contains('_compactBarTitleTop + _titleLineHeight * textScale'),
      isTrue,
    );
    expect(
      bar.contains(
        'final opaqueTo = (safeTop + contentHeight) / barHeight;',
      ),
      isTrue,
      reason: 'The compact title and its padding need an opaque background',
    );
  });

  test('the header clears the status bar', () {
    // A header painted at y=0 sits under the clock. It pays the inset itself
    // because there is no app bar to do it.
    expect(
      source.contains('MediaQuery.paddingOf(context).top'),
      isTrue,
      reason: 'the header must start below the status bar',
    );
  });
}
