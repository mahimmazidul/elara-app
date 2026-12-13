import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import '../../data/partner_phases.dart';
import '../../data/ways_copy.dart';
import '../../services/care_recommender.dart';
import '../../theme/elara_theme.dart';
import '../../theme/elara_layout.dart';
import '../../utils/phase_timeline.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../care/partner_topics_screen.dart';
import 'care_suggestions.dart';

/// Asks a child for its intrinsic height at the width it will actually be
/// drawn at, instead of the width its parent offers.
///
/// Why this exists: a card in these rows is a fraction of the row, but
/// `IntrinsicHeight` over the `Row` measures every child at the *row's* width -
/// `RenderConstrainedBox` (`SizedBox`) passes the width straight through to its
/// child's `getMaxIntrinsicHeight`, and `SizedBox` is what gives a card its
/// width. So every paragraph was measured as if it were one line and the
/// tallest card came out far shorter than it needed.
///
/// The visible result was a card whose body was sliced through horizontally
/// mid-word - "Have the grey blanket, kept / warm ready" with "warm ready" cut
/// and then half-faded by the nav ramp. Nothing was truncating: nothing had
/// set `maxLines`, and the card simply had less height than its text.
///
/// `IntrinsicHeight` still picks the tallest card and still stretches the row
/// to it. The only difference is that the number it is given is now the truth.
class MeasuredAtWidth extends SingleChildRenderObjectWidget {
  const MeasuredAtWidth({super.key, required this.width, required super.child});

  /// The width the child will be laid out at - the card's own width.
  final double width;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeasuredAtWidth(width);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeasuredAtWidth).width = width;
  }
}

class _RenderMeasuredAtWidth extends RenderProxyBox {
  _RenderMeasuredAtWidth(this.width);

  double width;

  @override
  double computeMaxIntrinsicHeight(double _) =>
      child?.getMaxIntrinsicHeight(width) ?? 0.0;
}

/// The redesign's "Ways to help": a SectionHeader ("Ways to help" + a "See
/// all" action) over a snap-scroll row of cards, each labelled with where it
/// came from. Solid = something she said or reported. Dashed = an estimate.
/// Below the row: a dots indicator. Tapping a card (or "See all") opens a
/// sheet listing every suggestion (known then rest), general guidance with
/// sources, and an "Open the `<phase>` guide" button. The swipe-to-dismiss
/// interaction is gone - it was an invention, not in the reference.
class ProtoWays extends StatefulWidget {
  const ProtoWays({
    super.key,
    required this.suggestions,
    required this.phaseKey,
    required this.general,
    this.onOpenPhaseGuide,
    this.herCards = const [],
    this.herFirst = true,
  });

  final List<CareSuggestion> suggestions;
  final String phaseKey;
  final List<CareSuggestion> general;
  final VoidCallback? onOpenPhaseGuide;

  /// Cards that came from her - preferences, what she logged recently. They
  /// keep the solid card, because they are the only ones the app can honestly
  /// say she told us. Where they sit is [herFirst]'s decision.
  final List<CareSuggestion> herCards;

  /// Whether her own cards lead.
  ///
  /// In a phase they do: she said she wants a hot water bag, and that is more
  /// hers than a page about the luteal phase. In a *mode* they must not, and
  /// this was the difference between the contraception row saying "the bleeding
  /// is not a cycle" first and it saying "have the grey blanket, kept warm
  /// ready" first - a preference she set months ago outranking the one thing
  /// the screen exists to explain today.
  final bool herFirst;

  @override
  State<ProtoWays> createState() => _ProtoWaysState();
}

/// How much of the row one card takes, as a fraction of the row's width.
///
/// A *ratio*, deliberately, and not `min(ratio, cap)`. The redesign expresses
/// this as `w-[84%] max-w-[330px]`, which is a media-query idiom: on the web the
/// cap only binds on a container wide enough to have one, and the layout is
/// described the same way at every size. Ported literally into Flutter, a cap
/// makes the card stop being a fraction of the screen on anything wider than
/// ~417dp: on a tablet or in landscape it silently becomes a 300px constant and
/// the row no longer matches the design the user is comparing against.
///
/// 84%, as the prototype's `w-[84%]` says, and *centred* - so the card before
/// and the card after both show a sliver at the edges.
///
/// It was 72% aligned to the left gutter, which put a whole quarter of the next
/// card on screen, clipped hard by the display edge. On this phone that read as
/// each card being chopped in half rather than as a row you can move - the
/// report was "half broken of each item of ways to help". Centring the selected
/// card and showing a narrow sliver of its neighbours is how a card row is drawn
/// on a modern home screen: the cut edges are small enough to be obviously
/// deliberate, and the card you are reading is whole.
const double kWaysCardRatio = 0.84;

/// The ratio the cards are *laid out* with.
///
/// 0.84 centred leaves ~8% of a 393dp screen on each side, which was fine for
/// the short suggestion lines the row shipped with. With the written sets the
/// body copy is longer and the right edge of the card - and the words inside it
/// - was being cut by the display edge: "family o", "estimate fr". The card is
/// the thing that must survive, not the sliver of its neighbour, so it is
/// narrower than the prototype's 84% and the bleed inside it carries real
/// padding. The peek is still there, just honest.
const double kWaysCardReadableRatio = 0.78;

