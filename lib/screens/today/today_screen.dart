import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/partner_phases.dart';
import '../../models/elara_result.dart';
import '../../providers/climate_provider.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../services/care_recommender.dart';
import '../care/partner_guide_screen.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/date_format.dart';
import '../../utils/history_quality.dart';
import '../../utils/phase_timeline.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import 'action_cards.dart';
import 'onboarding_card.dart';
import 'proto_hero.dart';
import 'proto_peeks.dart';
import 'proto_ways.dart';
import 'quiet_today.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final cycles = context.watch<CycleProvider>();
    final prediction = context.watch<PredictionProvider>();
    final tokens = context.elara;

    if (!context.watch<SettingsProvider>().cycleMode.predicts) {
      return const QuietToday();
    }
    if (cycles.isLoading && cycles.isEmpty) {
      return const _Loading();
    }
    if (cycles.isEmpty) {
      return const OnboardingCard();
    }
    final result = prediction.result;
    if (result == null) {
      if (prediction.isLoading) return const _Loading();
      return _NeedsMoreHistory(
        message:
            prediction.lastError ??
            'A forecast needs at least two recorded period starts. '
                'Log the next one when it begins.',
      );
    }
    return RefreshIndicator(
      color: tokens.accent,
      backgroundColor: tokens.bgCard,
      onRefresh: () async {
        await prediction.refresh(force: true);
        if (context.mounted) {
          await context.read<ClimateProvider>().load();
        }
      },
      child: _TodayContent(result: result),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Center(
      child: SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(strokeWidth: 2, color: tokens.accent),
      ),
    );
  }
}

class _NeedsMoreHistory extends StatelessWidget {
  const _NeedsMoreHistory({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final latest = context.watch<CycleProvider>().latest;
    return ListView(
      padding: ElaraSpacing.pageInsets(context),
      children: [
        Text('Today', style: type.headline(tokens.textPrimary, size: 28)),
        const SizedBox(height: ElaraSpacing.xs),
        Text(
          formatLongDate(DateTime.now()),
          style: type.caption(tokens.textSecondaryStrong),
        ),
        const SizedBox(height: ElaraSpacing.xl),
        EmptyState(
          icon: ElaraIcons.timeline,
          title: 'Not enough history yet',
          message: message,
        ),
        if (latest != null) ...[
          const SizedBox(height: ElaraSpacing.md),
          ElaraCard(
            child: Row(
              children: [
                Icon(
                  ElaraIcons.recorded,
                  size: 18,
                  color: tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.sm),
                Expanded(
                  child: Text(
                    'Last start recorded: ${formatShortDate(latest.startDate)}',
                    style: type.body(tokens.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: ElaraSpacing.md),
        TextButton.icon(
          onPressed: () =>
              Navigator.of(context).push(PartnerGuideScreen.route(context)),
          icon: const Icon(ElaraIcons.care),
          label: const Text('Read the phase guide'),
        ),
      ],
    );
  }
}

class _TodayContent extends StatelessWidget {
  const _TodayContent({required this.result});
  final ElaraResult result;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final now = DateTime.now();
    final phaseKey = phaseKeyOf(result.phaseOrUnknown);
    final phaseLabel = result.phase == null
        ? 'Unclassified'
        : phaseLabelOf(result.phase!.phase);
    final preferences = context.watch<PreferencesProvider>();
    final symptoms = context.watch<SymptomsProvider>();

    final historyNotes = HistoryQuality.notesFor(
      starts: context
          .watch<CycleProvider>()
          .cycles
          .map((entry) => entry.startDate)
          .toList(growable: false),
      windowDays: result.windowDays,
    );

    final recommender = const CareRecommender();
    final suggestions = recommender.recommend(
      preferences: preferences.all,
      recentSymptoms: symptoms.recent,
      climate: result.environment,
      today: now,
      phaseKey: phaseKey,
    );

    final general = recommender.generalFor(phaseKey);
    final activePhaseGuide = partnerPhaseFor(phaseKey);
    return ListView(
      padding: ElaraSpacing.pageInsets(context),
      children: [
        ElaraRise(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Today', style: type.headline(tokens.textPrimary, size: 28)),
              const SizedBox(height: ElaraSpacing.xxs),
              Text(
                formatLongDate(now),
                style: type.caption(tokens.textSecondaryStrong),
              ),
            ],
          ),
        ),

        const SizedBox(height: ElaraSpacing.lg),
        ElaraRise(
          child: ProtoHero(
            result: result,
            phaseKey: phaseKey,
            phaseLabel: phaseLabel,
            historyNotes: historyNotes,
            onInfo: result.unavailableReason == null
                ? null
                : () => Navigator.of(context).push(
                    PartnerGuideScreen.route(
                      context,
                      currentPhaseKey: phaseKey,
                    ),
                  ),
          ),
        ),

        if (activePhaseGuide != null) ...[
          const SizedBox(height: ElaraSpacing.lg),
          ElaraRise(
            child: PhaseGuideCard(phase: activePhaseGuide, isCurrent: true),
          ),
        ],

        const SizedBox(height: ElaraSpacing.xl),
        ElaraRise(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProtoSectionHeader(
                title: 'Ways to help today',
                subtitle: 'Swipe a card away if it does not fit today',
              ),
              const SizedBox(height: ElaraSpacing.md),
              ProtoWays(suggestions: suggestions, phaseKey: phaseKey),
              const SizedBox(height: ElaraSpacing.xl),
              ActionCards(
                action: result.action,
                phaseKey: phaseKey,
                general: general,
                unavailableReason: result.unavailableReason,
              ),
            ],
          ),
        ),

        const SizedBox(height: ElaraSpacing.xl),
        ElaraRise(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProtoSectionHeader(
                title: 'Peeks',
                subtitle: 'The day around the estimate',
              ),
              const SizedBox(height: ElaraSpacing.md),
              ProtoPeeks(result: result),
            ],
          ),
        ),

        const SizedBox(height: ElaraSpacing.xl),
        Text(
          'Phase and period dates are estimates from recorded history, not a '
          'medical measurement. Traditional calendars are shown for '
          'information.',
          style: type.caption(tokens.textSecondaryStrong),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
