import 'package:material_ui/material_ui.dart';

import '../../data/partner_phases.dart';
import '../../data/ways_copy.dart';
import '../../models/elara_result.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/phase_timeline.dart';
import '../../utils/date_format.dart';
import '../../utils/history_quality.dart';
import '../../widgets/hero_background.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/phase_dial.dart';
import '../../widgets/primitives.dart';

/// The one saturated object on Today: the estimated phase, where we are in
/// the cycle, and when the next period is expected, with its window. It
/// matches the web prototype's Hero - a deep phase-coloured panel with the
/// orbit rings behind it, the phase dial in front, and the countdown along
/// the bottom edge of the panel itself. Everything else on the screen is
/// paper and ink.
class ProtoHero extends StatelessWidget {
  static const Key countdownKey = Key('hero-countdown');

  const ProtoHero({
    super.key,
    required this.result,
    required this.phaseKey,
    required this.phaseLabel,
    required this.historyNotes,
    this.onInfo,
    this.attestedAbsent = false,
  });

  final ElaraResult result;
  final String phaseKey;
  final String phaseLabel;
  final List<HistoryNote> historyNotes;
  final VoidCallback? onInfo;

  /// True while her own "not yet" is current for this estimate. The hero label is
  /// re-derived here rather than trusted from the caller, so the flag has to come
  /// with it - otherwise the colour and the word at the top of the page disagree
  /// with each other on the day she answers.
  final bool attestedAbsent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final fc = result;
    final late = fc.daysUntilNextPeriod < 0;
    // "Not classified" is the engine's word for a cycle that has run past its
    // predicted length, and it was being printed as the *phase* - so a woman
    // ten days late read "Not classified · Day 29 of 29", which says the app
    // has no idea, when what it knows is precise and ordinary: the luteal
    // phase is still running. Say that instead.
    //
    // The ovulatory screenshot that prompted this confirmed the other half:
    // the label is the engine's classification shown to her, not a guess, so
    // for a late cycle the honest word is the phase she is still in.
    // "Ran out" covers today and every day after: the engine returns `unknown`
    // from the last day of the predicted cycle onwards, so the due day showed
    // "Not classified" over "Due today" - the same contradiction in a new
    // place. The rendered confirm-card screenshot is what caught it.
    // The override used to be a bare `daysUntilNextPeriod <= 0`, which is still
    // true sixty days after the estimate - so every date far enough in the past
    // read "Luteal" and nothing on the page moved. The rule now lives in one
    // place, bounded by `latePhaseGraceDays`; see phase_timeline.dart.
    final daysUntil = fc.daysUntilNextPeriod;
    final phaseName = heroPhaseLabel(
      daysUntilNextPeriod: daysUntil,
      engineLabel: phaseLabel,
      attestedAbsent: attestedAbsent,
    );
    final phaseKeyForColour = heroPhaseKey(
      daysUntilNextPeriod: daysUntil,
      engineKey: phaseKey,
      attestedAbsent: attestedAbsent,
    );
    final note = historyNotes.isNotEmpty ? historyNotes.first.message : null;
    final pg = partnerPhaseFor(phaseKey);
    // The italic line under the dial. `late` is a state and has no
    // `PartnerPhase`, which used to mean the hero simply lost the line and came
    // out shorter than every other day's - an empty gap where the reassurance
    // belongs, on the one day she most needs it. Its own line lives with the
    // rest of the late copy in ways_copy.
    final akaLine = pg?.aka ?? waysAkaFor(phaseKeyForColour);
    // Deliberately unclamped. The ring inside `PhaseDial` clamps its own tick
    // position, because a 29-tick wheel cannot draw a thirtieth; this number is
    // what she reads, and the engine never stopped counting. Clamping it here is
    // what put "Day 29 of 29" twenty pixels under "PERIOD IS 1 day late" - the
    // same card, disagreeing with itself.
    final cycleDay = fc.phase?.cycleDay ?? 1;

