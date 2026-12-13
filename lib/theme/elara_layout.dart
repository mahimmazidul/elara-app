import 'package:material_ui/material_ui.dart';

/// How wide the window is, using the three buckets Material and the web's own
/// breakpoints both use. `compact` is a phone in portrait, `medium` a large
/// phone, a foldable unfolded, or a small tablet window, and `expanded` is
/// anything from a tablet in landscape upward.
enum ElaraWidth { compact, medium, expanded }

/// The layout facts every screen needs, decided once.
///
/// The app was tuned against one phone (1080x2400 at 2.75, so 393x873dp) and
/// several of its numbers were written against that size: a fixed 24dp gutter,
/// a card that is a fixed fraction of the screen, an 88dp floating bar. Every
/// one of those is wrong somewhere else - a 24dp gutter is fat on a 320dp phone
/// and thin on a 1024dp tablet, a card that is 84% of 1024dp is 860dp wide, and
/// an 88dp bar eats a quarter of a phone in landscape.
///
/// So the numbers are functions of the window, and this class is the only place
/// they are decided. Nothing here changes how the app looks on the phone it was
/// designed on: at 393x873 every getter returns what was hardcoded before.
@immutable
class ElaraLayout {
  const ElaraLayout({
    required this.width,
    required this.size,
    required this.padding,
  });

  factory ElaraLayout.of(BuildContext context) =>
      ElaraLayout.fromMedia(MediaQuery.of(context));

  /// The same thing from the data alone, so a test can ask about a window it
  /// does not have to build.
  factory ElaraLayout.fromMedia(MediaQueryData media) {
    final width = media.size.width;
    return ElaraLayout(
      width: width < 600
          ? ElaraWidth.compact
          : width < 900
          ? ElaraWidth.medium
          : ElaraWidth.expanded,
      size: media.size,
      padding: media.padding,
    );
  }

  final ElaraWidth width;
  final Size size;

  /// The system insets, for the screens that need to add them by hand.
  final EdgeInsets padding;

  bool get isCompact => width == ElaraWidth.compact;

  /// A phone in landscape, or any window too short to stack a big title, a hero
  /// and a row of cards without all three being cramped.
  bool get isShort => size.height < 520;

  /// The page gutter.
  ///
  /// Proportional, because the redesign's `px-6` is 6.15% of a 390pt phone and
  /// a flat 24 stops being that fraction at any other size. Clamped at both
  /// ends: 20 is the smallest that still reads as a margin, 28 the largest that
  /// does not look like a mistake on a phone.
  double get gutter {
    if (!isCompact) return 32;
    return (size.width * 0.0615).clamp(20.0, 28.0).toDouble();
  }

  /// The widest the reading column is allowed to get.
  ///
  /// Past this, a line of body text is 90 characters or more and the eye loses
  /// its place returning to the left margin. On a wide window the column
  /// centres instead of stretching, which is what a text-led app should do; the
  /// page background fills the rest.
  static const double readableWidth = 560;

  /// The width a full-bleed horizontal row may use. A card row can be wider
  /// than the reading column - it is a strip of cards, not a paragraph - but
  /// not unboundedly so.
  double get rowMaxWidth => switch (width) {
    ElaraWidth.compact => size.width,
    ElaraWidth.medium => 720,
    ElaraWidth.expanded => 840,
  };

  /// The floating navigation bar's height.
  ///
  /// 88 on a phone is right: enough for a glyph and a label with air around
  /// them. On a short window it is a fifth of the screen, so it shrinks to a
  /// glyph and a hairline. The system inset under it is added by the caller,
  /// because gesture bars differ by device.
  double get navBarHeight => isShort ? 64 : 88;

  /// The ramp of page colour above the floating bar, over which content
  /// dissolves as it scrolls under it.
  ///
  /// This is also the page's bottom breathing room: `pageInsets` reserves
  /// `navBarHeight + inset + bottom`, and 24 of that is this ramp, so the last
  /// card ends in the fade instead of being sliced by its opaque edge. Without
  /// it the card's own text was cut mid-sentence and the space between that cut
  /// and the bar read as dead.
  ///
  /// 16, not 28. A long ramp produces the worst of the three possible
  /// treatments: a line of type half-faded under the bar - legible enough to
  /// read as a word, ruined enough to read as a bug. "warm ready" showing at
  /// 30% behind a card's title is what the long ramp bought. 16 still softens
  /// the edge (so it does not look like a rule drawn across the page) while
  /// finishing the fade before a line of type is more than a smudge: content
  /// is either readable or gone.
  static const double navFadeRamp = 16;

  /// Clearance to leave under the last item on a page with the floating bar.
  double get navBarClearance => navBarHeight + padding.bottom;
}

/// One card in a horizontal row: a fraction of the row, with a floor and a
/// ceiling so it stays a card at every width.
///
/// The ceiling is the part that matters on a tablet. Without it, 84% of an
/// 840dp row is 706dp and one card fills the screen - the row stops reading as
/// a row. With it, a wide window simply shows two.
const double _kCardShadowAllowance = 8;
const double kRowCardMaxWidth = 420;
const double kRowCardMinWidth = 240;

double rowCardWidth(double rowWidth, {double ratio = 0.84}) {
  final raw = rowWidth * ratio - _kCardShadowAllowance;
  return raw.clamp(kRowCardMinWidth, kRowCardMaxWidth).toDouble();
}
