import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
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
import 'quiet_today.dart';

/// Height of the "Wednesday, 9 December 2026" + "Today" block, measured.
///
/// The app bar's flexible space bottom-aligns its title, so `expandedHeight` is
/// exactly the distance from the status bar to the first line of the page. A
/// fixed number there is therefore a fixed gap, and two of them (156, then 120)
/// were both too big. Measuring the block makes the bar the size of its content
/// and nothing more - no gap, at any text scale.
double _titleBlockHeight(BuildContext context) {
  final type = context.type;
  final tokens = context.elara;
  final scaler = MediaQuery.textScalerOf(context);

  double line(TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: 'Ag', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }

  final eyebrow = line(type.overline(tokens.textSecondaryStrong));
  final title = line(type.displayHeading(tokens.textPrimary, size: 40));
  // 6 is the gap between them; 8 is the title block's own bottom padding.
  // The title now sits on top, so the block is the same height either way -
  // only the 6dp gap under the heading changed, tightened because a 40pt serif
  // followed by a 2dp gap and an overline reads as one unit.
  return title + 6 + eyebrow + 8;
}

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
            title: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Today',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.displayHeading(tokens.textPrimary, size: 40),
                  ),
                  const SizedBox(height: ElaraSpacing.xs),
                  Text(
                    formatLongDate(DateTime.now()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ],
              ),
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

  double _barOpacity(double offset) {
    if (offset <= 34) return 0;
    if (offset >= 78) return 1;
    return (offset - 34) / (78 - 34);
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
    final preferences =
        context.select<PreferencesProvider, List<Preference>>(
      (p) => p.all,
    );
    final symptoms =
        context.select<SymptomsProvider, List<Symptom>>((s) => s.recent);

    final historyNotes = HistoryQuality.notesFor(
      starts: context
          .select<CycleProvider, List<CycleEntry>>((c) => c.cycles)
          .map((entry) => entry.startDate)
          .toList(growable: false),
      windowDays: result.windowDays,
    );

    final recommender = const CareRecommender();
    final suggestions = recommender.recommend(
      preferences: preferences,
      recentSymptoms: symptoms,
      climate: result.environment,
      today: now,
      phaseKey: phaseKey,
    );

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
          SliverAppBar(
            pinned: true,
            // No gap: the app bar is exactly tall enough to hold the date and
            // the title, so the title starts at the top of the page instead of
            // sitting at the bottom of a reserved band. `expandedHeight` is
            // what the date and title are bottom-aligned inside, so a fixed
            // value there *is* the gap - 156 gave ~78dp of blank bar above the
            // date, and 120 still gave ~49dp in a CI render. Measuring the
            // title block is the only way for the number to be the content and
            // nothing else, and it holds at every text scale because the block
            // is measured after the scale is applied.
            // Not `56 +` anything: the 56 was a collapsed-toolbar allowance
            // left over from when the bar had a fill, and it read as a band of
            // empty bar above the date. The title block is the height, full
            // stop, so the date starts at the very top edge.
            expandedHeight: math.max(56, _titleBlockHeight(context)),
            automaticallyImplyLeading: false,
            elevation: 0,
            // The collapsed strip. Kept below the expanded height always (the
            // assert in SliverAppBar) and no taller than the title needs, so
            // collapsing does not reserve more room than the text uses.
            toolbarHeight: math.min(44, _titleBlockHeight(context)),
            // Transparent, as asked: no filled bar and no rule. The title
            // rides over the content once it collapses. `scrolledUnder
            // elevation` has to be zero too, or Material paints its own tint
            // on top and the bar reappears in all but name.
            backgroundColor: Colors.transparent,
            surfaceTintColor: Colors.transparent,
            scrolledUnderElevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              // The redesign's Screen: a large display title that collapses
              // into a compact bar on scroll. Parallax collapse is the
              // flicker-free canonical Flutter approach.
              centerTitle: false,
              collapseMode: CollapseMode.parallax,
              expandedTitleScale: 1.0,
              titlePadding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              // A scrim behind the title.
              //
              // The bar is transparent and pinned, which is what was asked for,
              // but a transparent pinned title means the page scrolls *under*
              // it - and on a real phone that put the black serif "Today" on
              // top of the dark red hero card, so neither was readable. This
              // paints the page's own background colour behind the title and
              // fades it out before the content, so the title always has
              // something to sit on while the bar still reads as transparent
              // (there is no edge, and no filled rectangle over the content).
              background: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      tokens.bgPrimary,
                      tokens.bgPrimary,
                      tokens.bgPrimary.withValues(alpha: 0),
                    ],
                    // Opaque until 0.86, not 0.62. At 0.62 the fill had begun
                    // fading inside the title's own line box, so the hero's
                    // gold showed through around the letters and "Today" sat on
                    // two backgrounds at once. The glyphs have to be on solid
                    // paper for the film to close above the content, so the
                    // fade only starts once the title is behind it.
                    stops: const [0, 0.86, 1],
                  ),
                ),
                child: const SizedBox.expand(),
              ),
              title: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // "Today" over the date, not under it.
                    //
                    // This follows the prototype's eyebrow-above-title slot the
                    // other way round, and deliberately: on the home screen the
                    // *screen name* is the thing you orient by, and it was
                    // reading as a subtitle to its own dateline. The heading is
                    // the word "Today"; "Thursday, 10 December" is what it
                    // describes.
                    Text(
                      'Today',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.displayHeading(tokens.textPrimary, size: 40),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      // `Monday, 7 December 2026`: the prototype's
                      // `${fmtWeekday(today)}, ${fmtLong(today)}`. The
                      // weekday is the one thing an eyebrow on a cycle screen
                      // is there to establish.
                      '${formatWeekday(now)}, ${formatLongDate(now)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: type.overline(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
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
              // The last tile had 145dp of air under it: `pageInsets` defaults
              // to bottom: xxl (32) *plus* the 88 nav bar plus the gesture
              // inset. On a 2400px phone that is most of a screen of nothing
              // after the peeks row, which is why the tiles read as cut off -
              // there was empty space below them, not a clipping bug. 0 leaves
              // the bar and the system inset, which is what clearing the nav
              // bar actually needs.
              bottom: 0,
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
              // The 36 here is the redesign's `pt-[36px]` for the first line
              // under the title bar. The SliverAppBar above already reserves
              // its own 156, and `underStatusBar: false` means this padding is
              // not adding the inset a second time either. Without this the app
              // bar's blank toolbar band ran straight into the hero, and the
              // "gap from the notification bar" was the bar itself.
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
                  // 44 between top-level sections, ported 1:1 from the web's
                  // space-y-11. On a 2400px phone that is a lot of air - the
                  // hero, "Ways to help" and the peeks each carried nearly a
                  // fifth of a screen of gap - so the Today page uses a
                  // shorter run between its three blocks. 28 still separates
                  // them; it just stops the page reading as mostly empty.
                  const SizedBox(height: 28),
                  ProtoWays(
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
                  // beside it.
                  const SizedBox(height: 28),
                  _MoreForYouCard(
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

/// The entry point to the topics that are not one phase of the cycle.
///
/// A row of small tiles rather than a single "see all" arrow: the four topics
/// answer four different questions, and a partner looking for the contraception
/// one should not have to open a list and scan for it.
class _MoreForYouCard extends StatelessWidget {
  const _MoreForYouCard({required this.onOpen});
  final void Function(String key) onOpen;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProtoSectionHeader(
          title: 'More for you',
          action: 'See all',
          onAction: () => onOpen(partnerTopics.first.key),
        ),
        const SizedBox(height: ElaraSpacing.xs),
        Text(
          'Not about one week of the month: contraception, baths while she is '
          'bleeding, a loss, and the first weeks after a birth.',
          style: type.caption(tokens.textSecondaryStrong),
        ),
        const SizedBox(height: ElaraSpacing.md),
        Wrap(
          spacing: ElaraSpacing.sm,
          runSpacing: ElaraSpacing.sm,
          children: [
            for (final topic in partnerTopics)
              GestureDetector(
                onTap: () => onOpen(topic.key),
                child: Container(
                  // Comfortably tappable: 44dp minimum, which these clear on
                  // their own without padding the row out.
                  padding: const EdgeInsets.symmetric(
                    horizontal: ElaraSpacing.md,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgCard,
                    borderRadius: BorderRadius.circular(ElaraRadii.chip),
                    border: Border.all(color: tokens.divider),
                  ),
                  child: Text(
                    topic.tag,
                    style: type.subtitle(tokens.textPrimary, size: 13),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
