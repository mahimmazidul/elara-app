import 'package:material_ui/material_ui.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../../widgets/sub_page.dart';
import 'lunar_strip.dart';

class CalendarsPage extends StatelessWidget {
  const CalendarsPage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const CalendarsPage());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraSubPage(
      title: 'Moon and calendars',
      subtitle:
          'Computed on this phone from the date. Reference information, kept '
          'separate from the cycle estimate.',
      children: [
        ElaraGlass(child: LunarStrip(date: DateTime.now())),
        const SizedBox(height: ElaraSpacing.lg),
        ElaraGlass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What each one is',
                style: type.subtitle(tokens.textPrimary, size: 15),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              const _Entry(
                icon: ElaraIcons.moon,
                label: 'Moon',
                body:
                    'The astronomical phase, worked out from an ephemeris. '
                    'This is the geometric moon, while the lunar month in '
                    'Bangladesh begins at sighting, so the two can be a day '
                    'apart. The fraction shown is the illuminated portion.',
              ),
              const SizedBox(height: ElaraSpacing.md),
              const _Entry(
                icon: ElaraIcons.moon,
                label: 'Hijri',
                body:
                    'The tabular Islamic calendar, computed arithmetically. '
                    'Official dates in Bangladesh are set by moon sighting and '
                    'can differ by a day, so this shows the computed date.',
              ),
              const SizedBox(height: ElaraSpacing.md),
              const _Entry(
                icon: ElaraIcons.trend,
                label: 'Nakshatra',
                body:
                    'The lunar mansion of the Vedic calendar, from the same '
                    'ephemeris. Shown because a good part of the app\'s '
                    'audience reads it, even though it does not change the estimate.',
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),
        Text(
          'Nothing on this page changes what Today says about the cycle. It is '
          'calendar arithmetic, shown for information, worked out from the '
          'date itself.',
          style: type.caption(tokens.textSecondaryStrong),
        ),
      ],
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.icon, required this.label, required this.body});
  final IconData icon;
  final String label;
  final String body;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: tokens.textSecondaryStrong),
        ),
        const SizedBox(width: ElaraSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: type.label(tokens.textPrimary, size: 13)),
              const SizedBox(height: 2),
              Text(body, style: type.caption(tokens.textSecondaryStrong)),
            ],
          ),
        ),
      ],
    );
  }
}