    // The background must reach the rounded edge, so the *clip* lives on the
    // container and the padding lives on the content. Putting the padding on
    // the container (as before) shrank the Stack to the padding box, leaving
    // the gradient, grain and orbit rings 24px short of the edge — which read
    // as a pale frame inside a shadowed slab.
    // `Clip.antiAlias` on a Container only clips when the decoration itself
    // paints something to clip: this one carries a shadow and no colour, so
    // the child Stack was never clipped and the hero rendered with four
    // perfectly square corners — measured, not guessed: the left edge sits at
    // the same x for the first 56px below the panel's top.
    //
    // An explicit ClipRRect outside a shadow-painting DecoratedBox is the
    // arrangement that actually rounds it.
    final radius = BorderRadius.circular(ElaraRadii.hero);
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: ElaraShadows.lift,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // The prototype's HERO_BG: a lit radial highlight at the top fading
            // into a deep linear gradient, painted as one lacquered surface.
            Positioned.fill(
              child: CustomPaint(
                painter: HeroBackgroundPainter(
                  base: tokens.heroFill(phaseKeyForColour),
                ),
              ),
            ),
            // The dyed-paper grain overlay.
            Positioned.fill(
              child: IgnorePointer(
                child: ElaraGrain(color: tokens.onHero, opacity: 0.5),
              ),
            ),
            // The oversized pair of rings: the moon's orbit, cropped.
            Positioned(
              right: -80,
              top: -110,
              child: IgnorePointer(
                child: CustomPaint(
                  size: const Size(280, 280),
                  painter: _OrbitRings(
                    color: tokens.onHero.withValues(alpha: 0.1),
                  ),
                ),
              ),
            ),
            // The prototype is a phone layout only: there is no wide-screen
            // reference, and on a tablet the single centred column turned the
            // hero into a tall phone card with the day count broken across two
            // lines. Past the rail breakpoint the dial moves to the left and the
            // text to the right, which is how the same information fits a wide
            // panel instead of being stretched down it.
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 640;
                final dial = Center(
                  child: PhaseDial(
                    label: phaseName,
                    phaseKey: phaseKeyForColour,
                    cycleDay: cycleDay,
                    cycleLength: fc.cycleLength,
                    fill: tokens.onHero,
                    onHero: true,
                  ),
                );

                final header = Row(
                  children: [
                    Flexible(
                      child: ElaraOverline(
                        'Estimated phase',
                        color: tokens.onHero.withValues(alpha: 0.8),
                      ),
                    ),
                    const Spacer(),
                    if (onInfo != null) _HeroInfoButton(onTap: onInfo!),
                  ],
                );

