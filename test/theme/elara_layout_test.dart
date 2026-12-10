import 'package:elara_app/theme/elara_layout.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The app was tuned against one window: 393x873dp, a Redmi Note 13 at 2.75.
///
/// "How you made it responsive for my screen ratio, can you do it for all
/// others" is the request these pin down. The trap is a layout that is *fitted*
/// to one width and looks correct there: a card that is 84% of the screen is
/// right at 393dp and absurd at 800dp, and a 24dp gutter is generous on a tablet
/// and cramped on a 320dp phone.
void main() {
  ElaraLayout at(double width, [double height = 800]) =>
      ElaraLayout.fromMedia(MediaQueryData(size: Size(width, height)));

  test('every common width lands in a bucket, and the phone is compact', () {
    expect(at(320).width, ElaraWidth.compact);
    expect(at(360).width, ElaraWidth.compact);
    // The phone this was designed on.
    expect(at(393).width, ElaraWidth.compact);
    expect(at(600).width, ElaraWidth.medium);
    expect(at(800).width, ElaraWidth.medium);
    expect(at(1024).width, ElaraWidth.expanded);
  });

  test('the gutter is a proportion on a phone and a constant above it', () {
    // 6.15% of the width, which is the redesign's px-6 on a 390pt screen.
    expect(at(393).gutter, closeTo(24.2, 0.5));
    expect(at(320).gutter, 20); // clamped at the floor
    expect(at(430).gutter, closeTo(26.4, 0.5));
    // Clamped at the ceiling: 28 is the widest a phone gutter should be.
    expect(at(599).gutter, 28);
    // A tablet gets a wider, flat margin instead of a proportional one.
    expect(at(800).gutter, 32);
  });

  test('a card row keeps making cards, not screens, as the width grows', () {
    // The rule: a card is 84% of the row, but never wider than 420 and never
    // narrower than 240. Without the ceiling a tablet shows one card filling
    // the display and the row stops reading as a row.
    for (final rowWidth in <double>[320, 393, 600, 720, 840, 1200]) {
      final card = rowCardWidth(rowWidth);
      expect(card, greaterThanOrEqualTo(kRowCardMinWidth));
      expect(card, lessThanOrEqualTo(kRowCardMaxWidth));
    }
    // On this phone the ceiling does not bind, so the design is unchanged.
    expect(rowCardWidth(393), closeTo(393 * 0.84 - 8, 0.01));
    // On a tablet it does.
    expect(rowCardWidth(840), kRowCardMaxWidth);
    // And at least two cards' worth of row fits at every width, so the peek
    // that makes the row swipeable never disappears.
    for (final rowWidth in <double>[320, 393, 600, 840]) {
      final card = rowCardWidth(rowWidth);
      expect(
        rowWidth / (card + 12),
        greaterThan(1),
        reason: 'row $rowWidth must show a neighbour, or it is not a row',
      );
    }
  });

  test('the navigation bar yields on a short window', () {
    expect(at(393, 873).isShort, isFalse);
    expect(at(393, 873).navBarHeight, 88);
    // The same phone turned sideways.
    expect(at(873, 393).isShort, isTrue);
    expect(at(873, 393).navBarHeight, 64);
  });

  test('a wide window keeps the reading column narrow', () {
    // The whole point of `readableWidth`: body text on a 1024dp window should
    // not be a 130-character line.
    expect(ElaraLayout.readableWidth, 560);
    expect(at(1024).rowMaxWidth, greaterThan(ElaraLayout.readableWidth));
    // But a row is still bounded - a card strip is not allowed to fill a video
    // wall either.
    expect(at(1400).rowMaxWidth, 840);
    // On the phone the row is the screen.
    expect(at(393).rowMaxWidth, 393);
  });
}
