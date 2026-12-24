import 'package:material_ui/material_ui.dart';

import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import 'back_button.dart';
import 'edge_back_gesture.dart';

/// The compact bar's own measurements, kept together because they have to agree
/// with each other: the band is `top + line + bottom` tall, and its gradient
/// stays opaque through the title and bottom padding before the final fade.
/// They were three separate literals inside the widget before, and drifted -
/// which is how the title ended up half on the ramp.
const double _compactBarTitleTop = 6;
const double _compactBarTitleBottom = 10;

/// The compact title's conservative line box. The display style uses 1.1
/// leading; 22.5dp at 18dp type leaves room for its ascenders and descenders.
const double _titleLineHeight = 22.5;

/// The band that says "the page has scrolled": from the moment the large
/// header starts leaving until the compact title has fully taken over.
///
/// This is not decoration. Without it, a card that is mid-card when the scroll
/// stops has its top edge sliced cleanly off at the status bar - a hard
/// horizontal cut across a rounded surface, with the page's own heading behind
/// it - which reads as a rendering fault rather than as "there is more above".
/// With it, the page background covers that band and the card dissolves into
/// the heading as it goes under, which is the same treatment the top of the
/// screen already had.
const double _compactBarFadeDepth = 18;

/// The compact title bar, on its own so the screens that do not use
/// [ElaraScreen] can still have the same fixed title.
///
/// Today builds its own scroll view (it needs a refresh indicator and a pinned
/// hero), and it used to fake the fixed title with an opaque band guessed at the
/// block's height - which is how the date line came to be drawn across the hero
/// card. Using this widget instead means there is one implementation of "the
/// title stays at the top and can never be half cut": the band's height is
/// `content` tall by construction, and its gradient covers the title and
/// padding before the fade below them.
class ElaraCompactBar extends StatelessWidget {
  /// The transparent ramp below the opaque title band. Renderers use this
  /// measurement to frame content without leaving a cropped edge in the fade.
  static const double fadeDepth = _compactBarFadeDepth;

  const ElaraCompactBar({
    super.key,
    required this.title,
    required this.opacity,
    this.titleLeft = ElaraSpacing.lg,
  });

  final String title;

  /// Left edge for the title. Pushed pages pass a wider value when their
  /// always-visible Back button occupies the same strip.
  final double titleLeft;