                // Dial, phase name, day-of-cycle and the partner line.
                final centre = Column(
                  crossAxisAlignment: wide
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!wide) const SizedBox(height: ElaraSpacing.xs),
                    if (wide)
                      Row(
                        children: [
                          dial,
                          const SizedBox(width: ElaraSpacing.xl),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // No phase name here: `PhaseDial` already draws
                                // the label and "Day 10 of 29" inside the dial,
                                // so a second copy below it was the same two
                                // lines twice — which is what "Ovulatory / Day
                                // 10 of 29" appearing twice in every phase shot
                                // was.
                                if (akaLine != null) ...[
                                  const SizedBox(height: ElaraSpacing.sm),
                                  _partnerLine(type, tokens, akaLine),
                                ],
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      dial,
                      // The dial carries the phase name and day count; only the
                      // partner line belongs underneath it.
                      if (akaLine != null) ...[
                        const SizedBox(height: ElaraSpacing.sm),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: _partnerLine(type, tokens, akaLine),
                          ),
                        ),
                      ],
                    ],
                  ],
                );

                final footer = Column(
                  key: countdownKey,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      height: 1,
                      color: tokens.onHero.withValues(alpha: 0.2),
                    ),
                    const SizedBox(height: ElaraSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // "0 days" is not a thing anyone says.
                              //
                              // On the day the estimate lands, the app used to
                              // print "Next period in 0 days" - which reads as a
                              // bug, and hides the only useful fact of the day.
                              // It says "due today" instead, and from the next
                              // day it says "N days late". Neither is a claim
                              // that the period came: only she can say that,
                              // which is what the confirm card is for.
                              ElaraOverline(
                                late
                                    ? 'Period is'
                                    : (fc.daysUntilNextPeriod == 0
                                          ? 'Estimate'
                                          : 'Next period in'),
                                color: tokens.onHero.withValues(alpha: 0.75),
                              ),
                              const SizedBox(height: 2),
                              if (!late && fc.daysUntilNextPeriod == 0)
                                // One line, like the day count it replaces.
                                // At 40dp "Due today" broke across two lines in
                                // the rendered card, which made a one-day
                                // statement look like a paragraph header and
                                // pushed the overline and the "Estimated" note
                                // out of line with every other state.
                                // Scaled to fit, not wrapped. `softWrap: false`
                                // did not stop the wrap - it stopped the layout
                                // noticing it, so at 40dp the line overflowed
                                // the column and the clip cut it to "Due
                                // toda". `FittedBox` keeps the phrase on one
                                // line at whatever size the column can hold:
                                // still the largest thing on the card, and
                                // never touching either edge of the column it
                                // shares with the "Estimated 13 Dec" note.
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Due today',
                                    maxLines: 1,
                                    softWrap: false,
                                    style: type.display(
                                      tokens.onHero,
                                      size: 40,
                                    ),
                                  ),
                                )
                              else
                                Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Flexible(
                                      flex: 3,
                                      child: ElaraCountUp(
                                        value: fc.daysUntilNextPeriod
                                            .abs()
                                            .toDouble(),
                                        builder: (context, value) => Text(
                                          value.round().toString(),
                                          maxLines: 1,
                                          softWrap: false,
                                          style: type.displayNumber(
                                            tokens.onHero,
                                            size: 58,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: ElaraSpacing.xs),
                                    Flexible(
                                      flex: 2,
                                      child: Text(
                                        late
                                            ? (fc.daysUntilNextPeriod.abs() == 1
                                                  ? 'day late'
                                                  : 'days late')
                                            : (fc.daysUntilNextPeriod == 1
                                                  ? 'day'
                                                  : 'days'),
                                        softWrap: true,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: type.label(
                                          tokens.onHero.withValues(alpha: 0.9),
                                          size: 17,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Estimated',
                                  style: type.caption(
                                    tokens.onHero.withValues(alpha: 0.8),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatDayMonthShort(fc.nextPeriodDate)} '
                                  '± ${fc.windowDays} '
                                  '${fc.windowDays == 1 ? 'day' : 'days'}',
                                  // Allowed to wrap: "30 Dec ± 2 days" is
                                  // short, but at 2x text on a 320dp phone the
                                  // one-line version was clipped rather than
                                  // shrunk, and this is the estimate itself.
                                  softWrap: true,
                                  style: type.number(
                                    tokens.onHero,
                                    size: 16,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (note != null) ...[
                      const SizedBox(height: ElaraSpacing.md),
                      Text(
                        note,
                        style: type.caption(
                          tokens.onHero.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ],
                );

                return Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      header,
                      if (wide) const SizedBox(height: ElaraSpacing.md),
                      centre,
                      const SizedBox(height: ElaraSpacing.lg),
                      footer,
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _partnerLine(ElaraTypography type, ElaraTokens tokens, String aka) {
    return Text(
      aka,
      textAlign: TextAlign.center,
      // No clamp. This is the one line on the hero that is about *her*, and it
      // was cut mid-sentence with an ellipsis - "pain and pace vary from day to
      // day, so let her set the rhy…" - on every phone render.
      style: type
          .display(tokens.onHero.withValues(alpha: 0.9), size: 17)
          .copyWith(fontStyle: FontStyle.italic, height: 1.3),
    );
  }
}

class _HeroInfoButton extends StatelessWidget {
  const _HeroInfoButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // The prototype draws a bare 20px icon inside a 40px hit area and only
      // washes it on press (`active:bg-white/15`). A resting 15% disc made it
      // read as a second badge sitting in the hero's corner.
      child: ProtoPressScale(
        scale: ElaraMotion.pressIcon,
        child: Semantics(
          button: true,
          label: 'How sure is this estimate?',
          child: SizedBox(
            key: const Key('hero-how-sure'),
            width: 40,
            height: 40,
            child: Icon(
              ElaraIcons.info,
              size: 20,
              color: tokens.onHero.withValues(alpha: 0.85),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbitRings extends CustomPainter {
  const _OrbitRings({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final centre = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(centre, 95, paint);
    canvas.drawCircle(centre, 73, paint);
    // The moon itself, cropped into the corner.
    canvas.drawCircle(
      Offset(size.width - 10, 20),
      4.5,
      Paint()..color = color.withValues(alpha: 1),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitRings old) => old.color != color;
}
