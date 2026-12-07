import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../../widgets/prototype_ui.dart';
import '../../widgets/sub_page.dart';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const AppearancePage());
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final type = context.type;
    final tokens = context.elara;
    return ElaraSubPage(
      title: 'Appearance',
      subtitle:
          'System follows the phone\'s own light or dark setting. The palette '
          'is neutral with the phase colour used as an accent, so text stays '
          'readable in both.',
      children: [
        ElaraRise(
          child: ProtoSectionHeader(
            title: 'Theme',
            subtitle: 'Choose how the app reads against your day.',
          ),
        ),
        ElaraRise(
          child: ProtoGroup(
            label: 'Mode',
            children: [
              // No vertical padding here: ProtoGroup already gives the row the
              // prototype's py-[17px]. A second 8px on top made this row 16px
              // taller than the rows around it.
              Wrap(
                spacing: ElaraSpacing.sm,
                runSpacing: ElaraSpacing.xs,
                children: [
                  for (final (mode, label, icon) in const [
                    (ThemeMode.system, 'System', ElaraIcons.themeSystem),
                    (ThemeMode.light, 'Light', ElaraIcons.themeLight),
                    (ThemeMode.dark, 'Dark', ElaraIcons.themeDark),
                  ])
                    ProtoChip(
                      label: label,
                      icon: icon,
                      selected: settings.themeMode == mode,
                      onTap: () => settings.setThemeMode(mode),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),
        ElaraRise(
          child: ProtoSectionHeader(
            title: 'Palette',
            subtitle: 'The neutral surface with the four phase colours.',
          ),
        ),
        ElaraRise(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Light', style: type.subtitle(tokens.textPrimary, size: 14)),
              const SizedBox(height: ElaraSpacing.xs),
              const _PalettePreview(brightness: Brightness.light),
              const SizedBox(height: ElaraSpacing.lg),
              Text('Dark', style: type.subtitle(tokens.textPrimary, size: 14)),
              const SizedBox(height: ElaraSpacing.xs),
              const _PalettePreview(brightness: Brightness.dark),
            ],
          ),
        ),
      ],
    );
  }
}

class _PalettePreview extends StatelessWidget {
  const _PalettePreview({required this.brightness});
  final Brightness brightness;
  @override
  Widget build(BuildContext context) {
    final theme = brightness == Brightness.dark
        ? ElaraTheme.dark()
        : ElaraTheme.light();
    final palette = theme.extension<ElaraTokens>()!;
    return ProtoCard(
      tone: ProtoCardTone.flat,
      child: Row(
        children: [
          _Swatch(colour: palette.bgPrimary, label: 'Page', ring: true),
          const SizedBox(width: ElaraSpacing.sm),
          _Swatch(colour: palette.bgCard, label: 'Card', ring: true),
          const SizedBox(width: ElaraSpacing.md),
          for (final key in const [
            'menstrual',
            'follicular',
            'ovulatory',
            'luteal',
          ])
            Padding(
              padding: const EdgeInsets.only(right: ElaraSpacing.xs),
              child: _Swatch(colour: palette.phaseFill(key)),
            ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.colour, this.label, this.ring = false});
  final Color colour;
  final String? label;
  final bool ring;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: colour,
            shape: BoxShape.circle,
            border: ring ? Border.all(color: tokens.divider) : null,
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 4),
          Text(
            label!,
            style: context.type.caption(
              tokens.textSecondaryStrong,
              size: 11,
            ),
          ),
        ],
      ],
    );
  }
}