  /// 0 to 1. Multiply the fill and the ink by this, never wrap in `Opacity`:
  /// this repaints on every scroll frame and a saveLayer per frame is exactly
  /// what the scroll jank was.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final safeTop = MediaQuery.paddingOf(context).top;
    // The band is the content plus a ramp of page colour below it. The title
    // sits `_compactBarTitleTop` below the status bar and scrolls over the
    // page, so the fill must remain opaque through the title and its bottom
    // padding. Only the final `_compactBarFadeDepth` is transparent.
    // The title's font size follows the system text scaler, so its line box
    // must too. A fixed 22.5dp content height clipped the compact title at
    // larger accessibility text sizes even though the large header was fine.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final contentHeight =
        _compactBarTitleTop +
        _titleLineHeight * textScale +
        _compactBarTitleBottom;
    final barHeight = safeTop + contentHeight + _compactBarFadeDepth;
    final opaqueTo = (safeTop + contentHeight) / barHeight;
    return IgnorePointer(
      ignoring: opacity < 0.01,
      child: Container(
        height: barHeight,
        padding: EdgeInsets.fromLTRB(
          titleLeft,
          safeTop + _compactBarTitleTop,
          ElaraSpacing.lg,
          // The title is positioned by its top edge; the band's extra depth
          // lives *below* the text, so the padding at the bottom must cover
          // the title's remaining height plus the fade.
          _compactBarTitleBottom + _compactBarFadeDepth,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tokens.bgPrimary.withValues(alpha: opacity),
              tokens.bgPrimary.withValues(alpha: opacity),
              tokens.bgPrimary.withValues(alpha: 0),
            ],
            stops: [0, opaqueTo, 1],
          ),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: type.display(
              tokens.textPrimary.withValues(alpha: opacity),
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}

/// The redesign's `Screen`: a scrolling screen with a large title that
/// collapses into a compact bar. Used for the four tabs (no back button) and
/// for every pushed page.
///
/// As the content scrolls, the compact bar fades in across scroll offset
/// 34 -> 78 (the redesign's `useScroll` + `useTransform`), while the large
/// title scrolls away under it. A `back` button appears top-left on pushed
/// pages, and `tabbed` adds the extra bottom clearance the floating nav bar
/// needs.
class ElaraScreen extends StatefulWidget {
  const ElaraScreen({
    super.key,
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.action,
    this.back = false,
    this.tabbed = false,
    required this.children,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final Widget? action;
  final bool back;
  final bool tabbed;
  final List<Widget> children;

  @override
  State<ElaraScreen> createState() => _ElaraScreenState();
}

class _ElaraScreenState extends State<ElaraScreen> {
  late final ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// The compact bar opacity: 0 at scroll <= 34, 1 at scroll >= 78.
  double _barOpacity(double offset) {
    if (offset <= 34) return 0;
    if (offset >= 78) return 1;
    return (offset - 34) / (78 - 34);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final media = MediaQuery.of(context);
    final safeTop = media.padding.top;
    final safeBottom = media.padding.bottom;

    // The bar is exactly as tall as the inset plus its own content.
    //
    // It was 56 + inset, and the padding below the glyphs was `ElaraSpacing.md`
    // (12), so the title's line box - 18dp type at ~1.25 leading, ~22.5dp -
    // started at `safeTop + 0` and ran to `safeTop + 22.5` inside a band that
    // ended at `safeTop + 44`. That left the bottom of the band empty and the
    // *top* flush with the inset edge, so with the status-bar scrim ramping out
    // over exactly that seam the top of the glyphs had no surface under them:
    // "16:13 written there, is not transparent" and "it's broken into half, top
    // gone". The band now allocates its height deliberately: inset, then a small
    // pad, then the line, then a slightly larger pad, with nothing left over.
    // The gap above the first line of the page.
    //
    // The redesign's Screen is `pt-[calc(env(safe-area-inset-top)+36px)]`, and
    // in the browser people look at the redesign in, `env(safe-area-inset-top)`
    // is 0 - the mockup is already framed. Ported literally, the app added the
    // real status-bar inset (24-48dp on a phone) *on top of* the 36, so the
    // first line of every page sat about a thumb's width below the status bar.
    // That is the reported "gap from notification bar to Today's page".
    //
    // So the gap is the inset plus a small breathing space, not the inset plus
    // 36. A pushed page keeps its 76 because the back button sits in that
    // strip and the title has to clear it.
    // Every screen clears the status bar, not just the pushed ones.
    //
    // This was `widget.back ? safeTop + 76 : 12.0`, so a tab (Settings,
    // Calendar, Insights) drew its large title starting 12dp from the *window*
    // edge - under the clock, with the top half of the word gone. That is the
    // "Settings, it's broken into half, top gone" report, and it was never the
    // compact bar: the bar was doing its job, sitting on top of a title that had
    // been pushed under the status bar. Today's screen already used the inset;
    // this makes the shared shell agree with it.
    final headerTop = widget.back ? safeTop + 76 : safeTop + 12;
    // Bottom clearance for the last row.
    //
    // `safeBottom` is the body's `MediaQuery.padding.bottom`, and inside
    // `Scaffold(extendBody: true)` that field is the floating bar's *whole*
    // reserve, not the system inset - so the shell has already kept the last
    // row clear of the capsule. The 168 a tabbed page added on top of it was
    // a second margin for the same bar: 304dp of bottom padding on an 872dp
    // screen, so scrolling Settings to its end stopped 168dp short of the bar
    // with a band of empty page under the last row. 48 is the clearance
    // `pageInsets` gives a page - the last row ends just above the fade.
    final contentBottom = (widget.tabbed ? 48 : 56) + safeBottom;

    // The scrollable content is built once and handed to the AnimatedBuilder
    // as its `child`. Previously it lived inside the builder, so every scroll
    // frame rebuilt the entire page — title, body, every child widget — just
    // to recompute the overlay bar's opacity. With `child:` the scroll view
    // (and all its content) is constructed once; only the small overlay
    // (compact bar + back button) rebuilds per frame.
    final scrollView = CustomScrollView(
      controller: _controller,
      physics: ElaraMotion.scroll,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              ElaraSpacing.lg,
              headerTop,
              ElaraSpacing.lg,
              contentBottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.eyebrow != null) ...[
                  Text(
                    widget.eyebrow!,
                    style: type.overline(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: ElaraSpacing.sm),
                ],
                Text(
                  widget.title,
                  // The prototype's large title is `display` — the
                  // Newsreader serif at 40px (32px for long titles),
                  // `font-medium`, leading 1.06. `headline` is the
                  // sans, which made every screen title look like a
                  // different app next to the reference.
                  style: type.displayHeading(
                    tokens.textPrimary,
                    size: widget.title.length > 24 ? 32 : 40,
                  ),
                ),
                if (widget.subtitle != null) ...[
                  const SizedBox(height: ElaraSpacing.sm),
                  // No clamp: the prototype lets this wrap to as
                  // many lines as it needs, and two lines cut
                  // "…and Today says which it used." off the
                  // Preferences subtitle with an ellipsis.
                  Text(
                    widget.subtitle!,
                    style: type.subtitle(tokens.textSecondaryStrong),
                  ),
                ],
                if (widget.action != null) ...[
                  const SizedBox(height: ElaraSpacing.sm),
                  Align(alignment: Alignment.topRight, child: widget.action!),
                ],
                const SizedBox(height: ElaraSpacing.xl),
                ...widget.children,
              ],
            ),
          ),
        ),
      ],
    );

    return ElaraEdgeBackGesture(
      child: AnimatedBuilder(
        animation: _controller,
        child: scrollView,
        builder: (context, child) {
          // The controller has no scroll view attached on its very first build
          // pass, before the CustomScrollView below lays out; reading offset then
          // throws. Treat that first frame as not-scrolled.
          final offset = _controller.hasClients
              ? _controller.offset.toDouble()
              : 0.0;
          final opacity = _barOpacity(offset);
          // A pushed route is a bare `PageRouteBuilder` (see `elara_route.dart`),
          // which is not a Scaffold, so without this the page painted straight
          // onto the window background: near-black in the light theme, with the
          // title and body copy almost invisible. Every other pushed page goes
          // through `SubPage`, which does wrap in a Scaffold; this one did not.
          return Scaffold(
            backgroundColor: tokens.bgPrimary,
            body: Stack(
              children: [
                // The scrollable content — built once, reused every frame.
                child!,
                // The shared compact bar. Same widget Today uses, so the two
                // cannot drift apart the way the hand-rolled bands did.
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: ElaraCompactBar(
                    title: widget.title,
                    opacity: opacity,
                    titleLeft: widget.back
                        ? ElaraSpacing.md + 40 + ElaraSpacing.sm
                        : ElaraSpacing.lg,
                  ),
                ),
                // Back stays available at rest; only the compact title fades.
                if (widget.back)
                  Positioned(
                    left: ElaraSpacing.md,
                    top: safeTop + 10,
                    child: const ElaraBackButton(size: 40),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
