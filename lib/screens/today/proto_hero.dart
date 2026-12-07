import 'package:material_ui/material_ui.dart';
import '../../data/partner_phases.dart';
import '../../models/elara_result.dart';
import '../../theme/elara_theme.dart';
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
  const ProtoHero({
    super.key,
    required this.result,
    required this.phaseKey,
    required this.phaseLabel,
    required this.historyNotes,
    this.onInfo,
  });

  final ElaraResult result;
  final String phaseKey;
  final String phaseLabel;
  final List<HistoryNote> historyNotes;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final fc = result;
    final late = fc.daysUntilNextPeriod < 0;
    final note = historyNotes.isNotEmpty ? historyNotes.first.message : null;
    final pg = partnerPhaseFor(phaseKey);
    final cycleDay = (fc.phase?.cycleDay ?? 1).clamp(1, fc.cycleLength);

    // The background must reach the rounded edge, so the *clip* lives on the
    // container and the padding lives on the content. Putting the padding on
    // the container (as before) shrank the Stack to the padding box, leaving
    // the gradient, grain and orbit rings 24px short of the edge — which read
    // as a pale frame inside a shadowed slab.
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ElaraRadii.hero),
        boxShadow: ElaraShadows.lift,
      ),
      child: Stack(
        children: [
          // The prototype's HERO_BG: a lit radial highlight at the top fading
          // into a deep linear gradient, painted as one lacquered surface.
          Positioned.fill(
            child: CustomPaint(
              painter: HeroBackgroundPainter(base: tokens.heroFill(phaseKey)),
            ),
          ),
          // The dyed-paper grain overlay.
          Positioned.fill(
            child: IgnorePointer(
              child: ElaraGrain(
                color: tokens.onHero,
                opacity: 0.5,
              ),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ElaraOverline(
                      'Estimated phase',
                      color: tokens.onHero.withValues(alpha: 0.8),
                    ),
                    const Spacer(),
                    if (onInfo != null) _HeroInfoButton(onTap: onInfo!),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Center(
                  child: PhaseDial(
                    label: phaseLabel,
                    phaseKey: phaseKey,
                    cycleDay: cycleDay,
                    cycleLength: fc.cycleLength,
                    fill: tokens.onHero,
                    onHero: true,
                  ),
                ),
                if (pg != null) ...[
                  const SizedBox(height: ElaraSpacing.sm),
                  Center(
                    child: Text(
                      pg.aka,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: type
                          .display(
                            tokens.onHero.withValues(alpha: 0.9),
                            size: 17,
                          )
                          .copyWith(fontStyle: FontStyle.italic, height: 1.3),
                    ),
                  ),
                ],
                const SizedBox(height: ElaraSpacing.lg),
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
                          ElaraOverline(
                            late ? 'Period is' : 'Next period in',
                            color: tokens.onHero.withValues(alpha: 0.75),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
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
                              '${formatShortDate(fc.nextPeriodDate)} '
                              '± ${fc.windowDays} '
                              '${fc.windowDays == 1 ? 'day' : 'days'}',
                              softWrap: true,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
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
                    style: type.caption(tokens.onHero.withValues(alpha: 0.75)),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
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
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.onHero.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Icon(
          ElaraIcons.info,
          size: 20,
          color: tokens.onHero.withValues(alpha: 0.85),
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
