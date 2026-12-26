import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/models/cycle_mode.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/voice.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/prototype_ui.dart';
import '../../utils/phase_timeline.dart';

class CycleModeSection extends StatelessWidget {
  const CycleModeSection({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final settings = context.watch<SettingsProvider>();
    final mode = settings.cycleMode;
    // The ring on the selected card is the phase hero colour, so it tracks the
    // cycle instead of always being follicular green. `watch` would throw
    // where no PredictionProvider is in scope (a widget test mounting this
    // section alone), and the ring is decoration: the fallback is the same
    // phase the card already drew before this change.
    final prediction =
        Provider.of<PredictionProvider?>(context, listen: true)?.result;
    final selectedPhase =
        prediction == null ? 'follicular' : phaseKeyOf(prediction.phaseOrUnknown);
    return SingleChildScrollView(
      // No horizontal padding: ElaraSubPage already applies the page gutters,
      // and adding 24 more each side squeezed the cards to ~232pt at 390pt
      // wide, wrapping every body paragraph to six lines where the prototype
      // uses three.
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The prototype does not use a section header and a radio list here.
          // It stacks three large selectable cards, each with its own icon, a
          // 21px serif title and a plain-language body: the choice *is* the
          // explanation, so there is nothing to read separately.
          for (final option in _options)
            Padding(
              padding: const EdgeInsets.only(bottom: ElaraSpacing.lg),
              child: ElaraRise(
                child: _OptionCard(
                  icon: option.icon,
                  title: option.title,
                  body: option.body,
                  selected: mode == option.mode,
                  phase: selectedPhase,
                  onTap: () => _set(context, option.mode),
                ),
              ),
            ),
          // The pause reasons sit directly under the paused card, as chips, and
          // only while it is the chosen mode.
          if (mode == CycleMode.paused)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  ElaraSpacing.sm, 0, ElaraSpacing.sm, ElaraSpacing.lg),
              child: Wrap(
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
                        reason: settings.pauseReason == reason ? null : reason,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: ElaraSpacing.lg),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.sm),
            child: Text(
              'Whatever you choose, bleeding you log is kept, and the advice '
              'that does not depend on a forecast stays on Today.',
              style: type.caption(tokens.textSecondaryStrong),
            ),
          ),
          const SizedBox(height: ElaraSpacing.xxl),
        ],
      ),
    );
  }

  /// The three choices, in the prototype's order and wording.
  // Not const: one option's title is different in the other release, and the
  // voice is fixed when the APK is compiled.
  static final _options = <({
    CycleMode mode,
    IconData icon,
    String title,
    String body,
  })>[
    (
      mode: CycleMode.predicting,
      icon: ElaraIcons.moon,
      title: 'Estimate from recorded history',
      body: 'The default. Three estimators run on the period starts you '
          'record and agree on a date with a window.',
    ),
    (
      mode: CycleMode.hormonalContraception,
      icon: ElaraIcons.pill,
      title: Voice.current.contraceptionModeTitle,
      body: 'Pills, implants, injections and most hormonal IUDs stop '
          'ovulation. The bleeding they cause is not the end of a cycle, so '
          'Elara stops forecasting.',
    ),
    (
      mode: CycleMode.paused,
      icon: ElaraIcons.pause,
      title: 'Pause the forecast',
      body: 'For pregnancy, a loss, the months after a birth, or anything the '
          'app does not need to know. History is kept as it is.',
    ),
  ];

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

/// One choice: a full-width card, the icon, a serif title, the body, and a
/// filled radio circle on the right. Selected cards get a 2px phase ring and
/// the card shadow; unselected ones a hairline and a translucent fill, which is
/// the prototype's `bg-card/60 ring-1 ring-line`.
class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.selected,
    required this.onTap,
    this.phase = 'follicular',
  });

  final IconData icon;
  final String title;
  final String body;
  final bool selected;
  final VoidCallback onTap;

  /// Today's phase key, for the selected card's ring.
  final String phase;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    // The prototype's `ring-phase-hero`: the *current* phase colour, not a
    // fixed green. `fill` is passed in by the caller, which knows today's
    // phase; the fallback only applies when prediction has no phase yet.
    final ring = tokens.heroFill(phase);
    return Semantics(
      button: true,
      selected: selected,
      child: ElaraPressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: ElaraMotion.duration(context, ElaraMotion.medium),
          curve: ElaraMotion.curve,
          padding: const EdgeInsets.all(ElaraSpacing.xl),
          decoration: BoxDecoration(
            color: selected
                ? tokens.bgCard
                : tokens.bgCard.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(ElaraRadii.card),
            border: Border.all(
              color: selected ? ring : tokens.divider,
              width: selected ? 2 : 1,
            ),
            boxShadow: selected ? ElaraShadows.card : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 3),
                // The prototype paints the selected card's icon in the phase
                // colour (it sits inside `text-phase-ink`); ink would read as
                // the same weight as every unselected card.
                child: Icon(
                  icon,
                  size: 24,
                  color: selected ? tokens.phaseText(phase) : tokens.textSecondaryStrong,
                ),
              ),
              const SizedBox(width: ElaraSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: type.displayHeading(tokens.textPrimary, size: 21),
                    ),
                    const SizedBox(height: ElaraSpacing.xs),
                    Text(
                      body,
                      style: type.body(tokens.textSecondaryStrong, size: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: ElaraSpacing.md),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: ProtoCheckCircle(
                  checked: selected,
                  size: 24,
                  color: ring,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