/// The gap between cards, and the only other number the row arithmetic needs.
const double kWaysCardGap = 12;

/// The distance from one card's left edge to the next: a card plus a gap.
///
/// This is the *only* thing a swipe moves by, and it is derived from the row's
/// own width rather than read from a constant, so a card that is 78% of a 393dp
/// phone and a card that is 78% of an 800dp tablet both move by exactly one card.
/// Everything that used to recompute this from [kWaysCardRatio] and hope it
/// matched the widget - the physics, the dot index, the settle - now asks here.
double waysCardPitch(double rowWidth) {
  // The pitch must be the card that was *actually laid out*, or the snap drifts
  // a few dp per card and the tenth flick parks between two. That is why this
  // asks [rowCardWidth] rather than repeating its arithmetic: it carries a floor
  // and a ceiling, so on a tablet - where the card stops growing - the pitch has
  // to stop with it, or the row snaps to points that are not card edges.
  return rowCardWidth(rowWidth, ratio: kWaysCardReadableRatio) + kWaysCardGap;
}

/// The two card rows, addressable. See the note on the ways row.
const Key waysRowKey = Key('ways-row');
const Key avoidRowKey = Key('avoid-row');

/// How long a row takes to settle onto a card edge after a flick.
const Duration kWaysSnapDuration = Duration(milliseconds: 260);

/// Settles a card row on a card edge.
///
/// The rows used `PageScrollPhysics`, which pages by *viewport* - it snaps to
/// multiples of the visible width, not to the width of a card. Here a card is
/// 72% of the viewport, so every flick carried the row past the card it was
/// meant to show: the first card ended up almost entirely off the left edge and
/// the next one was cut in half by the right edge, which is the "goes way too
/// much to the left, not readable properly" report. The dots said card 2 while
/// the screen showed a seam between cards 1 and 2.
///
/// This snaps to `card + gap` steps - the actual pitch of the row - so one
/// swipe lands with a card flush to the gutter and the next one peeking, every
/// time. It also clamps to the scroll extent, so the last card cannot park
/// itself under the right edge.
void snapCardsToNearest(ScrollController controller, ScrollMetrics metrics) {
  if (!controller.hasClients) return;
  final step = metrics.viewportDimension * kWaysCardRatio + kWaysCardGap;
  if (step <= 0) return;
  var target = (metrics.pixels / step).round() * step;
  target = target.clamp(metrics.minScrollExtent, metrics.maxScrollExtent);
  if ((metrics.pixels - target).abs() < 1) return;
  controller.animateTo(
    target,
    duration: kWaysSnapDuration,
    curve: Curves.easeOutCubic,
  );
}

/// A snapping physics for a card row whose cards are narrower than the row.
///
/// Both rows used `PageScrollPhysics`, which pages by *viewport*: it snaps to
/// multiples of the visible width, not to the width of a card. A card here is
/// 72% of the viewport, so every flick carried the row past the card it was
/// meant to show - the first card ended almost entirely off the left edge, the
/// next was cut in half by the right edge, and the dots said card 2 while the
/// screen showed a seam between cards 1 and 2. That is the "it goes way too
/// much to the left, not readable properly" report.
///
/// Snapping in the physics, rather than animating from a scroll notification,
/// is what makes it deterministic: the ballistics own the settle, so there is
/// no callback timing to get wrong, a slow nudge and a hard flick both behave,
/// and a test can assert the resting offset. An earlier attempt snapped from
/// `ScrollEndNotification` and never fired at all - the row settled wherever
/// the thumb left it, 115px off any card edge.
///
/// The step is `card + gap`, the row's actual pitch, so one swipe always lands
/// with a whole card at the gutter and the next one peeking.
class CardSnapPhysics extends ScrollPhysics {
  const CardSnapPhysics({
    super.parent,
    this.pitch = 0,
    this.ratio = kWaysCardRatio,
    this.gap = kWaysCardGap,
  });

  /// The pitch the row was actually laid out with, handed in by the builder.
  ///
  /// Without it this class had to work the card out from
  /// `position.viewportDimension`, which is not the width the cards were sized
  /// from - the row sits in a container two bleeds wider than the reading
  /// column. At 2x text scale the difference was enough that one fling moved a
  /// third of a card. When it is 0 (a row that has not been built yet) the old
  /// arithmetic is still the best available answer.
  final double pitch;

  /// How much of the viewport one card takes.
  final double ratio;

  /// The space between two cards.
  final double gap;

  @override
  CardSnapPhysics applyTo(ScrollPhysics? ancestor) => CardSnapPhysics(
    parent: buildParent(ancestor),
    pitch: pitch,
    ratio: ratio,
    gap: gap,
  );

  /// Pixels per second that mean "she meant to move a card" rather than "she
  /// nudged it". Above this the row advances a whole card; below it, the row
  /// settles on the nearest edge, so a small drag can also put it back.
  static const double _kCardFling = 300;

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Out of bounds is the parent's business: it knows how to clamp and how to
    // spring back from an overscroll.
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    // The pitch comes from the row's width, the same function the layout uses.
    // It used to be `viewport * ratio + gap` here and `fullWidth * ratio` in the
    // builder, and the two disagreed by the shadow allowance - so every snap
    // landed 8dp short of the card edge it was aiming for.
    final step = pitch > 0
        ? pitch
        : waysCardPitch(position.viewportDimension) *
                  (ratio == kWaysCardRatio ? 1 : ratio / kWaysCardRatio) +
              (gap - kWaysCardGap);
    if (step <= 0) return super.createBallisticSimulation(position, velocity);

