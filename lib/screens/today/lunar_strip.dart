import 'package:material_ui/material_ui.dart';
import '../../theme/elara_theme.dart';
import '../../utils/hijri_date.dart';
import '../../utils/moon_phase.dart';
import '../../widgets/moon_glyph.dart';
import '../../widgets/primitives.dart';
import '../../utils/nakshatra.dart';

class LunarStrip extends StatelessWidget {
  const LunarStrip({super.key, this.date});

  final DateTime? date;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final moment = date ?? DateTime.now();
    final hijri = HijriDate.forDate(moment);
    final moon = MoonPhase.forDate(moment);
    final nakshatra = Nakshatra.forDate(moment);

    return Container(
      padding: const EdgeInsets.only(
        top: ElaraSpacing.md,
        bottom: ElaraSpacing.xs,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MoonGlyph(phaseFraction: moon.phaseFraction, size: 22),
              const SizedBox(width: ElaraSpacing.sm),
              Expanded(
                child: Text(moon.name, style: type.body(tokens.textPrimary)),
              ),
              const SizedBox(width: ElaraSpacing.sm),
              NumberText(
                moon.illuminationLabel,
                style: type.caption(tokens.textSecondaryStrong),
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.sm),

          Wrap(
            spacing: ElaraSpacing.lg,
            runSpacing: ElaraSpacing.xxs,
            children: [
              _Pair(label: 'Hijri', value: hijri.formatted),
              _Pair(label: 'Nakshatra', value: nakshatra.name),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: type.caption(tokens.textSecondaryStrong, size: 12)),
        const SizedBox(width: ElaraSpacing.xs),
        Text(value, style: type.label(tokens.textPrimary, size: 12)),
      ],
    );
  }
}
