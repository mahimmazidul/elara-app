import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import 'motion.dart';

class PhaseChip extends StatelessWidget {
  const PhaseChip({
    super.key,
    required this.label,
    required this.phaseKey,
    this.cycleDay,
    this.compact = false,
  });
  final String label;

  final String phaseKey;
  final int? cycleDay;

  final bool compact;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final fill = tokens.phaseFill(phaseKey);

    return ElaraAnimatedColor(
      color: fill,
      borderRadius: ElaraRadii.chip,
      duration: ElaraMotion.medium,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? ElaraSpacing.md : ElaraSpacing.lg,
          vertical: compact ? ElaraSpacing.xs : ElaraSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: compact
                    ? context.type.subtitle(tokens.onPhase, size: 14)
                    : context.type.subtitle(tokens.onPhase, size: 15),
              ),
            ),
            if (cycleDay != null) ...[
              SizedBox(width: compact ? ElaraSpacing.sm : ElaraSpacing.md),
              Text(
                'Day $cycleDay',
                style:
                    (compact
                            ? context.type.label(tokens.onPhase)
                            : context.type.caption(tokens.onPhase))
                        .copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class PhaseSwatch extends StatelessWidget {
  const PhaseSwatch({super.key, required this.phaseKey, this.size = 10});
  final String phaseKey;
  final double size;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.phaseFill(phaseKey),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