    final page = position.pixels / step;
    double target;
    if (velocity.abs() < _kCardFling) {
      // A nudge: settle on the nearest edge, either direction.
      target = page.roundToDouble() * step;
    } else {
      // A flick: one whole card from the card the drag started on, so a fast
      // swipe can never park between two cards.
      final from = velocity > 0 ? page.floorToDouble() : page.ceilToDouble();
      target = (from + (velocity > 0 ? 1 : -1)) * step;
    }
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    // `precisionErrorTolerance` comes from physics.dart, which this
    // package does not re-export; the engine's own scroll tolerance is the
    // same 1e-3 it is defined as.
    if ((target - position.pixels).abs() < 0.001) {
      return super.createBallisticSimulation(position, velocity);
    }
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: toleranceFor(position),
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

class _ProtoWaysState extends State<ProtoWays> {
  final _controller = ScrollController();
  int _index = 0;

  /// Her own cards, then the published ones.
  ///
  /// A single list, built once per build, because everything downstream - the
  /// dot count, the clamp on the index, the sheet - has to agree on how many
  /// cards there are. Passing two lists around and concatenating them in three
  /// places is how the dots and the cards drifted apart before.
  /// Dots to draw: one per card, compressed to seven when there are more.
  int get _dotCount => _items.length <= 7 ? _items.length : 7;

  /// Whether dot [i] stands for the card currently in view.
  bool _dotIsActive(int i) =>
      _items.length <= 7 ? i == _index : i == (_index * 7 ~/ _items.length);

  List<CareSuggestion> get _items => widget.herFirst
      ? [...widget.herCards, ...widget.suggestions]
      : [...widget.suggestions, ...widget.herCards];

  /// The card pitch this row was *built* with.
  ///
  /// The snap cannot ask the scroll position: the row sits in a container two
  /// bleeds wider than the reading column, so `viewportDimension` is wider than
  /// the width the cards were actually laid out on and the pitch worked out from
  /// it is wrong. On a large text scale wrong enough that one fling moved a
  /// third of a card. The builder below has the exact number, so it hands it
  /// over instead of it being recomputed from something adjacent.
  double _pitch = 0;

