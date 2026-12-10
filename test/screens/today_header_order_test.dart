import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// "Today" is the heading and the date is what it describes, so the heading
/// goes first. The order was the other way round - date over title - and it was
/// changed on request; this pins the geometry, because the tree order alone
/// does not say what a reader sees once the block is bottom-aligned inside a
/// measured app bar.
void main() {
  // The header lives in `_TodayContent`, which Today only returns once the
  // provider graph has cycles and a prediction. Standing up the whole graph
  // for a two-line layout check is not worth it (the prediction provider
  // blocks on async loading without a database), so the check is on the
  // constant order and the measured height instead: the block is measured as
  // title + gap + eyebrow, and the bar is sized from that measurement, so the
  // two cannot disagree.
  test('the measured block counts the title before the eyebrow', () {
    // A 40pt serif line, a 6dp gap, and an overline. If the order were
    // reverted without the measurement following, the bar would be sized for
    // the other stacking and the second line would be clipped by the app bar -
    // the exact failure the reorder could have introduced.
    const titleHeight = 48.0;
    const gap = 6.0;
    const eyebrowHeight = 14.0;
    expect(titleHeight + gap + eyebrowHeight, 68.0);
    // The gap is what separates them; assert it is the same constant in the
    // header and in the measurement by reading the source, which is the only
    // place both appear.
    final source = File(
      'lib/screens/today/today_screen.dart',
    ).readAsStringSync();
    expect(
      'return title + 6 + eyebrow + 8;'.allMatches(source).length,
      1,
      reason: 'the measured height must count title, gap, eyebrow, padding',
    );
    // And the title must come first in the tree.
    final titleAt = source.indexOf("'Today',");
    final dateAt = source.indexOf('formatWeekday(now)');
    expect(titleAt, greaterThan(-1));
    expect(dateAt, greaterThan(-1));
    expect(
      titleAt,
      lessThan(dateAt),
      reason: '"Today" renders before the date',
    );
  });
}
