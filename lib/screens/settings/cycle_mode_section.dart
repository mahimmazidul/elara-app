import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/models/cycle_mode.dart';
import '../../providers/settings_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/prototype_ui.dart';

class CycleModeSection extends StatelessWidget {
  const CycleModeSection({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final settings = context.watch<SettingsProvider>();
    final mode = settings.cycleMode;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          ElaraSpacing.xl, ElaraSpacing.lg, ElaraSpacing.xl, 0),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElaraRise(
          child: ProtoSectionHeader(
            title: 'Her cycle',
            subtitle:
                'Elara estimates the next period from what\u2019s recorded. '
                'Sometimes that estimate isn\u2019t meaningful, and the app is '
                'better off saying so than counting anyway.',
          ),
        ),
        ElaraRise(
          child: ProtoGroup(
            label: 'Mode',
            children: [
              _ModeChoice(
                label: 'Estimate my cycle',
                detail: 'Phase, next period and the uncertainty window.',
                selected: mode == CycleMode.predicting,
                onTap: () => _set(context, CycleMode.predicting),
              ),
              _ModeChoice(
                label: 'She uses hormonal contraception',
                detail:
                    'Pills, implant, injection or a hormonal IUD. While this '
                    'is set the calendar stays plain and the forecast waits. '
                    'Bleeding and symptoms still get logged, and turning it off '
                    'brings the date back.',
                selected: mode == CycleMode.hormonalContraception,
                onTap: () => _set(context, CycleMode.hormonalContraception),
              ),
              _ModeChoice(
                label: 'Pause prediction',
                detail:
                    'For a pregnancy, a loss, after a birth, or just because '
                    'she would rather not be given a date.',
                selected: mode == CycleMode.paused,
                onTap: () => _set(context, CycleMode.paused),
              ),
            ],
          ),
        ),
        if (mode == CycleMode.paused) ...[
          const SizedBox(height: ElaraSpacing.lg),
          ElaraRise(
            child: ProtoCard(
              tone: ProtoCardTone.flat,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saying why is optional',
                    style: type.subtitle(tokens.textPrimary, size: 14),
                  ),
                  const SizedBox(height: ElaraSpacing.xs),
                  Text(
                    'It changes the wording on Today, and it stays on this '
                    'phone.',
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: ElaraSpacing.sm),
                  Wrap(
                    spacing: ElaraSpacing.sm,
                    runSpacing: ElaraSpacing.xs,
                    children: [
                      for (final reason in PauseReason.values)
                        ProtoChip(
                          label: _reasonLabel(reason),
                          selected: settings.pauseReason == reason,
                          onTap: () => _set(
                            context,
                            CycleMode.paused,
                            reason: settings.pauseReason == reason
                                ? null
                                : reason,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        if (!mode.predicts) ...[
          const SizedBox(height: ElaraSpacing.lg),
          ElaraRise(
            child: Row(
              children: [
                Icon(
                  ElaraIcons.info,
                  size: 16,
                  color: tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.sm),
                Expanded(
                  child: Text(
                    'Period, fertile-window and PMS reminders are off while '
                    'this is set. Nothing already logged gets deleted.',
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
      ),
    );
  }

  Future<void> _set(
    BuildContext context,
    CycleMode mode, {
    PauseReason? reason,
    bool keepReason = false,
  }) async {
    final settings = context.read<SettingsProvider>();
    if (keepReason) {
      final ok = await settings.setCycleMode(
        mode,
        reason: reason,
        since: settings.pauseSince,
      );
      if (!context.mounted) return;
      _reportFailure(context, settings, ok);
      return;
    }
    final ok = await settings.setCycleMode(mode, reason: reason);
    if (!context.mounted) return;
    _reportFailure(context, settings, ok);
  }

  void _reportFailure(
    BuildContext context,
    SettingsProvider settings,
    bool ok,
  ) {
    if (ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(settings.lastError ?? 'Could not save that setting.'),
      ),
    );
  }

  static String _reasonLabel(PauseReason reason) {
    switch (reason) {
      case PauseReason.pregnancy:
        return 'Pregnancy';
      case PauseReason.loss:
        return 'After a loss';
      case PauseReason.postpartum:
        return 'After a birth';
      case PauseReason.other:
        return 'Rather not say';
    }
  }
}

class _ModeChoice extends StatelessWidget {
  const _ModeChoice({
    required this.label,
    required this.detail,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final String detail;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraPressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: selected
                    ? tokens.heroFill('follicular')
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: selected
                      ? tokens.heroFill('follicular')
                      : tokens.divider,
                  width: 1.5,
                ),
              ),
              child: selected
                  ? Icon(
                      ElaraIcons.confirmed,
                      size: 14,
                      color: tokens.onHero,
                    )
                  : null,
            ),
            const SizedBox(width: ElaraSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: type.bodyStrong(tokens.textPrimary, size: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
