import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/elara_result.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/moon_phase.dart';
import '../../widgets/motion.dart';
import '../../widgets/moon_glyph.dart';
import '../../widgets/primitives.dart';
import 'calendars_page.dart';
import 'notes_page.dart';
import 'weather_page.dart';

/// The redesign's Peeks: three quiet tiles in a three-up grid. Each shows the
/// one value people look at and opens a page of its own, so Today stays short
/// and the depth is one tap away. No icons, no badges - an Overline label, a
/// 44px display number, and one detail line.
class ProtoPeeks extends StatelessWidget {
  const ProtoPeeks({super.key, required this.result});

  final ElaraResult result;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final notes = context.watch<SymptomsProvider>().recent;
    final plans = context.watch<RemindersProvider>().upcoming(days: 1);
    final moon = MoonPhase.forDate(DateTime.now());
    final env = result.environment;

    final recent = notes.length;
    final planned = plans.length;
    final total = recent + planned;
    final parts = <String>[
      if (recent > 0) '$recent ${recent == 1 ? 'symptom' : 'symptoms'}',
      if (planned > 0) '$planned ${planned == 1 ? 'plan' : 'plans'}',
    ];

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _PeekTile(
                label: 'Notes',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      total == 0 ? '—' : '$total',
                      style: context.type.displayNumber(
                        tokens.textPrimary,
                        size: 44,
                        weight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: ElaraSpacing.xs),
                    Text(
                      parts.isEmpty ? 'Nothing noted' : parts.join(' · '),
                      style: context.type.caption(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
                onTap: () => Navigator.of(context).push(NotesPage.route(context)),
              ),
            ),
            const SizedBox(width: ElaraSpacing.sm),
            Expanded(
              child: _PeekTile(
                label: 'Weather',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          env.heatIndex.toStringAsFixed(0),
                          style: context.type.displayNumber(
                            tokens.textPrimary,
                            size: 44,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '°',
                          style: context.type.displayNumber(
                            tokens.textPrimary,
                            size: 26,
                            weight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: ElaraSpacing.xs),
                    Text(
                      '${env.isFallback ? 'Seasonal heat index' : 'Heat index'} '
                      '· PM2.5 ${env.pm25.toStringAsFixed(0)}',
                      style: context.type.caption(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
                onTap: () => Navigator.of(context).push(WeatherPage.route(context)),
              ),
            ),
            const SizedBox(width: ElaraSpacing.sm),
            Expanded(
              child: _PeekTile(
                label: 'Moon',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MoonGlyph(
                      phaseFraction: moon.phaseFraction,
                      size: 42,
                      lit: tokens.moonGlow,
                      solid: true,
                    ),
                    const SizedBox(height: ElaraSpacing.sm),
                    Text(
                      '${moon.name} · ${moon.percent.toStringAsFixed(0)}%',
                      style: context.type.caption(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
                onTap: () =>
                    Navigator.of(context).push(CalendarsPage.route(context)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PeekTile extends StatelessWidget {
  const _PeekTile({
    required this.label,
    required this.child,
    required this.onTap,
  });

  final String label;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return ElaraPressable(
      onTap: onTap,
      scale: 0.96,
      child: ProtoCard(
        tone: ProtoCardTone.flat,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ElaraOverline(label),
            const SizedBox(height: ElaraSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}
