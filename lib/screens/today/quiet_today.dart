import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/models/cycle_mode.dart';
import '../../providers/climate_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../services/care_recommender.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../care/partner_guide_screen.dart';
import 'care_suggestions.dart';
import 'climate_strip.dart';
import 'day_notes.dart';
import 'lunar_strip.dart';

class QuietToday extends StatelessWidget {
  const QuietToday({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final settings = context.watch<SettingsProvider>();
    final preferences = context.watch<PreferencesProvider>();
    final symptoms = context.watch<SymptomsProvider>();
    final climate = context.watch<ClimateProvider>().snapshot;
    final mode = settings.cycleMode;
    final suggestions = const CareRecommender().recommend(
      preferences: preferences.all,
      recentSymptoms: symptoms.recent,
      climate: climate,
      today: DateTime.now(),
      phaseKey: 'unknown',
    );
    final now = DateTime.now();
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
                    _formatLongDate(now),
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
            // Build every section eagerly so finders and tests see the
            // full tree, not just what is on screen.
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ModePanel(
                  mode: mode,
                  reason: settings.pauseReason,
                  since: settings.pauseSince,
                ),
                const SizedBox(height: ElaraSpacing.section),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElaraSection(
                      // The prototype's section header is "Ways to help"; only
                      // the expanded sheet says "Ways to help today".
                      title: 'Ways to help',
                      children: [
                        CareSuggestions(
                          suggestions: suggestions,
                          phaseKey: 'unknown',
                        ),
                        const SizedBox(height: ElaraSpacing.lg),
                        Text(
                          'These come from what she\u2019s told you, what she\u2019s reported, '
                          'and the weather. Where a phase would normally decide what to '
                          'say, the app skips that part here.',
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                      ],
                    ),
                    const SizedBox(height: ElaraSpacing.xs),
                    TextButton.icon(
                      onPressed: () =>
                          Navigator.of(context).push(
                          PartnerGuideScreen.route(context),
                        ),
                      icon: const Icon(ElaraIcons.care),
                      label: const Text('Read the phase guide'),
                    ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.section),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const DayNotes(),
                    if (climate != null) ...[
                      const SizedBox(height: ElaraSpacing.xl),
                      ClimateStrip(snapshot: climate, phaseKey: 'unknown'),
                    ],
                    const SizedBox(height: ElaraSpacing.xl),
                    LunarStrip(date: DateTime.now()),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.section),
                Text(
                  'Bleeding you log here is kept either way, and it\u2019s still there '
                  'when prediction starts again.',
                  style: type.caption(tokens.textSecondaryStrong),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

}

class _ModePanel extends StatelessWidget {
  const _ModePanel({
    required this.mode,
    required this.reason,
    required this.since,
  });
  final CycleMode mode;
  final PauseReason? reason;
  final DateTime? since;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final copy = _copyFor(mode, reason);
    return ElaraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The prototype puts the icon in a filled circle *above* the title,
          // and sets the title in the display serif. The port had a small
          // inline glyph and a sans 17px title, which is what made this panel
          // read as a system warning rather than as the app speaking.
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.divider,
              shape: BoxShape.circle,
            ),
            child: Icon(
              ElaraIcons.pause,
              size: 20,
              color: tokens.textSecondaryStrong,
            ),
          ),
          const SizedBox(height: ElaraSpacing.lg),
          Text(
            copy.title,
            style: type.displayHeading(tokens.textPrimary, size: 26),
          ),
          const SizedBox(height: ElaraSpacing.sm),
          for (final paragraph in copy.paragraphs) ...[
            Text(paragraph, style: type.body(tokens.textSecondaryStrong)),
            const SizedBox(height: ElaraSpacing.sm),
          ],
          if (since != null && mode != CycleMode.predicting)
            Text(
              'Quiet since ${_formatShortDate(since!)}.',
              style: type.caption(tokens.textSecondaryStrong),
            ),
          const SizedBox(height: ElaraSpacing.md),
          Wrap(
            spacing: ElaraSpacing.sm,
            runSpacing: ElaraSpacing.sm,
            children: [
              // The prototype's `<Button>` in its default primary variant.
              ProtoButton(
                variant: ProtoButtonVariant.primary,
                onPressed: () => _resume(context),
                child: const Text('Start predicting again'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _resume(BuildContext context) async {
    final settings = context.read<SettingsProvider>();
    final ok = await settings.setCycleMode(CycleMode.predicting);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(settings.lastError ?? 'Could not change that setting.'),
        ),
      );
    }
  }
}

({String title, List<String> paragraphs}) _copyFor(
  CycleMode mode,
  PauseReason? reason,
) {
  switch (mode) {
    case CycleMode.predicting:
      return (title: 'Elara is predicting', paragraphs: const []);
    case CycleMode.hormonalContraception:
      return (
        title: 'The forecast is paused while she is on hormonal contraception',
        paragraphs: const [
          'Pills, implants, injections and most hormonal IUDs stop ovulation. '
              'The bleeding they cause isn\u2019t the end of a cycle, so a date '
              'worked out from those days would be a guess about something that '
              'isn\u2019t happening.',
          'Everything else still works. Log the days she bleeds, log how she '
              'feels, keep your notes, keep the reminders.',
        ],
      );
    case CycleMode.paused:
      switch (reason) {
        case PauseReason.pregnancy:
          return (
            title: 'Prediction paused',
            paragraphs: const [
              'A pregnancy isn\u2019t a cycle, and counting days through one would '
                  'be nonsense dressed up as arithmetic.',
              'Her history is still here. Whatever you log now is kept, and '
                  'prediction can start again whenever it\u2019s useful.',
            ],
          );
        case PauseReason.loss:
          return (
            title: 'Prediction paused',
            paragraphs: const [
              'Nothing here is counting days. Bleeding after a loss doesn\u2019t '
                  'follow a cycle\u2019s pattern, and a countdown would be both '
                  'wrong and unkind.',
              'The first period after a loss can take weeks to come. That '
                  'isn\u2019t a late period, so Elara won\u2019t call it one.',
            ],
          );
        case PauseReason.postpartum:
          return (
            title: 'Prediction paused',
            paragraphs: const [
              'After a birth, cycles take time to come back. Often months, and '
                  'longer still while breastfeeding. There\u2019s no schedule to '
                  'estimate from until one exists again.',
              'Her history is kept. Log bleeding whenever it comes back, and '
                  'turn prediction on when it does.',
            ],
          );
        case PauseReason.other:
        case null:
          return (
            title: 'Prediction paused',
            paragraphs: const [
              'Elara isn\u2019t estimating a next period. You chose this, and you '
                  'can undo it anytime.',
              'Her history is kept, and logging still works.',
            ],
          );
      }
  }
}

const List<String> _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
String _formatLongDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';
String _formatShortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1].substring(0, 3)} ${date.year}';
