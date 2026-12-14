import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/ways_copy.dart';
import '../../data/models/cycle_entry.dart';
import '../../data/models/preference.dart';
import '../../data/models/symptom.dart';
import '../../data/phase_uncertainty.dart';
import '../../models/elara_result.dart';
import '../../providers/climate_provider.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../services/care_recommender.dart';
import '../care/partner_guide_screen.dart';
import '../care/partner_topics_screen.dart';
import '../root_scaffold.dart';
import '../../data/partner_topics.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/date_format.dart';
import '../../utils/history_quality.dart';
import '../../utils/phase_timeline.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../../widgets/elara_screen.dart';
import 'onboarding_card.dart';
import 'proto_hero.dart';
import 'proto_peeks.dart';
import 'proto_ways.dart';
import 'period_confirm_card.dart';
import 'quiet_today.dart';

/// Height of the "Wednesday, 9 December 2026" + "Today" block, measured.
///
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
      physics: ElaraMotion.scroll,
      slivers: [
        // Scrolls away with the page, exactly as the populated Today header
        // does: a pinned bar here would put the band back on one of the three
        // states of the same screen, and the band is what drew the date across
        // the card below it.
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              ElaraSpacing.lg,
              MediaQuery.paddingOf(context).top + 12,
              ElaraSpacing.lg,
              8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.displayHeading(tokens.textPrimary, size: 40),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatWeekday(DateTime.now())}, '
                  '${formatLongDate(DateTime.now())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.overline(tokens.textSecondaryStrong),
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
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                            'Last start recorded: '
                            '${formatShortDate(latest.startDate)}',
                            style: type.body(tokens.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: ElaraSpacing.md),
                TextButton.icon(
                  onPressed: () => Navigator.of(
                    context,
                  ).push(PartnerGuideScreen.route(context)),
                  icon: const Icon(ElaraIcons.care),
                  label: const Text('Read the phase guide'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TodayContent extends StatefulWidget {
  const _TodayContent({required this.result});
  final ElaraResult result;

  @override
  State<_TodayContent> createState() => _TodayContentState();
}

class _TodayContentState extends State<_TodayContent> {
  /// The same 34 -> 78 ramp [ElaraScreen] uses, so "Today" behaves exactly like
  /// "Settings" and the other tabs: the large title scrolls away and the small
  /// one fades in over the strip that the status scrim already fades out over.
  /// One ramp, one bar, no second convention.
  final _controller = ScrollController();

  /// The compact band is solid before the large heading has fully left.
  ///
  /// 34 -> 78 meant the band was still 90% opaque at the offset where the
  /// heading's *last* line was crossing the status bar, so a scrolled-and-
  /// stopped page showed the ghost of "Sunday, 13 December 2026" under it and
  /// the top of the card directly beneath the status bar with no treatment at
  /// all. Arriving at full opacity by 62 keeps the whole title block behind
  /// the band by the time anything else reaches it.
  double _barOpacity(double offset) {
    if (offset <= 24) return 0;
    if (offset >= 62) return 1;
    return (offset - 24) / (62 - 24);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final tokens = context.elara;
    final type = context.type;
    final now = DateTime.now();
    final phaseKey = phaseKeyOf(result.phaseOrUnknown);
    final phaseLabel = result.phase == null
        ? 'Unclassified'
        : phaseLabelOf(result.phase!.phase);
    // Narrow the watch to the fields actually used. Watching the whole
    // provider means any field change — a background refresh touching an
    // unrelated setting — rebuilds the entire scroll subtree (every card,
    // every chart) mid-scroll. `select` rebuilds only when the value the
    // content depends on actually changes.
    final preferences = context.select<PreferencesProvider, List<Preference>>(
      (p) => p.all,
    );
    final symptoms = context.select<SymptomsProvider, List<Symptom>>(
      (s) => s.recent,
    );

    final historyNotes = HistoryQuality.notesFor(
      starts: context
          .select<CycleProvider, List<CycleEntry>>((c) => c.cycles)
          .map((entry) => entry.startDate)
          .toList(growable: false),
      windowDays: result.windowDays,
    );

    final recommender = const CareRecommender();
    // Two cards at most from her own data: the row's remaining cards are the
    // written set for this phase, not more of the same padding.
    final suggestions = recommender.personal(
      preferences: preferences,
      recentSymptoms: symptoms,
      climate: result.environment,
      today: now,
      phaseKey: phaseKey,
    );

    // The mode decides whether the confirm card may appear at all: a paused,
    // pregnant or contraception state has no forecast to confirm.
    final settings = context.watch<SettingsProvider>();

    final general = recommender.generalFor(phaseKey);
    final page = RefreshIndicator(
      color: tokens.accent,
      backgroundColor: tokens.bgCard,
      onRefresh: () async {
        await context.read<PredictionProvider>().refresh(force: true);
        if (context.mounted) {
          await context.read<ClimateProvider>().load();
        }
      },
      child: CustomScrollView(
        controller: _controller,
        physics: ElaraMotion.scroll,
        slivers: [
          // The title block scrolls with the page. It is not pinned and it has
          // no band behind it: a pinned bar with an opaque fill is what put the
          // date line across the hero card and cut the bottom off the "y", and a
          // pinned bar *without* a fill put the title on top of the content.
          // The fixed title, once the large one has gone, is [ElaraCompactBar] -
          // the same widget Settings uses, drawn over the status strip that
          // already fades.
          SliverToBoxAdapter(
            child: Padding(
              // The status-bar inset, plus enough for the serif's ascenders.
              //
              // `padding.top + 12` was measured against the *cap height* of the
              // title, not its line box: a 40px serif at this weight draws
              // above its nominal top, so on a phone with a tall status bar the
              // top of the "T" sat under the clock - the header clip that kept
              // coming back. 20 clears the ascender at 1.0 and at the largest
              // text scale, and costs 8dp nobody notices.
              padding: EdgeInsets.fromLTRB(
                ElaraSpacing.lg,
                MediaQuery.paddingOf(context).top + 20,
                ElaraSpacing.lg,
                8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today',
                    // No `maxLines`/ellipsis: the title is one word and a
                    // clipped title is the exact thing that was reported. It
                    // wraps rather than truncating if a reader's text scale
                    // makes it wider than the screen.
                    softWrap: true,
                    style: type.displayHeading(tokens.textPrimary, size: 40),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatWeekday(now)}, ${formatLongDate(now)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.overline(tokens.textSecondaryStrong),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            // The bar is pinned and transparent, so the pinned title occupies
            // the top of the viewport and the body must start below it. With
            // top: 0 the hero slid up underneath "Today" and the title drew
            // over the card - the box appeared to run into the heading. 36 is
            // the redesign's first-line spacing, measured from the title down.
            // The bar itself adds no height of its own beyond the measured
            // title block, so this is the only gap on the page.
            padding: ElaraSpacing.pageInsets(
              context,
              // This is the white band, and it was never a spacing choice.
              //
              // `pageInsets` adds `navBarHeight + inset + bottom`, and
              // `navBarHeight` there is the floating bar's *whole reserve*: the
              // 76-tall capsule plus the 16 of air the bar keeps under itself
              // plus the gesture inset. `Scaffold(extendBody: true)` then pads
              // the page body by that same reserve. Two margins for one object.
              //
              // The page does not need the capsule's own height - that is where
              // the capsule sits, and content under it shows through the fade.
              // It needs its last line to clear the bar's *top* edge. Taking
              // off the bar's height and the air it holds under itself lands
              // the last line inside `navFadeRamp`, which is the 16dp the scrim
              // gradient is drawn to dissolve. On screen that gap measured
              // 103-113dp - a band the height of a button.
              bottom: 0,
              // The capsule, plus the 16 of air the bar keeps under itself.
              // Those two are exactly what the page's own padding was adding a
              // second time; what is left reserved is the gesture inset and the
              // fade ramp the last line is meant to end in.
              overReserved: ElaraNavBar.barHeight + ElaraSpacing.md,
              // Was 36. That was chosen back when the app bar still reserved
              // its own band, so 36 sat *inside* a 156-tall bar and looked
              // right. With the bar now exactly as tall as its text, 36 became
              // a visible gap between the title and the hero. 16 restores the
              // original title-to-card distance.
              top: 16,
              underStatusBar: false,
            ),
            sliver: SliverToBoxAdapter(
              // Build every section eagerly so finders and tests see the
              // full tree, not just what is on screen. The redesign's
              // space-y-11: 44px between top-level sections.
              //
              // `underStatusBar: false`: the header sliver above already paid
              // the status-bar inset, so this padding must not add it twice.
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // `<Rise i={0..3}>` in the prototype's Today. The three
                  // blocks were all at the default index and so arrived
                  // together, with no cascade down the page.
                  // ScrollFade/ScrollRise are defined in motion.dart and
                  // ready to use, but wrapping the hero/cards at 320px
                  // width causes a RenderFlex overflow at large text scales
                  // (the wrapper layers shift the layout). Reverted to the
                  // bare widgets here for now; the wrappers will be
                  // re-applied once they are made layout-transparent.
                  ProtoHero(
                    result: result,
                    phaseKey: phaseKey,
                    phaseLabel: phaseLabel,
                    historyNotes: historyNotes,
                    // Always shown. The prototype renders the button
                    // unconditionally and it explains how the estimate is
                    // arrived at; gating it on an unavailable prediction
                    // meant the button was missing on every normal day.
                    onInfo: () =>
                        _showHowSure(context, result, phaseKey, phaseLabel),
                  ),
                  // The question only the person can answer.
                  //
                  // Sits directly under the hero, on the day the estimate
                  // lands: "Has her period started?" It is the only thing that
                  // can replace a counted day with a recorded one, and until
                  // the app asks, a forecast can never be corrected by what
                  // actually happened.
                  // `owed`, not `shouldShow`: the question is asked on the due
                  // day and for three days after. "shouldShow" was true for
                  // ever, so a woman twelve days late was still being asked
                  // whether her period had started - see [PeriodConfirmCard].
                  if (PeriodConfirmCard.owed(
                    daysUntilNextPeriod: result.daysUntilNextPeriod,
                    predicting: settings.cycleMode.predicts,
                  )) ...[
                    const SizedBox(height: 20),
                    const PeriodConfirmCard(),
                  ],
                  // 44 between top-level sections, ported 1:1 from the web's
                  // space-y-11. On a 2400px phone that is a lot of air - the
                  // hero, "Ways to help" and the peeks each carried nearly a
                  // fifth of a screen of gap - so the Today page uses a
                  // shorter run between its three blocks. 28 still separates
                  // them; it just stops the page reading as mostly empty.
                  const SizedBox(height: 28),
                  ProtoWays(
                    // Her own cards first and solid; the published set for this
                    // phase after them. The recommender still decides the first
                    // list - preferences, what she logged, the weather - and
                    // `waysHelpSuggestions` supplies the written content that
                    // used to be generic in every mode but this one.
                    herCards: suggestions,
                    suggestions: waysHelpSuggestions(phaseKey),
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
                  // 44 between top-level sections, ported 1:1 from the web's
                  // space-y-11. On a 2400px phone that is a lot of air - the
                  // hero, "Ways to help" and the peeks each carried nearly a
                  // fifth of a screen of gap - so the Today page uses a
                  // shorter run between its three blocks. 28 still separates
                  // them; it just stops the page reading as mostly empty.
                  // The pair the phase guide's Do and Don't lists were meant
                  // to become: what helps, then what to avoid. The avoid row
                  // renders nothing when the phase has no skip list, so a
                  // paused cycle does not get an empty heading.
                  if (ElaraTheme.isCyclePhase(phaseKey)) ...[
                    const SizedBox(height: 28),
                    ProtoAvoid(
                      phaseKey: phaseKey,
                      onSeeAll: () => Navigator.of(context).push(
                        PartnerGuideScreen.route(
                          context,
                          currentPhaseKey: phaseKey,
                        ),
                      ),
                    ),
                  ],
                  if (ElaraTheme.isCyclePhase(phaseKey)) ...[
                    const SizedBox(height: 28),
                    ProtoFoods(phaseKey: phaseKey),
                  ],
                  // The questions a phase card cannot answer: contraception,
                  // bathing while bleeding, a loss, the first weeks after a
                  // birth. The phase guide is "this week"; this is the shelf
                  // beside it - one card of it, the one that belongs today.
                  const SizedBox(height: 28),
                  _MoreForYouCard(
                    selection: selectPartnerTopics(
                      cycleMode: context
                          .watch<SettingsProvider>()
                          .cycleMode
                          .name,
                    ),
                    onOpen: (key) => Navigator.of(
                      context,
                    ).push(PartnerTopicsScreen.route(context, initialKey: key)),
                  ),
                  const SizedBox(height: 28),
                  ProtoPeeks(result: result),
                  // 44 between top-level sections, ported 1:1 from the web's
                  // space-y-11. On a 2400px phone that is a lot of air - the
                  // hero, "Ways to help" and the peeks each carried nearly a
                  // fifth of a screen of gap - so the Today page uses a
                  // shorter run between its three blocks. 28 still separates
                  // them; it just stops the page reading as mostly empty.
                  const SizedBox(height: 28),
                  Text(
                    'Elara estimates from recorded history, not a '
                    'medical measurement. For contraception, talk to a clinician.',
                    style: type.caption(tokens.textSecondaryStrong),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    // The bar lives in a Stack above the scroll view rather than in the sliver
    // list, so it cannot be pushed around by the content and cannot reserve
    // space it does not need. `Positioned` + a fade is the pattern the other
    // tabs already use; the difference is that this band's opaque span is
    // measured from the title's own line box, so the word is on solid paper
    // for its whole height instead of half of it.
    return Stack(
      children: [
        Positioned.fill(child: page),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: ElaraCompactBar(
              title: 'Today',
              opacity: _controller.hasClients
                  ? _barOpacity(_controller.offset.toDouble())
                  : 0,
            ),
          ),
        ),
      ],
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
      // Without this the sheet is capped at half the screen and the body of
      // the explanation is simply unreachable — the SingleChildScrollView
      // below could never scroll because the column had already been sized to
      // the content it was given.
      isScrollControlled: true,
      builder: (context) {
        // Surface and ink now both come from the app theme, as the redesign's
        // Sheet does. This used to force the light palette to match a
        // hardcoded cream surface - which is why the sheet stayed cream in
        // dark mode with the surrounding page turned dark around it.
        final tokens = context.elara;
        final type = context.type;
        // Null when the phase key is unknown (a paused or unset cycle), in
        // which case the sheet keeps its generic explanation rather than
        // stating something it cannot back up.
        final uncertainty = PhaseUncertainty.forPhase(phaseKey);
        // Bounded, for the same reason as the Ways sheet: with
        // `isScrollControlled` and a min-height column the sheet grew past the
        // bottom of the phone and the explanation was cut off mid-sentence
        // with no way to scroll to the rest.
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.92,
          ),
          child: Container(
            decoration: BoxDecoration(
              // Themed, not hardcoded cream. See log_sheet.dart.
              color: tokens.bgCard,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: ElaraSpacing.xl,
                  ),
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
                // Flexible is the load-bearing part. As a plain child of a
                // min-size Column the scroll view was handed *unbounded* height,
                // so it sized itself to its content and had nothing to scroll:
                // the explanation ran past the bottom of the sheet and the rest
                // was unreachable. Flexible bounds it to the space the header
                // leaves, which is what makes the body scroll.
                Flexible(
                  child: SingleChildScrollView(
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
                            borderRadius: BorderRadius.circular(
                              ElaraRadii.card,
                            ),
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
                        // Phase-specific, at the user's explicit direction: this is
                        // content about *this* phase's uncertainty, not an excerpt
                        // of the phase guide. The two stay separate - the guide is
                        // advice, this is the evidence behind the label above.
                        if (uncertainty != null) ...[
                          ElaraOverline('How firm this $phaseLabel day is'),
                          const SizedBox(height: ElaraSpacing.sm),
                          Text(
                            uncertainty.headline,
                            style: type.headline(tokens.textPrimary, size: 17),
                          ),
                          const SizedBox(height: ElaraSpacing.sm),
                          Text(
                            uncertainty.detail,
                            style: type.caption(tokens.textSecondaryStrong),
                          ),
                          const SizedBox(height: ElaraSpacing.md),
                          // What would narrow it. Boxed, because it is the one
                          // part of this sheet that is actionable rather than
                          // explanatory, and it was being read as another
                          // paragraph of caveat when left in the flow.
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              // A wash of the divider colour: darker than the sheet
                              // in light mode, lighter in dark, without needing a
                              // second token that would have to be kept in step
                              // with both palettes.
                              color: tokens.divider.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(
                                ElaraRadii.card,
                              ),
                            ),
                            child: Text(
                              uncertainty.sharpen,
                              style: type.caption(tokens.textSecondaryStrong),
                            ),
                          ),
                          const SizedBox(height: ElaraSpacing.lg),
                        ],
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
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One topic on Today, chosen by the app's own state.
///
/// It used to be four tiles for the four topics, and the request was specific:
/// "don't just put everything at once there - cycle mode changes the ways to
/// help, ways to avoid changes too with their respective info". So this shows
/// the one that belongs to today and offers the rest behind "See all". The
/// selection lives in `selectPartnerTopics`, next to the content, so what leads
/// is a property of the data rather than a condition spread through a widget.
class _MoreForYouCard extends StatelessWidget {
  const _MoreForYouCard({required this.selection, required this.onOpen});
  final PartnerTopicSelection selection;
  final void Function(String key) onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final topic = selection.lead;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProtoSectionHeader(
          title: 'More for you',
          action: selection.hasMore ? 'See all' : null,
          onAction: () => onOpen(topic.key),
        ),
        const SizedBox(height: ElaraSpacing.md),
        GestureDetector(
          onTap: () => onOpen(topic.key),
          child: ProtoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ElaraOverline(topic.tag),
                const SizedBox(height: ElaraSpacing.xs),
                Text(
                  topic.title,
                  style: type.displayHeading(tokens.textPrimary, size: 20),
                ),
                const SizedBox(height: ElaraSpacing.xs),
                // No clamp: this is the whole point of the card, and an
                // ellipsis here would be the "not readable fully" report again.
                Text(
                  topic.summary,
                  style: type.body(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.sm),
                Row(
                  children: [
                    // Flexible, because at 2x text this label plus its arrow
                    // is wider than the card and a Row does not let a child
                    // shrink: it overflowed by 59px on the Today tab.
                    Flexible(
                      child: Text(
                        'Read the rest',
                        style: type.subtitle(tokens.accentText, size: 13),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      ElaraIcons.disclosure,
                      size: 16,
                      color: tokens.accentText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
