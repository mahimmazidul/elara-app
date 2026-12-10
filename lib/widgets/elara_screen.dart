import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import '../widgets/icons.dart';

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

    final barHeight = 56 + safeTop;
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
    final headerTop = widget.back ? safeTop + 76 : 12.0;
    final contentBottom = widget.tabbed ? 168 + safeBottom : 56 + safeBottom;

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

    return AnimatedBuilder(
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
              // The compact bar: fades in once the large title has scrolled away.
              // The fade is baked into the background colour's alpha instead of
              // an `AnimatedOpacity`/`Opacity` wrapper — `Opacity` forces a
              // saveLayer on every frame the scroll offset changes, and this
              // bar repaints on every scroll frame. A colour alpha is a plain
              // paint-phase composite with no offscreen buffer.
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: IgnorePointer(
                  ignoring: opacity < 0.01,
                  child: Container(
                    height: barHeight,
                    padding: const EdgeInsets.fromLTRB(
                      ElaraSpacing.lg,
                      0,
                      ElaraSpacing.lg,
                      ElaraSpacing.md,
                    ),
                    // No surface and no rule: the title floats over the content
                    // as it scrolls under it. The 94%-opaque fill was a bar in
                    // all but name ("not a transparent bar, but a line running
                    // the UI" was the report), and the bottom border drew a
                    // hairline straight across the page once the title had
                    // scrolled away. It is a shadow instead - it reads only where
                    // there is something behind it to darken, and it leaves no
                    // edge of its own.
                    //
                    // The fade has to finish *above* the text, not at it.
                    //
                    // A first attempt dropped the ramp to 0.72 at the bar's own
                    // bottom edge. That keeps the ink on a surface only in
                    // theory: a squashed two-stop gradient is not opaque even at
                    // its top, so the row scrolling underneath showed through -
                    // and in the light theme the bar's fill (#F5F2EC) sits over
                    // white rows, so "showed through faintly" was legible as a
                    // ghost of "Preferences" behind "Settings". The 1080x2400
                    // render showed two words stacked on each other.
                    //
                    // So the fill is opaque for the first 70% of the bar - where
                    // the glyphs are - and the last 30% is a short fade-out that
                    // closes the bar into the page with no edge. The ink is on
                    // solid paper for its whole height, and the bar still reads
                    // as film rather than as a filled rectangle.
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          tokens.bgPrimary.withValues(alpha: opacity),
                          tokens.bgPrimary.withValues(alpha: opacity),
                          tokens.bgPrimary.withValues(alpha: 0),
                        ],
                        stops: const [0, 0.7, 1],
                      ),
                    ),
                    // The text has to fade with the bar, not just the gradient
                    // behind it. The gradient's alpha was the only thing
                    // multiplied by `opacity`, so at scroll 0 the compact title
                    // was painted at full strength over the page's large title -
                    // two "Settings" side by side, with a second smaller one on
                    // every screen that uses this scaffold.
                    // Left-aligned, not centred. `Center` put the small title in
                    // the middle of the display while the large title it replaces
                    // is left-aligned in the page gutter, so the word jumped
                    // sideways as the page scrolled - the "goes in the middle"
                    // half of the report. It also wraps once it is on one line
                    // and the bar is narrow; one line, no wrap, so the title can
                    // never be cut in two.
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        widget.title,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: type.display(
                          // Alpha on the ink rather than an Opacity wrapper:
                          // this rebuilds on every scroll frame, and an
                          // `Opacity` would force a saveLayer each time.
                          tokens.textPrimary.withValues(alpha: opacity),
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Back button on pushed pages.
              if (widget.back)
                Positioned(
                  left: ElaraSpacing.md,
                  top: safeTop + 10,
                  child: IgnorePointer(
                    ignoring: opacity < 0.01,
                    // Same fix as the title above: a hidden control must not
                    // paint. IgnorePointer only stops taps, so the circle was
                    // sitting on top of the large title at rest.
                    child: Material(
                      color: tokens.bgCard.withValues(alpha: 0.8 * opacity),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).maybePop(),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: Icon(
                            ElaraIcons.previous,
                            size: 22,
                            color: tokens.textPrimary.withValues(
                              alpha: opacity,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
