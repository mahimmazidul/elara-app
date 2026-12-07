import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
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
    return _TodayContent(result: result);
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
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 156,
          automaticallyImplyLeading: false,
          elevation: 0,
          toolbarHeight: 64,
          backgroundColor: tokens.bgPrimary,
          surfaceTintColor: Colors.transparent,
          flexibleSpace: FlexibleSpaceBar(
            centerTitle: false,
            collapseMode: CollapseMode.parallax,
            expandedTitleScale: 1.0,
            titlePadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today',
                  style: type.displayHeading(tokens.textPrimary, size: 40),
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Text(
                  formatLongDate(DateTime.now()),
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: ElaraSpacing.pageInsets(
            context,
            top: 0,
            underStatusBar: false,
          ),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == 0) {
                  return EmptyState(
                    icon: ElaraIcons.timeline,
                    title: 'Not enough history yet',
                    message: message,
                  );
                }
                if (index == 1 && latest != null) {
                  return Padding(
                    padding: const EdgeInsets.only(top: ElaraSpacing.md),
                    child: ElaraCard(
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
                              'Last start recorded: '
                              '${formatShortDate(latest.startDate)}',
                              style: type.body(tokens.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(
                    top: ElaraSpacing.md,
                  ),
                  child: TextButton.icon(
                    onPressed: () =>
                        Navigator.of(context).push(
                          PartnerGuideScreen.route(context),
                        ),
                    icon: const Icon(ElaraIcons.care),
                    label: const Text('Read the phase guide'),
                  ),
                );
              },
              childCount: 3,
            ),
          ),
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
    return RefreshIndicator(
      color: tokens.accent,
      backgroundColor: tokens.bgCard,
      onRefresh: () async {
        await context.read<PredictionProvider>().refresh(force: true);
        if (context.mounted) {
          await context.read<ClimateProvider>().load();
        }
      },
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 156,
            automaticallyImplyLeading: false,
            elevation: 0,
            toolbarHeight: 64,
            backgroundColor: tokens.bgPrimary,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              // The redesign's Screen: a large display title that collapses
              // into a compact bar on scroll. Parallax collapse is the
              // flicker-free canonical Flutter approach.
              centerTitle: false,
              collapseMode: CollapseMode.parallax,
              expandedTitleScale: 1.0,
              titlePadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today',
                    style: type.displayHeading(tokens.textPrimary, size: 40),
                  ),
                  const SizedBox(height: ElaraSpacing.xs),
                  Text(
                    formatLongDate(now),
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: ElaraSpacing.pageInsets(
              context,
              top: 0,
              underStatusBar: false,
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => _todaySection(
                  context,
                  index,
                  tokens,
                  type,
                  result,
                  phaseKey,
                  phaseLabel,
                  historyNotes,
                  suggestions,
                  general,
                ),
                childCount: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _todaySection(
    BuildContext context,
    int index,
    ElaraTokens tokens,
    ElaraTypography type,
    ElaraResult result,
    String phaseKey,
    String phaseLabel,
    List<HistoryNote> historyNotes,
    List<CareSuggestion> suggestions,
    List<CareSuggestion> general,
  ) {
    // The redesign's space-y-11: 44px between Today's top-level sections.
    final hasTop = index > 0;
    final body = switch (index) {
      0 => ElaraRise(
            child: ProtoHero(
              result: result,
              phaseKey: phaseKey,
              phaseLabel: phaseLabel,
              historyNotes: historyNotes,
              onInfo: result.unavailableReason == null
                  ? null
                  : () =>
                      _showHowSure(context, result, phaseKey, phaseLabel),
            ),
          ),
      1 => ElaraRise(
            child: ProtoWays(
              suggestions: suggestions,
              phaseKey: phaseKey,
              general: general,
              onOpenPhaseGuide: ElaraTheme.isCyclePhase(phaseKey)
                  ? () => Navigator.of(context).push(
                      PartnerGuideScreen.route(
                        context,
                        currentPhaseKey: phaseKey,
                      ),
                    )
                  : null,
            ),
          ),
      2 => ElaraRise(
            child: ProtoPeeks(result: result),
          ),
      _ => Text(
            'Elara estimates from the dates you record. For contraception, '
            'talk to a clinician.',
            style: type.caption(tokens.textSecondaryStrong),
            textAlign: TextAlign.center,
          ),
    };
    return Padding(
      padding: hasTop
          ? const EdgeInsets.only(top: ElaraSpacing.section)
          : EdgeInsets.zero,
      child: body,
    );
  }

  /// The redesign's "How sure is this?" sheet, opened by the hero's info
  /// button. It states what the estimate rests on and what it does not claim,
  /// rather than pushing a full phase-guide page.
  void _showHowSure(
    BuildContext context,
    ElaraResult result,
    String phaseKey,
    String phaseLabel,
  ) {
    final window = result.window;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final tokens = context.elara;
        final type = context.type;
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFFFFFEFB),
            borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: ElaraSpacing.sm),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.textSecondaryStrong.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: ElaraSpacing.md),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.xl),
                child: Text(
                  'How sure is this?',
                  style: type.displayHeading(tokens.textPrimary),
                ),
              ),
              const SizedBox(height: ElaraSpacing.xs),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ElaraSpacing.xl,
                  vertical: ElaraSpacing.sm,
                ),
                child: Text(
                  'What the estimate rests on, and what it does not claim.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ),
              const SizedBox(height: ElaraSpacing.md),
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  ElaraSpacing.xl,
                  0,
                  ElaraSpacing.xl,
                  ElaraSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: tokens.bgCard,
                        borderRadius: BorderRadius.circular(ElaraRadii.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ElaraOverline('Next period'),
                          const SizedBox(height: ElaraSpacing.sm),
                          Text(
                            '${formatShortDate(window.start)} to '
                            '${formatShortDate(window.end)}',
                            style: type.displayNumber(
                              tokens.textPrimary,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: ElaraSpacing.xs),
                          Text(
                            'Centred on ${formatShortDate(result.nextPeriodDate)}. '
                            'A steady history gives a day or two either side; '
                            'an irregular one gives a week.',
                            style: type.caption(tokens.textSecondaryStrong),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: ElaraSpacing.lg),
                    Text(
                      'The phase ($phaseLabel) is worked out from the '
                      'recorded starts. Three estimators run on those dates and '
                      'agree on a cycle length of ${result.cycleLength} days. '
                      'Where they disagree, the window widens instead of hiding '
                      'it.',
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                    const SizedBox(height: ElaraSpacing.sm),
                    Text(
                      'The score of ${(result.confidence * 100).round()}% is a '
                      'heuristic, not a probability. A calendar cannot confirm '
                      'ovulation, and no day is made safe by it.',
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
