import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/elara_result.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/moon_phase.dart';
import '../../widgets/icons.dart';
import '../../widgets/moon_glyph.dart';
import '../../widgets/primitives.dart';
import 'calendars_page.dart';
import 'notes_page.dart';
import 'weather_page.dart';

/// The prototype's Peeks: three small tiles that give the day's context at
/// a glance - what she's logged, the air and heat, and the moon. Each is a
/// quiet, paper-toned card with one figure up front and a line of detail,
/// opening into its full screen when tapped. They sit apart from the
/// solid Hero and the swipeable Ways so the page reads as three
/// registers: the saturated estimate, the swipeable actions, and the calm
/// facts.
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
    final noteCount =
        (notes.isEmpty ? 0 : notes.length) + (plans.isEmpty ? 0 : plans.length);
    final airTone = env.pm25 >= 100
        ? ProtoBadgeTone.warn
        : env.pm25 >= 35
        ? ProtoBadgeTone.phase
        : ProtoBadgeTone.good;

    return SizedBox(
      height: 132,
      child: ListView.separated(
        shrinkWrap: true,
        scrollDirection: Axis.horizontal,
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(width: ElaraSpacing.sm),
        itemBuilder: (context, index) => switch (index) {
          0 => _Peek(
            icon: ElaraIcons.symptom,
            accent: tokens.textPrimary,
            badge: noteCount == 0
                ? null
                : ProtoBadge(
                    noteCount == 1 ? '1' : '$noteCount',
                    tone: noteCount > 1
                        ? ProtoBadgeTone.phase
                        : ProtoBadgeTone.neutral,
                  ),
            title: 'Notes and plans',
            line: noteCount == 0
                ? 'Nothing noted today'
                : (notes.isNotEmpty
                      ? (notes.length == 1
                            ? '1 symptom'
                            : '${notes.length} symptoms')
                      : '${plans.length} plan${plans.length == 1 ? '' : 's'}'),
            onTap: () => Navigator.of(context).push(NotesPage.route(context)),
          ),
          1 => _Peek(
            icon: ElaraIcons.weather,
            accent: tokens.textPrimary,
            badge: ProtoBadge(env.aqiCategory, tone: airTone),
            title: 'Air and heat',
            line:
                '${env.heatIndex.toStringAsFixed(0)}°C feel · PM2.5 '
                '${env.pm25.toStringAsFixed(0)}',
            onTap: () => Navigator.of(context).push(WeatherPage.route(context)),
          ),
          2 => _Peek(
            icon: ElaraIcons.moon,
            accent: tokens.moonGlow,
            badge: null,
            title: moon.name,
            line: moon.illuminationLabel,
            onTap: () =>
                Navigator.of(context).push(CalendarsPage.route(context)),
            leading: MoonGlyph(
              phaseFraction: moon.phaseFraction,
              size: 26,
              lit: tokens.moonGlow,
            ),
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    );
  }
}

class _Peek extends StatelessWidget {
  const _Peek({
    required this.icon,
    required this.accent,
    required this.badge,
    required this.title,
    required this.line,
    required this.onTap,
    this.leading,
  });

  final IconData icon;
  final Color accent;
  final Widget? badge;
  final String title;
  final String line;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraRise(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ProtoCard(
          tone: ProtoCardTone.flat,
          child: SizedBox(
            width: 168,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    leading ??
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: tokens.divider.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(icon, size: 16, color: accent),
                        ),
                    const Spacer(),
                    if (badge != null) Flexible(child: badge!),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.sm),
                Text(
                  title,
                  style: type.subtitle(tokens.textPrimary, size: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  line,
                  style: type.caption(tokens.textSecondaryStrong, size: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