  /// The prototype computes the current card from `scrollLeft / (cardWidth +
  /// gap)` on scroll. A ListView has no page index of its own, so the dots
  /// follow the same arithmetic.
  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final offset = position.pixels;
    // The same number the row lays the cards out with and the physics snaps
    // to. These were three separate copies of one pitch, which is how the dots
    // and the cards came to disagree.
    final width = _pitch > 0
        ? _pitch
        : waysCardPitch(position.viewportDimension);
    final next = (offset / width).round().clamp(0, _items.length - 1);
    if (next != _index) setState(() => _index = next);
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    // There is always something here now: every phase and every mode has its
    // own written set, so an empty row is a bug rather than a first-run state.
    // The old message told her to go and add preferences before the screen
    // would have anything to say, which was true when the row only knew how to
    // repeat her own answers back.
    if (_items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProtoSectionHeader(
          title: 'Ways to help',
          action: 'See all',
          onAction: () => _openSheet(context),
        ),
        const SizedBox(height: ElaraSpacing.md),
        // A snap-scroll row where the next card peeks in, which is the
        // prototype's `w-[84%] max-w-[330px]` inside `snap-x snap-mandatory`.
        // A full-width PageView showed exactly one card with nothing visible
        // beside it, so the row read as "there is one suggestion" and the
        // swipe was undiscoverable — which is what "why single item?" was.
        // The row is FULL-BLEED, as the prototype's is. In `Ways.tsx` the
        // scroller is `-mx-6 ... px-6`: it cancels the page padding, so the
        // next card is clipped by the *screen edge*, not by the gutter, and
        // there is a whole card-width of it showing. Inside the padded column
        // it was clipped 24dp short of the edge, which reads as a cropped
        // artefact rather than "there is more this way" - the row looked like
        // one card with a torn edge, which is the "it shows one" report.
        //
        // Padding on the *outside* gives `MediaQuery.padding`, which is the
        // page gutter the redesign uses. Taking it back with `-` margins (the
        // web's `-mx-6`) puts the cards edge to edge, and the inner `+`
        // restores the first card's alignment with the headings above it.
        LayoutBuilder(
          builder: (context, constraints) {
            final bleed = ElaraSpacing.pageInsets(context).left;
            // The column's own width, not the window's.
            //
            // This was `MediaQuery.sizeOf(context).width`, which is the
            // *screen* - so on a window wider than the readable column (a
            // tablet, split screen, or any wide layout) the row drew itself
            // wider than the space it lived in. Measured at 800dp the card came
            // out at 54% of the row while the code asked for 84%, because the
            // row had been sized against a screen it did not occupy. The row
            // bleeds to the *column*'s edge, which is what it is allowed to do;
            // the screen is not its business.
            // The screen's width, which is what the row bleeds across.
            // `constraints.maxWidth` is the padded column instead, and sizing
            // the card off that made it narrower than the design's fraction of
            // the screen.
            // The row's own allowance, not the window's: a card row is capped
            // tighter than the screen on a wide window, so this is where it
            // bleeds to.
            final fullWidth = ElaraLayout.of(context).rowMaxWidth;
            // The row is one card per page, snapped. A `PageView` gave exactly
            // that and nothing more; the peek comes from the card being 84% of
            // the width and centred, so a sliver of each neighbour shows.
            // A few dp of tracking back, for the shadow the raised tone paints:
            // a card's paint extends a little past its box, and the sliver left
            // at the display edge has to stay a sliver rather than becoming a
            // card chopped by the glass. Padding alone only moves the box; this
            // narrows the thing that has width.
            // Sized off the *screen*, so the card is the same fraction of the
            // display at any width. The 8 is the shadow allowance, shared with
            // [waysCardPitch] so the snap and the layout cannot disagree.
            // A fraction of the row with a floor and a ceiling, so it is a card
            // on a 320dp phone and still a card on a 1024dp tablet. 84% of a
            // tablet would be one card filling the screen, which stops being a
            // row at all.
            final cardWidth = rowCardWidth(
              fullWidth,
              ratio: kWaysCardReadableRatio,
            );
            // Handed to the settle, so snap and layout are one number.
            _pitch = cardWidth + kWaysCardGap;
            // The visible box is the space this row was actually given, not the
            // screen. On a phone those are the same number; inside a centred
            // readable column (a tablet, split screen, or this row's own test
            // harness) the screen is wider than the column, and sizing the box
            // to the screen pushed the row off to the right - measured at
            // 800dp the first card finished 70dp past the right edge. The
            // screen is used above only for the card's fraction, which is what
            // "84% of the width" means.
            return Transform.translate(
              offset: Offset(-bleed, 0),
              child: SizedBox(
                width: constraints.maxWidth + bleed * 2,
                // The height is intrinsic: the tallest card decides.
                //
                // This replaces a fixed 284 (which left ~90dp of dead space
                // when the body was one line) and three successive attempts to
                // *calculate* the height with a TextPainter, every one of which
                // under-counted and overflowed by 1, then 23, then 55 pixels.
                // The arithmetic was the problem: it had to mirror padding,
                // gaps, a narrower detail column and a scaling footer by hand,
                // and drifted from the widget every time.
                //
                // `IntrinsicHeight` over a `Row` has no such gap - it asks the
                // children. It could not be used over the previous
                // `ListView`, because `IntrinsicHeight` cannot wrap a
                // `LayoutBuilder` and a viewport cannot report an intrinsic
                // size; a Row can, and five cards is nothing to lay out.
                // The row is a plain scroll view with a snapping physics - see
                // [CardSnapPhysics], which lands on an exact multiple of the
                // card pitch. A `PageView` is the textbook answer and is what
                // the framework's own carousels use, but it needs a fixed
                // height and these cards answer their own; a fixed height is
                // what left dead space on a one-line body.
                //
                // The bug behind "the second swipe blocks some of it" was that
                // the snap step and the layout step were two different numbers,
                // and the snap's was derived from the viewport rather than from
                // the card. Both come from one `_pitch` now.
                child: IntrinsicHeight(
                  child: SingleChildScrollView(
                    key: waysRowKey,
                    controller: _controller,
                    scrollDirection: Axis.horizontal,
                    // The physics owns the settle - see [CardSnapPhysics]. It
                    // is fed the pitch the builder laid the cards out with, so
                    // "one swipe, one whole card" is exact rather than close.
                    physics: CardSnapPhysics(pitch: _pitch),
                    // `bleed` in from the display edge on both sides: a card
                    // scrolled to the end now stops with air around it instead
                    // of its last word running into the bezel.
                    padding: EdgeInsets.only(
                      left: bleed * 2,
                      right: bleed * 2 + kWaysCardGap,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final suggestion in _items)
                          Padding(
                            padding: const EdgeInsets.only(right: kWaysCardGap),
                            // [MeasuredAtWidth]: a card is a fraction of the
                            // row, but `IntrinsicHeight` measures each child at
                            // the row's width - so without this every paragraph
                            // counts as one line and the row is sized too
                            // short. That is what sliced a card's last line in
                            // half. See the class for the whole story.
                            child: MeasuredAtWidth(
                              width: cardWidth,
                              child: SizedBox(
                                width: cardWidth,
                                child: _WayCard(
                                  suggestion: suggestion,
                                  phaseKey: widget.phaseKey,
                                  onTap: () => _openSheet(context),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        if (_items.length > 1) ...[
          const SizedBox(height: ElaraSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Capped at seven.
                //
                // One dot per card is right while the row holds a handful. The
                // written sets are five or six cards, her own add up to two -
                // and eleven 6dp dots across a 393dp row read as a dotted rule
                // rather than a position. Past seven the indicator shows a
                // proportional window, which is what a carousel does, so it
                // still answers "roughly where am I" without the row of noise.
                for (var i = 0; i < _dotCount; i++)
                  Container(
                    width: _dotIsActive(i) ? 22 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: _dotIsActive(i)
                          ? tokens.textPrimary
                          : tokens.textSecondaryStrong.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _openSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WaysSheet(
        suggestions: _items,
        general: widget.general,
        phaseKey: widget.phaseKey,
        onOpenPhaseGuide: widget.onOpenPhaseGuide,
      ),
    );
  }
}

class _WayCard extends StatelessWidget {
  const _WayCard({
    required this.suggestion,
    required this.phaseKey,
    required this.onTap,
  });

  final CareSuggestion suggestion;
  final String phaseKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final known = suggestion.basis.isKnown;
    final tint = tokens.phaseFill(phaseKey);
    final isPhase = suggestion.basis == CareBasis.phase;

    // Three looks, and the third is the one that was missing.
    //
    // `known` - she said it - keeps the lifted white card.
    //
    // Everything else used to be `dashed`, a 1px dotted grey ring with an
    // unfilled 40dp circle where the icon goes. That was meant to say "this is
    // an estimate, not a fact", and it does read that way when one card out of
    // five is dashed. In a pregnancy, a loss or on contraception *every* card is
    // content rather than her answers, so the whole row came out in dashed grey
    // boxes with empty icon circles - which is exactly what "when paused their
    // ways to help boxes aren't properly designed" was looking at. It looked
    // like five placeholders waiting for data.
    //
    // A card of published content is not a placeholder, so it gets a real
    // surface and a real tinted icon, and the footer carries the citation. The
    // dashed ring survives only where it still means something: a card that was
    // inferred from the phase estimate rather than read from her records.
    final dashed = !known && isPhase && suggestion.source == null;
    final tinted = known || !dashed;

    return ProtoCard(
      tone: known
          ? ProtoCardTone.raised
          : (dashed ? ProtoCardTone.dashed : ProtoCardTone.flat),
      // 22, not 24: measuring a 390dp portrait screenshot gives a card
      // 328dp wide with text inset ~22dp. At 24 the body lost a line and
      // clipped earlier than the prototype's does.
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tinted ? tint.withValues(alpha: 0.18) : null,
                  borderRadius: BorderRadius.circular(20),
                  border: tinted
                      ? null
                      : Border.all(color: tokens.divider, width: 1),
                ),
                child: Icon(
                  iconFor(suggestion.kind),
                  size: 20,
                  color: tinted
                      ? tokens.phaseText(phaseKey)
                      : tokens.textSecondaryStrong,
                ),
              ),
              if (suggestion.detail != null) ...[
                const SizedBox(width: ElaraSpacing.sm),
                Flexible(
                  child: Text(
                    suggestion.detail!,
                    style: type.caption(tokens.textSecondaryStrong, size: 12),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: ElaraSpacing.lg),
          // Nothing here truncates.
          //
          // This used to be: title maxLines 2 with an ellipsis, and the body in
          // an `Expanded` with maxLines 2 and another ellipsis, all inside a
          // fixed 284 card. The result on a real phone was every title ending
          // in a dotted "…" ("A quiet check-in about the breast …"), the body
          // cut mid-clause ("A quick question in passi…"), and - because
          // `Expanded` hands the body the *remaining* height rather than the
          // height it needs - a dead hole between the body and the footer where
          // a one-line body sat above ~90dp of nothing.
          //
          // The card now sizes to its content, so the text is whatever it is and
          // the row's cross-axis stretch is what keeps the cards equal height.
          // Nothing is hidden from her, which was the standing instruction:
          // "box should not cut texts".
          Text(
            suggestion.title,
            style: type.displayHeading(tokens.textPrimary, size: 22),
          ),
          const SizedBox(height: ElaraSpacing.xs),
          Text(
            suggestion.body,
            style: type.caption(tokens.textSecondaryStrong, size: 13.5),
          ),
          // Same rule as the avoid card: a minimum gap, no `Spacer`. Matching
          // the tallest card in the row used to dump all the slack into a hole
          // between the body and the footer of every shorter card.
          const SizedBox(height: ElaraSpacing.lg),
          Container(
            margin: const EdgeInsets.only(top: 0),
            child: Row(
              children: [
                Icon(
                  known ? ElaraIcons.confirmed : ElaraIcons.observation,
                  size: 15,
                  color: isPhase
                      ? tokens.phaseText(phaseKey)
                      : tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.xs),
                Expanded(
                  child: Text(
                    // The item's own source where it has one - "NHS · Period
                    // pain", "WHO · Family planning" - and only otherwise the
                    // basis. A card that cites beats a card that says "Just a
                    // general idea", and it is the honest label for content
                    // that was written rather than inferred.
                    suggestion.source ?? suggestion.basis.label,
                    style: type.caption(
                      isPhase
                          ? tokens.phaseText(phaseKey)
                          : tokens.textSecondaryStrong,
                      size: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WaysSheet extends StatelessWidget {
  const _WaysSheet({
    required this.suggestions,
    required this.general,
    required this.phaseKey,
    this.onOpenPhaseGuide,
  });

  final List<CareSuggestion> suggestions;
  final List<CareSuggestion> general;
  final String phaseKey;
  final VoidCallback? onOpenPhaseGuide;

  @override
  Widget build(BuildContext context) {
    // The sheet follows the app theme, like the redesign's Sheet (`bg-card`).
    // It used to force `ElaraPalette.light` so its ink matched a hardcoded
    // cream surface - which is why in LIGHT mode the heading came out near
    // black on cream and in DARK mode the body text came out pale on cream.
    // Both halves were wrong; the surface and the ink now come from the same
    // palette, so they cannot disagree again.
    final tokens = context.elara;
    final type = context.type;
    final isCycle = ElaraTheme.isCyclePhase(phaseKey);
    final phaseLabel = isCycle ? phaseLabelForKey(phaseKey) : null;

    final known = suggestions.where((s) => s.basis.isKnown).toList();
    final rest = suggestions.where((s) => !s.basis.isKnown).toList();

    // The sheet is `isScrollControlled`, so without a ceiling it grows to its
    // content and runs off the bottom of the phone: the list was cut off at "A
    // suggestion, not a forecast", and the SingleChildScrollView inside it had
    // nothing to scroll because it had already been handed its full height.
    // Capping the height makes the inner scroll view the part that gives.
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      child: Container(
        decoration: BoxDecoration(
          // The sheet surface follows the theme, as the redesign's Sheet does
          // with `bg-card`. It used to be a hardcoded cream: the text used
          // theme colours, so in dark mode the result was near-white text on
          // white paper - the "why is this like this in darkmode" report.
          color: tokens.bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: ElaraSpacing.sm),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.textSecondaryStrong.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: ElaraSpacing.md),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.xl),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ways to help today',
                      // `displayHeading` defaults to 22 at w600, which is this
                      // page's biggest type after the hero and reads as a
                      // shout for a sheet title. 20/w500 is the prototype's
                      // sheet scale.
                      style: type.displayHeading(tokens.textPrimary, size: 20),
                    ),
                  ),
                  // The prototype's close is a small muted glyph, not a
                  // full-size IconButton: at 48dp it dominated the header and
                  // pushed the title onto two lines.
                  IconButton(
                    iconSize: 20,
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Close',
                    color: tokens.textSecondaryStrong,
                    icon: const Icon(ElaraIcons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: ElaraSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: ElaraSpacing.xl,
                vertical: ElaraSpacing.sm,
              ),
              child: Text(
                'Solid cards are things she told you or reported. Dashed ones '
                'are estimates.',
                style: type.caption(tokens.textSecondaryStrong),
              ),
            ),
            const SizedBox(height: ElaraSpacing.md),
            // Flexible, not just the ConstrainedBox above: inside a min-size
            // Column a plain child is given unbounded height, so this scroll
            // view sized to its content and could never scroll — the list was
            // cut off and the rest of the sheet was unreachable. Flexible
            // bounds it to what the header leaves.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  ElaraSpacing.xl,
                  0,
                  ElaraSpacing.xl,
                  ElaraSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final s in [...known, ...rest]) ...[
                      _SheetItem(suggestion: s, phaseKey: phaseKey),
                      const SizedBox(height: ElaraSpacing.md),
                    ],
                    if (general.isNotEmpty) ...[
                      const SizedBox(height: ElaraSpacing.sm),
                      ElaraOverline('General guidance, with sources'),
                      const SizedBox(height: ElaraSpacing.md),
                      for (final g in general) ...[
                        _GeneralItem(suggestion: g, phaseKey: phaseKey),
                        const SizedBox(height: ElaraSpacing.lg),
                      ],
                    ],
                    Text(
                      'A suggestion, not a forecast. What she says matters more '
                      'than what the calendar says.',
                      style: type.caption(tokens.textSecondaryStrong),
                      textAlign: TextAlign.center,
                    ),
                    if (isCycle && onOpenPhaseGuide != null) ...[
                      const SizedBox(height: ElaraSpacing.lg),
                      ProtoButton(
                        variant: ProtoButtonVariant.phase,
                        onPressed: onOpenPhaseGuide!,
                        child: Text('Open the $phaseLabel guide'),
                      ),
                    ],
                    // The other half of the question. "Ways to help" is about
                    // this week; contraception, bathing, a loss and the weeks
                    // after a birth are not, and they were unreachable from
                    // here.
                    const SizedBox(height: ElaraSpacing.sm),
                    ProtoButton(
                      variant: ProtoButtonVariant.secondary,
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(
                          context,
                        ).push(PartnerTopicsScreen.route(context));
                      },
                      child: const Text('More for you, by topic'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetItem extends StatelessWidget {
  const _SheetItem({required this.suggestion, required this.phaseKey});
  final CareSuggestion suggestion;
  final String phaseKey;

  @override
  Widget build(BuildContext context) {
    // Same palette as the sheet this sits inside. Forcing the light palette
    // here made the inner rows disagree with the surface the moment the
    // surface became themed.
    final tokens = context.elara;
    final type = context.type;
    final known = suggestion.basis.isKnown;
    final isPhase = suggestion.basis == CareBasis.phase;
    final accent = isPhase
        ? tokens.phaseText(phaseKey)
        : tokens.textSecondaryStrong;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: known ? tokens.bgCard : null,
        border: known ? null : Border.all(color: tokens.divider),
        borderRadius: BorderRadius.circular(ElaraRadii.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                known ? ElaraIcons.confirmed : ElaraIcons.observation,
                size: 14,
                color: accent,
              ),
              const SizedBox(width: ElaraSpacing.xs),
              Flexible(
                child: Text(
                  suggestion.basis.label,
                  style: type.caption(accent, size: 12),
                ),
              ),
              if (suggestion.detail != null) ...[
                const SizedBox(width: ElaraSpacing.xs),
                // Flexible, not a bare Text. The detail is now the citation -
                // "NHS · Period pain" - rather than a short weather hint, and a
                // fixed-width child beside a Flexible one overflows the row by
                // about a pixel as soon as the string outgrows the space left.
                // The sheet capture caught it at 300dp wide.
                Flexible(
                  child: Text(
                    '· ${suggestion.detail}',
                    style: type.caption(tokens.textSecondaryStrong, size: 12),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: ElaraSpacing.sm),
          Text(
            suggestion.title,
            style: type.displayHeading(tokens.textPrimary, size: 21),
          ),
          const SizedBox(height: ElaraSpacing.xs),
          Text(
            suggestion.body,
            style: type.caption(tokens.textSecondaryStrong, size: 13.5),
          ),
        ],
      ),
    );
  }
}

class _GeneralItem extends StatelessWidget {
  const _GeneralItem({required this.suggestion, required this.phaseKey});
  final CareSuggestion suggestion;
  final String phaseKey;

  @override
  Widget build(BuildContext context) {
    // Same palette as the sheet this sits inside. Forcing the light palette
    // here made the inner rows disagree with the surface the moment the
    // surface became themed.
    final tokens = context.elara;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          suggestion.title,
          style: type.bodyStrong(tokens.textPrimary, size: 16.5),
        ),
        const SizedBox(height: ElaraSpacing.xs),
        Text(
          suggestion.body,
          style: type.caption(tokens.textSecondaryStrong, size: 13.5),
        ),
        if (suggestion.source != null) ...[
          const SizedBox(height: ElaraSpacing.sm),
          ProtoBadge(suggestion.source!),
        ],
      ],
    );
  }
}

/// "Ways to avoid": the same row, drawing from the phase guide's skip list.
///
/// This is the second row the plan called for and that was described in
/// summaries but never written. It is a sibling of "Ways to help" on purpose -
/// same card, same width ratio, same peek, same snap - because the two are a
/// pair: what to do, and what not to. It reads the items from
/// `PartnerPhase.skip` via `partnerAvoidFor`, so the phase guide and this row
/// cannot drift apart.
///
/// Renders nothing at all when the phase has no skip list (a paused cycle, or
/// an unknown phase), rather than showing an empty header.
class ProtoAvoid extends StatefulWidget {
  const ProtoAvoid({super.key, required this.phaseKey, this.onSeeAll});

  final String phaseKey;
  final VoidCallback? onSeeAll;

  @override
  State<ProtoAvoid> createState() => _ProtoAvoidState();
}

class _ProtoAvoidState extends State<ProtoAvoid> {
  final _controller = ScrollController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final width = waysCardPitch(position.viewportDimension);
    final items = waysAvoidItems(widget.phaseKey);
    if (items.isEmpty) return;
    final next = (position.pixels / width).round().clamp(0, items.length - 1);
    if (next != _index) setState(() => _index = next);
  }

  @override
  Widget build(BuildContext context) {
    final items = waysAvoidItems(widget.phaseKey);
    if (items.isEmpty) return const SizedBox.shrink();

    final tokens = context.elara;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProtoSectionHeader(
          title: 'Ways to avoid',
          action: widget.onSeeAll == null ? null : 'See all',
          onAction: widget.onSeeAll,
        ),
        const SizedBox(height: ElaraSpacing.md),
        Builder(
          builder: (context) {
            final bleed = ElaraSpacing.pageInsets(context).left;
            // Same row allowance and the same card arithmetic as the help row,
            // so the two rows stay identical in geometry at every window size -
            // which is what "ways to avoid is totally okay" was comparing.
            final fullWidth = ElaraLayout.of(context).rowMaxWidth;
            final cardWidth = rowCardWidth(
              fullWidth,
              ratio: kWaysCardReadableRatio,
            );
            return Transform.translate(
              offset: Offset(-bleed, 0),
              // The scroll view is `fullWidth + bleed * 2` wide, because it
              // carries that much padding so a card can rest clear of the
              // display edge. Sizing this box to `fullWidth` gave the row LESS
              // width than its own horizontal padding, so the first card was
              // laid out entirely outside the viewport: one card's worth of
              // empty space on the left (the orange box in the report), the
              // card cut off at the right, and the height computed from a card
              // nobody could see - which is the other orange box, the empty
              // row. The help row above already used `constraints.maxWidth +
              // bleed * 2`; these two rows are supposed to be identical.
              child: SizedBox(
                width: fullWidth + bleed * 2,
                // Same intrinsic-height approach as ProtoWays: the tallest
                // card decides, no arithmetic.
                child: IntrinsicHeight(
                  // Only the dots listen now: the settle is `CardSnapPhysics`'
                  // job, so there is no callback racing the ballistics.
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _onScroll();
                      return false;
                    },
                    child: SingleChildScrollView(
                      key: avoidRowKey,
                      controller: _controller,
                      scrollDirection: Axis.horizontal,
                      // Same snap as the help row - this row is the one the
                      // user says behaves correctly, and the only difference
                      // was the card count, so it keeps identical physics.
                      physics: const CardSnapPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      padding: EdgeInsets.only(
                        left: bleed * 2,
                        right: bleed * 2 + kWaysCardGap,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final item in items)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: kWaysCardGap,
                              ),
                              // Same measurement fix as the help row: measure a
                              // card at its own width, not the row's.
                              child: MeasuredAtWidth(
                                width: cardWidth,
                                child: SizedBox(
                                  width: cardWidth,
                                  child: _AvoidCard(
                                    item: item,
                                    phaseKey: widget.phaseKey,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        if (items.length > 1) ...[
          const SizedBox(height: ElaraSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < items.length; i++)
                  Container(
                    width: i == _index ? 22 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i == _index
                          ? tokens.textPrimary
                          : tokens.textSecondaryStrong.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The avoid card: the help card's shape, with a "not this" mark instead of a
/// kind icon.
///
/// The icon and the word "Avoid" are the only differences. That is deliberate:
/// two rows that look like different components read as two unrelated lists,
/// and the pairing is the whole point of putting them together.
class _AvoidCard extends StatelessWidget {
  const _AvoidCard({required this.item, required this.phaseKey});

  final PartnerAvoid item;
  final String phaseKey;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;

    return ProtoCard(
      tone: ProtoCardTone.raised,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.danger.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  ElaraIcons.close,
                  size: 20,
                  color: tokens.dangerText,
                ),
              ),
              const SizedBox(width: ElaraSpacing.sm),
              Flexible(
                child: Text(
                  'Avoid',
                  style: type.caption(tokens.dangerText, size: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.lg),
          // No maxLines: same rule as the help cards, nothing truncates.
          Text(
            item.title,
            style: type.displayHeading(tokens.textPrimary, size: 22),
          ),
          if (item.body.isNotEmpty) ...[
            const SizedBox(height: ElaraSpacing.xs),
            Text(
              item.body,
              style: type.caption(tokens.textSecondaryStrong, size: 13.5),
            ),
          ],
          // No `Spacer`. With equal-height cards the slack from the tallest one
          // lands in every shorter card, and a `Spacer` puts all of it *under*
          // the body - a blank block between the last line and the footer that
          // reads as content that failed to render. The gap is a plain minimum
          // distance instead; any extra height collects at the bottom edge of
          // the card, which looks like padding rather than a hole.
          const SizedBox(height: ElaraSpacing.lg),
          Container(
            margin: const EdgeInsets.only(top: 0),
            child: Row(
              children: [
                Icon(
                  ElaraIcons.observation,
                  size: 15,
                  color: tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.xs),
                Expanded(
                  child: Text(
                    'From the phase guide',
                    style: type.caption(tokens.textSecondaryStrong, size: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "From the kitchen": the phase guide's food list, on Today.
///
/// The guide has carried a per-phase food list (Bengali home cooking, with a
/// reason for each) all along, but it was only reachable by opening the guide.
/// The request was for food to be on the home screen, so this surfaces the same
/// list - same source, `PartnerPhase.foods`, so the two cannot disagree.
///
/// A vertical list rather than a swipe row on purpose: it is the third
/// horizontal scroller the page would have, and three rows that all swipe the
/// same way is a gesture the page cannot teach. Food is reference material, not
/// a decision, so it reads better as a short list.
class ProtoFoods extends StatelessWidget {
  const ProtoFoods({super.key, required this.phaseKey});

  final String phaseKey;

  @override
  Widget build(BuildContext context) {
    final phase = partnerPhaseFor(phaseKey);
    if (phase == null || phase.foods.isEmpty) return const SizedBox.shrink();

    final tokens = context.elara;
    final type = context.type;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ProtoSectionHeader(title: 'From the kitchen'),
        // This card is the phase guide's *meal* list. The snack for today is a
        // card in "Ways to help" above (the phase's food suggestion), and
        // looking for it here is a reasonable thing to have done - hence the
        // one line that says where it is. Nothing is duplicated: both read
        // their own single source, and neither restates the other.
        const SizedBox(height: ElaraSpacing.xs),
        Text(
          'Meals for this phase. Today\'s snack is the food card in Ways to '
          'help.',
          style: type.caption(tokens.textSecondaryStrong),
        ),
        const SizedBox(height: ElaraSpacing.md),
        ProtoCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final food in phase.foods) ...[
                Text(
                  food.name,
                  style: type.subtitle(tokens.textPrimary, size: 15),
                ),
                const SizedBox(height: 2),
                Text(food.why, style: type.caption(tokens.textSecondaryStrong)),
                // No rules between the foods: "No need for these lines".
                //
                // They were hairlines, then spaced hairlines, and the note
                // either way was that the card read as a table. The gap alone
                // groups the rows, which is what the rest of the app does.
                if (food != phase.foods.last)
                  const SizedBox(height: ElaraSpacing.lg),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
