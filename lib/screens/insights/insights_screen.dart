import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/database_helper.dart';
import '../../data/date_keys.dart';
import '../../data/models/climate_snapshot.dart';
import '../../models/elara_result.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/phase_timeline.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import 'insights_stats.dart';
import 'redesign_charts.dart';
import 'cycle_length_page.dart';
import 'prediction_page.dart';
import 'heat_cycle_page.dart';

/// The redesign's Insights: summary first, then the chart, then the method -
/// all on one screen. A 3-up stat card (average / ±SD / forecast score), the
/// cycle-length lollipop chart, the estimate card with the estimator rows,
/// and the heat chart with phases drawn behind it.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});
  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  List<ClimateSnapshot>? _climateHistory;
  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final all = await DatabaseHelper.instance.getAllClimateSnapshots();
      if (!mounted) return;
      setState(() {
        _climateHistory = all;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _climateHistory = const [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    // Narrow the watch to the fields the list actually reads. Watching the
    // whole providers means any unrelated field change rebuilds the entire
    // scroll content — all four chart cards — mid-scroll.
    final cycles = context.watch<CycleProvider>();
    final lengths = cycles.completedLengths;
    final result = context.select<PredictionProvider, ElaraResult?>(
      (p) => p.result,
    );

    final points = InsightsStats.heatPoints(_climateHistory);
    final mean = InsightsStats.mean(lengths);
    final sd = InsightsStats.sampleSd(lengths);
    final steady = sd < 1.5 ? 'Steady' : sd < 3.5 ? 'Fairly regular' : 'Irregular';

    // The chart tints itself with today's phase, so open Insights in the
    // luteal phase and the band is amber rather than green.
    final todayPhase = result == null
        ? 'follicular'
        : phaseKeyOf(result.phaseOrUnknown);

    // `completedLengths` runs oldest to newest, so the chart reads
    // left-to-right in time and needs no reversal. The prototype labels each
    // length with `starts[len - 1 - (n - i)]` — that is `firstStart + i - 1`,
    // the start *before* the one the interval closed on. Using
    // `firstStart + i` (each length's own start) put every label one month
    // late: the reference's four dots over 28/29/29/30 read Aug Sep Sep Oct,
    // and the same data read Sep Sep Oct Nov here.
    final n = lengths.length;
    final firstStart = cycles.cycles.isNotEmpty
        ? cycles.cycles.length - n
        : -1;
    final items = [
      for (var i = 0; i < n; i++)
        (
          label: firstStart + i - 1 >= 0
              ? _monthShort(
                  dateOnly(cycles.cycles[firstStart + i - 1].startDate),
                )
              : _monthShort(DateTime.now()),
          days: lengths[i],
        ),
    ];

    // The estimators from the contributing engines, with the fused answer.
    final estimators = result == null
        ? const <({String label, String? note, double days})>[]
        : [
            for (final engine in result.prediction.contributingEngines)
              (
                label: engine.engineName,
                note: null,
                days: engine.predictedLength,
              ),
          ];

    return RefreshIndicator(
      color: tokens.accent,
      backgroundColor: tokens.bgCard,
      onRefresh: () async {
        await context.read<PredictionProvider>().refresh(force: true);
        await _loadHistory();
      },
      child: ListView(
        padding: ElaraSpacing.pageInsets(context),
        children: [
          // The prototype's Screen title: display serif, 40px.
          Text(
            'Insights',
            style: type.display(tokens.textPrimary, size: 40),
          ),
          const SizedBox(height: ElaraSpacing.xxs),
          Text(
            'What the last few cycles actually did.',
            style: type.caption(tokens.textSecondaryStrong),
          ),
          const SizedBox(height: ElaraSpacing.xl),

          // 3-up stat card.
          // The prototype is `<Rise i={0}> … <Rise i={3}>` on this screen
          // (`.rise { animation-delay: calc(var(--i) * 60ms) }`). Every block
          // here was left at the default index, so the four cards rose on the
          // same beat and the screen had no entrance cascade at all.
          ElaraRise(
            index: 0,
            child: _StatCard(
              entries: [
                (value: mean.toStringAsFixed(1), unit: 'days', label: 'Average cycle'),
                (value: '±${sd.toStringAsFixed(1)}', unit: 'days', label: steady),
                (
                  value: result == null
                      ? '-'
                      : (result.confidence * 100).round().toString(),
                  unit: '%',
                  label: 'Forecast score',
                ),
              ],
            ),
          ),

          const SizedBox(height: ElaraSpacing.xl),

          // Cycle length chart.
          ElaraRise(
            index: 1,
            child: _ChartCard(
                eyebrow: 'Cycle length',
                detailsLabel: 'Open detailed cycle length',
                onOpenDetails: _openCycleLength,
                headline: _headline(mean, sd, lengths),
                foot: _Disclosure(
                  phase: todayPhase,
                  title: 'How to read this',
                  body: 'Each dot is one completed cycle. The dashed line is the '
                      'average and the shaded band is one standard deviation. A '
                      'steady cycle sits tight around the line.',
                ),
                // `color-mix(in oklab, var(--phase) 16%, transparent)`:
                // the band and the dots take today's phase colour, so the
                // chart changes with the cycle instead of always being green.
                child: LengthChart(
                  items: items,
                  mean: mean,
                  sd: sd,
                  phase: todayPhase,
                ),
              ),
          ),

          const SizedBox(height: ElaraSpacing.xl),

          // The estimate.
          ElaraRise(
            index: 2,
            child: result == null
                ? _ChartCard(
                    eyebrow: 'The estimate',
                    detailsLabel: 'Open prediction method',
                    onOpenDetails: _openPrediction,
                    headline: 'The forecast is paused.',
                    child: Text(
                      'History is kept as it is. The chart above still '
                      'describes the recorded cycles.',
                      style: type.body(tokens.textSecondaryStrong),
                    ),
                  )
                : _ChartCard(
                    eyebrow: 'The estimate',
                    detailsLabel: 'Open prediction method',
                    onOpenDetails: _openPrediction,
                    headline:
                        'Next period ${_fmtDM(result.nextPeriodDate)}, give or take '
                        '${result.windowDays} days.',
                    foot: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ProtoBadge(
                                'Score ${(result.confidence * 100).round()}%',
                                tone: ProtoBadgeTone.phase),
                            const SizedBox(width: ElaraSpacing.sm),
                            ProtoBadge('${lengths.length + 1} recorded starts'),
                          ],
                        ),
                        const SizedBox(height: ElaraSpacing.md),
                        _Disclosure(
                          phase: todayPhase,
                          title: 'How the prediction was made',
                          body: 'Three estimators run on the recorded starts and '
                              'their average is rounded to a whole day. The '
                              'window is the spread of every logged interval, '
                              'never less than two days. The score is a '
                              'heuristic, not a calibrated probability, and the '
                              'window is an uncertainty radius, not a confidence '
                              'interval.',
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          estimators.isEmpty
                              ? 'No estimator detail available.'
                              : _estimatorLine(estimators, result.cycleLength),
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                        const SizedBox(height: ElaraSpacing.md),
                        EstimatorRows(
                          estimators: estimators,
                          fused: result.cycleLength,
                        ),
                      ],
                    ),
                  ),
          ),

          const SizedBox(height: ElaraSpacing.xl),

          // Heat chart.
          ElaraRise(
            index: 3,
            child: _ChartCard(
                eyebrow: 'Around her',
                detailsLabel: 'Open heat and cycle details',
                onOpenDetails: _openHeatCycle,
                headline: points.isEmpty
                    ? 'No weather recorded yet.'
                    : 'Heat index is '
                            '${points.last.heatIndex.toStringAsFixed(0)}°C today.',
                foot: _Disclosure(
                  phase: todayPhase,
                  title: 'Why heat, and why with phases',
                  body: 'Heat index rather than air temperature, because it is '
                      'what the body feels with humidity. The phases are drawn '
                      'behind it so you can see whether hot stretches line up '
                      'with harder days. It is a picture, not a finding.',
                ),
                child: points.isEmpty
                    ? const EmptyState(
                        icon: ElaraIcons.heat,
                        title: 'No climate history yet',
                        message: 'Heat index is recorded as the app is used each day.',
                      )
                    : HeatChart(
                        history: points
                            .map((p) => (date: dateKey(p.date), heatIndex: p.heatIndex))
                            .toList(),
                        phaseAt: (key) => _phaseAt(context, key),
                        todayKey: dateKey(DateTime.now()),
                      ),
              ),
          ),

          const SizedBox(height: ElaraSpacing.xl),
          Text(
            'Everything here is computed on this phone from the dates she has '
            'recorded.',
            style: type.caption(tokens.textSecondaryStrong),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _openCycleLength() {
    Navigator.of(context).push(CycleLengthPage.route(context));
  }

  void _openPrediction() {
    Navigator.of(context).push(PredictionPage.route(context));
  }

  void _openHeatCycle() {
    Navigator.of(context).push(HeatCyclePage.route(context));
  }

  String _phaseAt(BuildContext context, String key) {
    final cycles = context.read<CycleProvider>();
    final result = context.read<PredictionProvider>().result;
    final latest = cycles.latest;
    if (latest == null || result == null) return 'unknown';
    final date = _parseKey(key);
    if (date == null) return 'unknown';
    final timeline = PhaseTimeline(
      lastPeriodStart: latest.startDate,
      cycleLength: result.cycleLength,
      periodDuration: latest.duration,
      today: DateTime.now(),
    );
    return timeline.dayFor(date).key;
  }

  String _estimatorLine(
      List<({String label, String? note, double days})> estimators, int fused) {
    final spread = estimators.map((e) => e.days).toList();
    if (spread.isEmpty) return '';
    final diff = spread.reduce(math.max) - spread.reduce(math.min);
    return diff < 0.5
        ? 'The estimators agree to within ${diff.toStringAsFixed(1)} days, so the window can stay narrow.'
        : 'The estimators differ by ${diff.toStringAsFixed(1)} days, so the window widens to cover it.';
  }

  String _headline(double mean, double sd, List<int> lengths) {
    if (lengths.isEmpty) return 'Not enough cycles yet.';
    if (sd < 1.5) {
      return 'Steady. Cycles stay within a day or two of ${mean.toStringAsFixed(0)} days.';
    }
    if (sd < 3.5) {
      return 'Fairly regular, drifting about ${sd.toStringAsFixed(1)} days either way.';
    }
    final min = lengths.reduce(math.min);
    final max = lengths.reduce(math.max);
    return 'Irregular. Cycles have ranged from $min to $max days.';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.entries});
  final List<({String value, String unit, String label})> entries;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Container(
      // `grid grid-cols-3 divide-x divide-line rounded-[32px] bg-card py-6
      // shadow-card` — 32px, not the 28px group radius, and no ring: the
      // shadow's own 1px spread already draws the hairline.
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xl),
      decoration: BoxDecoration(
        color: tokens.bgCard,
        borderRadius: BorderRadius.circular(32),
        boxShadow: ElaraShadows.card,
      ),
      child: Row(
        children: _statColumns(entries, tokens, type),
      ),
    );
  }

  List<Widget> _statColumns(
      List<({String value, String unit, String label})> entries,
      ElaraTokens tokens,
      ElaraTypography type) {
    final cols = <Widget>[];
    for (var i = 0; i < entries.length; i++) {
      cols.add(Expanded(
        child: Column(
          children: [
            // The prototype puts the unit on the number's own baseline
            // (`{s.v}<span className="ml-0.5 text-[16px]">{s.u}</span>`).
            // Stacking it underneath turned "29.0 days" into two centred
            // lines and left "88 %" reading as a percentage of nothing.
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: entries[i].value,
                    style: type.displayNumber(tokens.textPrimary, size: 34),
                  ),
                  TextSpan(
                    text: ' ${entries[i].unit}',
                    style: type.caption(tokens.textSecondaryStrong, size: 16),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: ElaraSpacing.sm),
            Text(
              entries[i].label,
              style: type.caption(tokens.textSecondaryStrong, size: 12.5),
            ),
          ],
        ),
      ));
      if (i < entries.length - 1) {
        cols.add(Container(
          width: 1,
          height: 50,
          color: tokens.divider,
        ));
      }
    }
    return cols;
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.eyebrow,
    required this.headline,
    required this.child,
    this.foot,
    this.detailsLabel,
    this.onOpenDetails,
  });
  final String eyebrow;
  final String headline;
  final Widget child;
  final Widget? foot;
  final String? detailsLabel;
  final VoidCallback? onOpenDetails;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Container(
      padding: const EdgeInsets.all(ElaraSpacing.xl),
      decoration: BoxDecoration(
        color: tokens.bgCard,
        borderRadius: BorderRadius.circular(32),
        boxShadow: ElaraShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ElaraOverline(eyebrow),
          const SizedBox(height: ElaraSpacing.sm),
          Text(
            headline,
            style: type.displayHeading(tokens.textPrimary, size: 24),
          ),
          const SizedBox(height: ElaraSpacing.xl),
          child,
          if (onOpenDetails != null && detailsLabel != null) ...[
            const SizedBox(height: ElaraSpacing.md),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onOpenDetails,
                child: Text(detailsLabel!),
              ),
            ),
          ],
          if (foot != null) ...[
            const SizedBox(height: ElaraSpacing.xl),
            Container(
              padding: const EdgeInsets.only(top: ElaraSpacing.md),
              child: foot,
            ),
          ],
        ],
      ),
    );
  }
}

class _Disclosure extends StatelessWidget {
  const _Disclosure({required this.title, required this.body, required this.phase});
  final String title;
  final String body;

  /// The chart's phase, so "How to read this" is the same colour as the band
  /// it explains rather than always follicular green.
  final String phase;
  @override
  Widget build(BuildContext context) {
    return ProtoDisclosure(
      title: title,
      initiallyOpen: false,
      color: context.elara.phaseText(phase),
      child: body,
    );
  }
}

String _monthShort(DateTime date) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return months[date.month - 1];
}

String _fmtDM(DateTime date) => '${date.day} ${_monthShort(date)}';

DateTime? _parseKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return null;
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}
