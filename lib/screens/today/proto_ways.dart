import 'package:material_ui/material_ui.dart';
import '../../services/care_recommender.dart';
import '../../theme/elara_theme.dart';
import '../../utils/phase_timeline.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import 'care_suggestions.dart';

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
  });

  final List<CareSuggestion> suggestions;
  final String phaseKey;
  final List<CareSuggestion> general;
  final VoidCallback? onOpenPhaseGuide;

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
/// Measured off the redesign running at 393dp: card ~75% of the screen with the
/// next card showing ~17%. The app uses slightly less so a second card is
/// unmistakably there at every size.
const double kWaysCardRatio = 0.72;

/// The gap between cards, and the only other number the row arithmetic needs.
const double kWaysCardGap = 12;

class _ProtoWaysState extends State<ProtoWays> {
  final _controller = ScrollController();
  int _index = 0;

  /// The prototype computes the current card from `scrollLeft / (cardWidth +
  /// gap)` on scroll. A ListView has no page index of its own, so the dots
  /// follow the same arithmetic.
  void _onScroll() {
    if (!_controller.hasClients) return;
    final position = _controller.position;
    final offset = position.pixels;
    // The same constant the row lays the cards out with. These were two
    // separate copies of one number, which is how the dots and the cards came
    // to disagree.
    final width = position.viewportDimension * kWaysCardRatio + kWaysCardGap;
    final next = (offset / width).round().clamp(
      0,
      widget.suggestions.length - 1,
    );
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
    if (widget.suggestions.isEmpty) {
      return Text(
        'Nothing she has told you yet. Add something in Preferences, or '
        'record a symptom, and these become specific to her.',
        style: context.type.caption(tokens.textSecondaryStrong),
      );
    }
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
        Builder(
          builder: (context) {
            final bleed = ElaraSpacing.pageInsets(context).left;
            final fullWidth = MediaQuery.sizeOf(context).width;
            // The row is full-bleed, so the card width is derived from the
            // screen width, and the height from the tallest card at that width.
            final rowHeight = _wayCardHeight(
              context,
              suggestions: widget.suggestions,
              cardWidth: fullWidth * kWaysCardRatio,
            );
            return Transform.translate(
              offset: Offset(-bleed, 0),
              child: SizedBox(
                // The row is wider than its column by the gutter on each
                // side, so the card widths are computed from that width.
                width: fullWidth,
                height: rowHeight,
                // The height comes from _wayCardHeight, measured from the
                // text. The fixed 284 it replaces was half of the dead space:
                // once the body stopped stretching, a one-line body left the
                // card 284 tall with ~90dp of nothing in it.
                //
                // `IntrinsicHeight` is NOT an option here: it cannot wrap the
                // LayoutBuilder below (the framework throws "LayoutBuilder does
                // not support returning intrinsic dimensions"), and trying it
                // took the whole screen down in three test shards.
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // A pure ratio. See kWaysCardRatio for why this must not
                    // carry an upper cap.
                    final cardWidth = constraints.maxWidth * kWaysCardRatio;
                    // The tallest card, measured. This replaces the fixed 284
                    // and the IntrinsicHeight that could not work here.
                    return ListView.builder(
                      controller: _controller,
                      scrollDirection: Axis.horizontal,
                      physics: const PageScrollPhysics(),
                      padding: EdgeInsets.only(
                        left: bleed,
                        right: bleed + kWaysCardGap,
                      ),
                      itemCount: widget.suggestions.length,
                      itemBuilder: (context, index) {
                        final suggestion = widget.suggestions[index];
                        return Padding(
                          padding: const EdgeInsets.only(right: kWaysCardGap),
                          child: SizedBox(
                            width: cardWidth,
                            child: _WayCard(
                              suggestion: suggestion,
                              phaseKey: widget.phaseKey,
                              onTap: () => _openSheet(context),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            );
          },
        ),
        if (widget.suggestions.length > 1) ...[
          const SizedBox(height: ElaraSpacing.md),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < widget.suggestions.length; i++)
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

  void _openSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _WaysSheet(
        suggestions: widget.suggestions,
        general: widget.general,
        phaseKey: widget.phaseKey,
        onOpenPhaseGuide: widget.onOpenPhaseGuide,
      ),
    );
  }
}

/// The height the Ways row needs, measured from its own content.
///
/// This replaces a fixed `284 * textScale` and a later `IntrinsicHeight`. The
/// fixed number was too tall for a one-line body (leaving ~90dp of dead space
/// above the footer) and the IntrinsicHeight could not wrap the LayoutBuilder
/// that computes the card width, which threw during layout and took the screen
/// down.
///
/// So the text is measured the same way the widget will lay it out: the card's
/// own horizontal padding, at the width the tallest card gets, with the incoming
/// text scaler. The tallest result plus the non-text furniture is the row
/// height, and every card stretches to it.
double _wayCardHeight(
  BuildContext context, {
  required List<CareSuggestion> suggestions,
  required double cardWidth,
}) {
  final type = context.type;
  final tokens = context.elara;
  final scaler = MediaQuery.textScalerOf(context);

  const pad = 22.0;
  const iconRow = 40.0; // the fixed 40x40 icon container
  const gapLg = 16.0;
  const gapXs = 4.0;
  const gapSm = 8.0;
  const footerIcon = 15.0;

  final textWidth = cardWidth - pad * 2;
  // The detail sits in a Flexible beside the icon, so it wraps in a column 48
  // narrower than the card's text width. Measuring it at the full width
  // under-counted its lines and is why the row overflowed.
  final detailWidth = textWidth - iconRow - gapSm;
  final footerTextWidth = textWidth - footerIcon - gapXs;

  double measure(TextStyle style, String text, double width) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout(maxWidth: width < 40 ? 40 : width);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  final titleStyle = type.displayHeading(tokens.textPrimary, size: 22);
  final bodyStyle = type.caption(tokens.textSecondaryStrong, size: 13.5);
  final detailStyle = type.caption(tokens.textSecondaryStrong, size: 12);
  final footerStyle = type.caption(tokens.textSecondaryStrong, size: 12);

  var tallest = 0.0;
  for (final suggestion in suggestions) {
    // Mirrors _WayCard's Column exactly, in order. Written as a running sum so
    // a change to the widget's spacing is easy to mirror here.
    var height = pad;
    final detail = suggestion.detail;
    height += detail == null
        ? iconRow
        : (measure(detailStyle, detail, detailWidth) > iconRow
              ? measure(detailStyle, detail, detailWidth)
              : iconRow);
    height += gapLg;
    height += measure(titleStyle, suggestion.title, textWidth);
    height += gapXs;
    height += measure(bodyStyle, suggestion.body, textWidth);
    height += gapLg; // the footer's top margin
    final footer = measure(
      footerStyle,
      suggestion.basis.label,
      footerTextWidth,
    );
    height += footer > footerIcon ? footer : footerIcon;
    height += pad;
    if (height > tallest) tallest = height;
  }

  // A small allowance on top. Widget tests render with a fallback font whose
  // line heights differ from Newsreader's, so an exact fit measured here can
  // still overflow there; anything left over lands in the Spacer above the
  // footer, so it costs nothing visually.
  return tallest + 8;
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

    return ProtoCard(
      tone: known ? ProtoCardTone.raised : ProtoCardTone.dashed,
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
                  color: known ? tint.withValues(alpha: 0.18) : null,
                  borderRadius: BorderRadius.circular(20),
                  border: known
                      ? null
                      : Border.all(color: tokens.divider, width: 1),
                ),
                child: Icon(
                  iconFor(suggestion.kind),
                  size: 20,
                  color: known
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
          // Any slack from matching the tallest card collects here, above the
          // footer, rather than as a hole straight under the body.
          const Spacer(),
          Container(
            margin: const EdgeInsets.only(top: ElaraSpacing.lg),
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
                    suggestion.basis.label,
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
                Text(
                  '· ${suggestion.detail}',
                  style: type.caption(tokens.textSecondaryStrong, size: 12),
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
