import 'package:elara_core/elara_core.dart' as core;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_theme.dart';
import '../../theme/elara_motion.dart';
import '../../utils/date_format.dart';
import '../../utils/hijri_date.dart';
import '../../utils/moon_phase.dart';
import '../../utils/phase_timeline.dart';
import '../../widgets/icons.dart';
import '../../widgets/date_sheet.dart';
import '../../widgets/moon_glyph.dart';
import '../../widgets/primitives.dart';
import '../reminders/care_reminder_editor.dart';
import '../symptoms/symptom_editor.dart';
import 'period_start_flow.dart' hide formatShortDate;
import 'day_detail_sheet.dart';

/// The redesign's Calendar: filled means recorded, dashed means projected,
/// and the selected day opens a panel underneath the grid so the space below
/// is never empty. Days are tinted by phase (oklab), projected days get a
/// dashed border, recorded starts are filled with the phase hero colour, and
/// a legend with dots explains the colouring.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    this.initialDate,
    this.selectionRevision = 0,
  });

  /// A notification may ask the kept-alive calendar to reveal this day.
  final DateTime? initialDate;
  final int selectionRevision;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selected;

  @override
  void initState() {
    super.initState();
    final now = widget.initialDate ?? DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
    _selected = dateOnly(now);
  }

  @override
  void didUpdateWidget(covariant CalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final requested = widget.initialDate;
    if (requested != null &&
        widget.selectionRevision != oldWidget.selectionRevision) {
      _selected = dateOnly(requested);
      _visibleMonth = DateTime(requested.year, requested.month);
    }
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    setState(() {
      _visibleMonth = next;
      // Keep the day panel and the grid in step with the month on screen.
      // Without this, stepping back to November left the panel reporting
      // "30 November" while the grid still highlighted the old selection, and
      // the phase colours on the panel described a different month from the
      // cells above it.
      if (next.year != _selected.year || next.month != _selected.month) {
        _selected = DateTime(next.year, next.month, 1);
      }
    });
  }

  Future<void> _logPeriodStart() => logPeriodStart(context);

  /// Month navigation with a "Back to today" affordance. Pulled out of the
  /// build method so it can live inside the calendar card alongside the grid.
  Widget _monthNav(
    BuildContext context,
    ElaraTokens tokens,
    ElaraTypography type,
  ) {
    return Row(
      children: [
        IconButton(
          onPressed: () => _shiftMonth(-1),
          icon: const Icon(ElaraIcons.previous),
          color: tokens.textSecondaryStrong,
          tooltip: 'Previous month',
        ),
        Expanded(
          child: InkWell(
            onTap: () {
              final now = DateTime.now();
              setState(() {
                _visibleMonth = DateTime(now.year, now.month);
                _selected = now;
              });
            },
            child: Column(
              children: [
                // The prototype sets the month in the display serif.
                Text(
                  _formatMonthYear(_visibleMonth),
                  style: type.display(tokens.textPrimary, size: 22),
                ),
                // The prototype compares the *month*: this is a "jump back a
                // month" affordance and is hidden while you are already in
                // this month, whatever day is selected. Comparing to the day
                // showed it permanently, since the first of the month is never
                // today.
                if (_visibleMonth.year != DateTime.now().year ||
                    _visibleMonth.month != DateTime.now().month)
                  Text(
                    'Back to today',
                    style: type
                        .caption(tokens.accentText)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          onPressed: () => _shiftMonth(1),
          icon: const Icon(ElaraIcons.next),
          color: tokens.textSecondaryStrong,
          tooltip: 'Next month',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final cycles = context.watch<CycleProvider>();
    final result = context.watch<PredictionProvider>().result;
    final latest = cycles.latest;

    PhaseTimeline? timeline;
    if (latest != null && result != null) {
      timeline = PhaseTimeline(
        lastPeriodStart: latest.startDate,
        cycleLength: result.cycleLength,
        periodDuration: latest.duration,
        today: DateTime.now(),
        // Every start on record, not just the newest one. Without these the
        // grid had no idea what was running in August: stepping back a month
        // turned recorded days into "Not classified", which is what "I
        // selected previous month, and it shows this" was pointing at.
        knownStarts: [for (final c in cycles.cycles) c.startDate],
      );
    }
    final cells =
        timeline?.monthGrid(_visibleMonth) ?? _unphasedGrid(_visibleMonth);

    final starts = {
      for (final entry in cycles.cycles) dateOnly(entry.startDate),
    };
    final selectedDay = cells.firstWhere(
      (d) => d != null && dateOnly(d.date) == dateOnly(_selected),
      orElse: () => null,
    );

    return ListView(
      physics: ElaraMotion.scroll,
      // pageInsets adds the nav-bar height to whatever gap is passed, so the
      // last card clears the floating bar instead of scrolling under it.
      padding: ElaraSpacing.pageInsets(context, bottom: ElaraSpacing.xl),
      children: [
        // Header: title + subtitle + period-start action.
        Padding(
          // The ListView above already applies `pageInsets` as its own
          // padding, so a child must not apply them again: that halves the
          // available width, which is what stopped the title and the action
          // sharing a row and made this header stack in every render. Only the
          // gap below the header belongs here.
          padding: const EdgeInsets.only(bottom: ElaraSpacing.sm),
          // At 1.0 the title and the action share a row, which is the
          // prototype's header. At 2.0 they cannot: the 40px serif title alone
          // needs most of the width, and forcing the action onto the same line
          // overflowed by 13px. Past that point the action drops beneath the
          // subtitle, which is where a large-text reader expects it anyway.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              // Only genuinely inaccessible layouts stack. The action's own
              // padding is 16px a side, so at 390pt there is ~186pt left for a
              // 40px serif title and ~172pt for the pill; that fits, and the
              // prototype keeps them on one row. Stacking too eagerly made the
              // normal render differ from the reference it is meant to match.
              final stacked = scale > 1.35 || constraints.maxWidth < 300;
              final heading = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The prototype's Screen title: display serif, 40px.
                  Text(
                    'Calendar',
                    style: type.display(tokens.textPrimary, size: 40),
                  ),
                  const SizedBox(height: ElaraSpacing.xxs),
                  Text(
                    timeline == null
                        ? 'Recorded starts only; the forecast is paused'
                        : 'Coloured by estimated phase',
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ],
              );
              // The prototype's `Button size="sm"`, and its default variant
              // is primary: a solid dark pill, 40px tall, 14.5px semibold.
              // This is deliberately the loudest thing in the header.
              final action = FilledButton.icon(
                onPressed: _logPeriodStart,
                icon: const Icon(ElaraIcons.plus, size: 18),
                label: const Text('Period start'),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.textPrimary,
                  foregroundColor: tokens.onInk,
                  elevation: 0,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: ElaraSpacing.lg,
                  ),
                  textStyle: type.bodyStrong(tokens.onInk, size: 14.5),
                  shape: const StadiumBorder(),
                ),
              );
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    heading,
                    const SizedBox(height: ElaraSpacing.sm),
                    action,
                  ],
                );
              }
              return Row(
                // The prototype centres the action against the whole
                // title+subtitle block, so it sits beside the two-line
                // heading rather than floating up at the title's baseline.
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: heading),
                  const SizedBox(width: ElaraSpacing.sm),
                  Flexible(child: action),
                ],
              );
            },
          ),
        ),

        // The prototype puts the month navigation, the grid and the phase
        // legend inside one card, separated by a hairline. They used to be
        // three separate surfaces, so the legend read as an unrelated card
        // floating below the calendar it explains.
        Padding(
          padding: EdgeInsets.zero,
          child: ElaraCard(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              children: [
                _monthNav(context, tokens, type),
                const SizedBox(height: ElaraSpacing.sm),
                const _WeekdayHeader(),
                const SizedBox(height: ElaraSpacing.sm),
                _MonthGridSlide(
                  cells: cells,
                  hasTimeline: timeline != null,
                  starts: starts,
                  symptomDays: context.watch<SymptomsProvider>().markerDays(),
                  reminderDays: context.watch<RemindersProvider>().markerDays(),
                  selectedDate: dateOnly(_selected),
                  // Date-only, so the pill compares and rebuilds cleanly
                  // whatever time the stored start carries.
                  onTapDay: (day) =>
                      setState(() => _selected = dateOnly(day.date)),
                ),
                if (timeline != null) ...[
                  const SizedBox(height: ElaraSpacing.lg),
                  Divider(height: 1, color: tokens.divider),
                  const SizedBox(height: ElaraSpacing.md),
                  const _LegendContents(),
                ],
              ],
            ),
          ),
        ),

        // The inline day panel: the selected day's detail, beneath the grid.
        if (selectedDay != null) ...[
          const SizedBox(height: ElaraSpacing.xl),
          // The prototype fades the panel up 10px over 0.22s when the
          // selected day changes (`AnimatePresence mode="wait"`, keyed on the
          // date). Without it, tapping a day swapped the whole block's text
          // instantly, which read as a redraw rather than as the panel
          // updating.
          AnimatedSwitcher(
            duration: ElaraMotion.duration(
              context,
              const Duration(milliseconds: 220),
            ),
            switchInCurve: ElaraMotion.ease,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey('day-panel-${selectedDay.date.toIso8601String()}'),
              child: RepaintBoundary(
                // The panel's content changes on every day tap. Isolating it
                // keeps the fade/slide repaint off the grid above.
                child: _DayPanel(
                  day: selectedDay,
                  // Whether this cell is one of the recorded period starts -
                  // the panel needs it to badge correctly.
                  isStart: starts.contains(dateOnly(selectedDay.date)),
                  severity: result?.severity,
                  cycleLength: timeline?.cycleLength,
                  onDateMoved: (moved) => setState(() {
                    _selected = moved;
                    _visibleMonth = DateTime(moved.year, moved.month);
                  }),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<PhaseDay?> _unphasedGrid(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = (firstOfMonth.weekday - DateTime.monday + 7) % 7;
    final cells = <PhaseDay?>[];
    for (var i = 0; i < leading; i++) {
      cells.add(null);
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(month.year, month.month, d);
      cells.add(
        PhaseDay(
          date: date,
          phase: core.CyclePhase.unknown,
          cycleDay: 0,
          cycleIndex: 0,
          isRecorded: true,
        ),
      );
    }
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }
}

class _MonthGridSlide extends StatefulWidget {
  const _MonthGridSlide({
    required this.cells,
    required this.hasTimeline,
    required this.symptomDays,
    required this.reminderDays,
    required this.selectedDate,
    required this.onTapDay,
    this.starts = const {},
  });
  final List<PhaseDay?> cells;
  final bool hasTimeline;
  final Set<DateTime> symptomDays;
  final Set<DateTime> reminderDays;
  final DateTime selectedDate;
  final Set<DateTime> starts;
  final void Function(PhaseDay day) onTapDay;
  @override
  State<_MonthGridSlide> createState() => _MonthGridSlideState();
}

class _MonthGridSlideState extends State<_MonthGridSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  List<PhaseDay?>? _shown;
  List<PhaseDay?>? _incoming;
  bool _forward = true;
  String? _signature;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: ElaraMotion.grid);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signature = _signatureFor(widget.cells);
    if (ElaraMotion.reduceMotion(context) || signature == _signature) {
      _shown = widget.cells;
      _incoming = null;
      _signature = signature;
      return _gridFrom(widget.cells);
    }

    _signature = signature;
    final outgoing = _shown ?? widget.cells;
    _incoming = widget.cells;

    final incomingDate = _incoming!.firstOrNull?.date;
    final outgoingDate = outgoing.firstOrNull?.date;
    _forward =
        incomingDate == null ||
        !incomingDate.isBefore(outgoingDate ?? incomingDate);
    if (_controller.status != AnimationStatus.completed) {
      _controller.reset();
    }
    _controller.forward(from: 0);

    final curved = CurvedAnimation(
      parent: _controller,
      curve: ElaraMotion.curve,
      reverseCurve: ElaraMotion.exitCurve,
    );
    final dx = 36.0;
    return Stack(
      children: [
        IgnorePointer(
          child: SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: Offset(_forward ? -dx : dx, 0),
            ).animate(curved),
            child: RepaintBoundary(
              // Each month grid is a full 7x6 cell layout. Rastering it once
              // into its own layer lets the slide composite from cache
              // instead of repainting every cell every frame.
              child: _gridFrom(outgoing),
            ),
          ),
        ),
        SlideTransition(
          position: Tween<Offset>(
            begin: Offset(_forward ? dx : -dx, 0),
            end: Offset.zero,
          ).animate(curved),
          child: RepaintBoundary(child: _gridFrom(_incoming!)),
        ),
      ],
    );
  }

  Widget _gridFrom(List<PhaseDay?> cells) => _MonthGrid(
    cells: cells,
    hasTimeline: widget.hasTimeline,
    starts: widget.starts,
    symptomDays: widget.symptomDays,
    reminderDays: widget.reminderDays,
    selectedDate: widget.selectedDate,
    onTapDay: widget.onTapDay,
  );

  String _signatureFor(List<PhaseDay?> cells) =>
      '${cells.length}|${cells.firstOrNull?.date.millisecondsSinceEpoch}|'
      '${cells.lastOrNull?.date.millisecondsSinceEpoch}';
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();
  static const List<String> _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Row(
      children: [
        for (final label in _labels)
          Expanded(
            child: Center(
              child: Text(
                label,
                style: context.type
                    .overline(tokens.textSecondaryStrong)
                    .copyWith(fontSize: 11),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.cells,
    required this.hasTimeline,
    required this.selectedDate,
    required this.onTapDay,
    this.symptomDays = const {},
    this.reminderDays = const {},
    this.starts = const {},
  });
  final List<PhaseDay?> cells;
  final bool hasTimeline;
  final DateTime selectedDate;
  final void Function(PhaseDay day) onTapDay;

  final Set<DateTime> symptomDays;
  final Set<DateTime> reminderDays;
  final Set<DateTime> starts;
  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      final week = cells.sublist(i, (i + 7).clamp(0, cells.length));
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              for (final cell in week)
                Expanded(
                  child: cell == null
                      ? SizedBox(height: _cellHeight(context))
                      : _DayCell(
                          day: cell,
                          hasTimeline: hasTimeline,
                          isStart: starts.contains(dateOnly(cell.date)),
                          hasSymptom: symptomDays.contains(dateOnly(cell.date)),
                          hasReminder:
                              reminderDays.contains(dateOnly(cell.date)),
                          // Compare like with like: `selectedDate` arrives
                          // date-only from the screen, but a PhaseDay built off
                          // a stored start keeps that start's time, so the ==
                          // on a DateTime with a non-zero time was always false
                          // and the selected pill never moved.
                          isSelected:
                              dateOnly(cell.date) == dateOnly(selectedDate),
                          onTap: () => onTapDay(cell),
                        ),
                ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.hasTimeline,
    required this.isStart,
    required this.onTap,
    this.hasSymptom = false,
    this.hasReminder = false,
    this.isSelected = false,
  });
  final PhaseDay day;
  final bool hasTimeline;
  final bool isStart;
  final VoidCallback onTap;
  final bool hasSymptom;
  final bool hasReminder;
  final bool isSelected;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final isToday = dateOnly(day.date) == dateOnly(DateTime.now());
    final phaseKey = day.key;
    final hasPhase = hasTimeline && phaseKey != 'unknown';
    final isProjected = hasPhase && !day.isRecorded;

    final semanticsLabel = [
      formatShortDate(day.date),
      hasPhase ? day.label : 'no phase',
      day.isRecorded ? 'recorded' : 'projected, not a confirmed phase',
      if (isToday) 'today',
      if (isSelected) 'selected',
    ].join(', ');

    return Semantics(
      label: semanticsLabel,
      button: true,
      selected: isSelected,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: double.infinity,
          height: _cellHeight(context),
          // Keep the InkWell's hit area at the full cell width. Only the
          // painted day surface is inset, so adjacent estimates no longer
          // touch while the tap target stays as large as the grid allows.
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Stack(
              children: [
              // The tinted day itself: hero fill for a recorded start, a soft
              // oklab tint for a recorded phase day, a dashed tint for a
              // projected day.
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: isStart && hasPhase
                        ? tokens.heroFill(phaseKey)
                        : hasPhase
                        ? tokens.phaseTint(phaseKey, pct: isProjected ? 6 : 22)
                        : null,
                    borderRadius: BorderRadius.circular(18),
                    // A projected day is outlined by a *dashed* hairline, so
                    // the grid reads as "certain, then estimated" at a glance.
                    // Drawn separately below, because Flutter's Border has no
                    // dashed style.
                  ),
                ),
              ),
              if (isProjected)
                Positioned.fill(
                  child: DashedRoundedRectOutline(
                    color: tokens.phaseFill(phaseKey).withValues(alpha: 0.7),
                    radius: BorderRadius.circular(18),
                  ),
                ),
              if (isSelected)
                // The prototype moves this ink pill between cells with a
                // shared `layoutId` and SPRING, so selecting another day reads
                // as one object sliding rather than two things blinking. The
                // calendar already rebuilds through `_MonthGridSlide`; giving
                // the pill its own key and letting the cell cross-fade would
                // still blink, so it eases in from a slightly smaller scale,
                // which is the closest honest equivalent without a shared-
                // element pass over a grid.
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    key: const ValueKey('cal-selected-pill'),
                    tween: Tween(begin: 0.88, end: 1),
                    duration: ElaraMotion.duration(context, ElaraMotion.medium),
                    curve: ElaraMotion.ease,
                    builder: (context, t, child) => Transform.scale(
                      scale: t,
                      child: Opacity(opacity: t.clamp(0, 1), child: child),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tokens.textPrimary,
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              if (isToday && !isSelected)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: tokens.textPrimary, width: 2),
                    ),
                  ),
                ),
              Center(
                child: Text(
                  '${day.date.day}',
                  style: type.number(
                    isSelected || isStart
                        ? tokens.onHero
                        : hasPhase
                        ? tokens.phaseText(phaseKey)
                        : tokens.textPrimary,
                    size: 17,
                    weight: isSelected || isStart
                        ? FontWeight.w600
                        : FontWeight.w500,
                  ),
                ),
              ),
              // Symptom and reminder dots at the bottom of the cell.
              if (hasSymptom || hasReminder)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 7,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (hasSymptom)
                          _BottomDot(
                            color: (isSelected || isStart)
                                ? tokens.onHero
                                : tokens.textPrimary,
                          ),
                        if (hasReminder) ...[
                          const SizedBox(width: 3),
                          _BottomDot(
                            color: (isSelected || isStart)
                                ? tokens.onHero
                                : tokens.textPrimary,
                            hollow: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomDot extends StatelessWidget {
  const _BottomDot({required this.color, this.hollow = false});
  final Color color;
  final bool hollow;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      decoration: BoxDecoration(
        color: hollow ? Colors.transparent : color,
        shape: BoxShape.circle,
        border: hollow ? Border.all(color: color) : null,
      ),
    );
  }
}

class _LegendContents extends StatelessWidget {
  const _LegendContents();
  static const List<(String, String)> _entries = [
    ('menstrual', 'Menstrual'),
    ('follicular', 'Follicular'),
    ('ovulatory', 'Ovulatory'),
    ('luteal', 'Luteal'),
  ];
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    // No card of its own: this is the bottom third of the calendar card, below
    // the hairline, exactly as the prototype nests it.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: ElaraSpacing.lg,
          runSpacing: ElaraSpacing.sm,
          children: [
            for (final (key, label) in _entries)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: tokens.phaseFill(key),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: ElaraSpacing.xs),
                  Text(
                    label,
                    style: context.type.label(tokens.textSecondaryStrong),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: ElaraSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The prototype's `<Dot dashed size={11} />`: an 11px circle with a
            // dashed hairline. This is not a moon — it is the same marker
            // vocabulary as the phase dots on the line above, and using a
            // crescent here read as a stray decoration rather than a key.
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: CustomPaint(
                size: const Size(11, 11),
                painter: DashedRoundedRectPainter(
                  color: tokens.textSecondaryStrong,
                  radius: BorderRadius.circular(5.5),
                  dash: 2.5,
                  gap: 2,
                  strokeWidth: 1.2,
                ),
              ),
            ),
            const SizedBox(width: ElaraSpacing.sm),
            Expanded(
              child: Text(
                'Dashed days are projections from the last recorded start, not '
                'confirmed phases.',
                style: context.type.caption(tokens.textSecondaryStrong),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The redesign's inline DayPanel: the selected day's phase, moon/hijri,
/// reported symptoms and plans, and the action buttons. Replaces the modal
/// day-detail sheet so the space below the grid is never empty.
class _DayPanel extends StatelessWidget {
  const _DayPanel({
    required this.day,
    required this.isStart,
    required this.severity,
    this.cycleLength,
    this.onDateMoved,
  });
  final PhaseDay day;

  /// True when this day is a recorded period start, as opposed to an ordinary
  /// day inside a recorded cycle. The panel badged both as "Recorded start".
  final bool isStart;
  final core.SeverityResult? severity;
  final int? cycleLength;

  /// Told when a recorded period has moved.
  ///
  /// The panel is a StatelessWidget under the screen's own state, so it cannot
  /// select a day itself - the selection belongs to whoever owns the grid.
  final ValueChanged<DateTime>? onDateMoved;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final phaseKey = day.key;
    final isFuture = day.date.isAfter(DateTime.now());
    final moon = MoonPhase.forDate(day.date);
    final hijri = HijriDate.forDate(day.date);

    return ElaraCard(
      padding: const EdgeInsets.all(24),
      // Same tone as the page it sits on, separated by its edge, so the detail
      // reads as this calendar's panel rather than a sheet laid over it -
      // "not transparent". A card whiter than its page is the one surface the
      // rest of the app does not use.
      color: tokens.bgPrimary,
      borderColor: tokens.divider,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatWeekday(day.date) +
                          (dateOnly(day.date) == dateOnly(DateTime.now())
                              ? ' · Today'
                              : ''),
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatDayMonth(day.date),
                      style: type.displayNumber(tokens.textPrimary, size: 30),
                    ),
                  ],
                ),
              ),
              // The badge describes *the cell*, and the cell is only a start if
              // it is one of the recorded start dates. Before this it read
              // "Recorded start" on every day of every cycle that had a
              // recorded start behind it, which is most of the grid.
              if (isStart)
                ProtoBadge('Recorded start', tone: ProtoBadgeTone.phase)
              else if (day.phaseResult != null && !day.isRecorded)
                ProtoBadge('Projected start'),
            ],
          ),
          const SizedBox(height: ElaraSpacing.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (phaseKey != 'unknown')
                Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: day.isRecorded
                            ? tokens.phaseFill(phaseKey)
                            : null,
                        borderRadius: BorderRadius.circular(4),
                        border: day.isRecorded
                            ? null
                            : Border.all(
                                color: tokens.phaseFill(phaseKey),
                                width: 1.5,
                              ),
                      ),
                    ),
                    const SizedBox(width: ElaraSpacing.sm),
                    Flexible(
                      child: Text(
                        // This used to read
                        //   phaseLabelOf(day.phase) == 'Not classified'
                        //       ? heroPhaseLabel(cycleRanOut: true, ...) : day.label
                        // which could never take its first branch: the row is
                        // already inside `if (phaseKey != 'unknown')`, and
                        // `day.key` and `day.label` are both derived from the
                        // same `day.phase`, so a phase whose label is
                        // "Not classified" always has the key 'unknown' and the
                        // row is not drawn at all. The luteal relabelling that
                        // the hero does belongs to the hero, which has a date
                        // count to put it next to; a calendar cell does not.
                        day.label,
                        style: type.bodyStrong(tokens.phaseText(phaseKey)),
                      ),
                    ),
                    const SizedBox(width: ElaraSpacing.sm),
                    Flexible(
                      child: Text(
                        // Past the estimate there is no honest denominator: the
                        // engine keeps counting because it refuses to wrap a cycle
                        // with no recorded start, while "of N" promises an end at N.
                        // This line used to print "day 30 of 29".
                        'day ${cycleCountPhrase(
                              cycleDay: day.cycleDay,
                              cycleLength: cycleLength,
                            )} · '
                        '${day.isRecorded ? 'recorded cycle' : 'projected'}',
                        style: type.caption(tokens.textSecondaryStrong),
                      ),
                    ),
                  ],
                )
              else
                Text(
                  'This day falls before the first recorded period, so Elara '
                  'cannot say which phase it was in.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              const SizedBox(height: ElaraSpacing.sm),
              Row(
                children: [
                  MoonGlyph(
                    phaseFraction: moon.phaseFraction,
                    size: 16,
                    lit: tokens.accent,
                    solid: true,
                  ),
                  const SizedBox(width: ElaraSpacing.sm),
                  Flexible(
                    child: Text(
                      '${moon.name} · ${hijri.formatted}',
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (isFuture) ...[
            const SizedBox(height: ElaraSpacing.lg),
            ElaraOverline('Planned'),
            const SizedBox(height: ElaraSpacing.xs),
            _ReminderList(date: day.date, future: true),
          ] else ...[
            // One "Reported that day" block, not two.
            //
            // This used to render the symptom list and then the reminder list,
            // and each prints its own empty state. On a day with nothing
            // recorded - every ordinary day - that was the same sentence
            // twice, one under the other: the "double nothing is recorded"
            // report. The fix is not to drop the reminder half (a day with a
            // note still needs both), it is to print the empty state *once* for
            // the section and let each half speak only when it has something to
            // say.
            const SizedBox(height: ElaraSpacing.lg),
            ElaraOverline('Reported that day'),
            const SizedBox(height: ElaraSpacing.xs),
            if (!_hasAnythingOn(context, day.date))
              Text(
                'Nothing recorded.',
                style: type.body(tokens.textSecondaryStrong),
              )
            else ...[
              _SymptomList(date: day.date),
              const SizedBox(height: ElaraSpacing.md),
              _ReminderList(date: day.date, future: false),
            ],
          ],
          // 56, not 16.
          //
          // The floating nav bar is 88dp tall and the day panel ends inside a
          // page whose bottom padding already reserves for it - so in principle
          // the last row clears. In practice this row wraps to two lines on a
          // 393dp phone (four buttons, two of them long), and the bottom half of
          // the second line lands exactly where the bar floats. "Move date" is
          // the first button, so it is the one that ends up level with the bar
          // on the day the row is tallest - the "it lands right where the bar
          // is" report.
          //
          // The real fix is the breathing room: the actions now sit a clear gap
          // above the end of the panel, and since the panel is the last thing on
          // this page, that gap is what lifts them out of the bar's reach when
          // the list is scrolled to its end.
          const SizedBox(height: 56),
          MergeSemantics(
            child: Wrap(
              spacing: ElaraSpacing.sm,
              runSpacing: ElaraSpacing.sm,
              children: [
                _ActionButton(
                  icon: ElaraIcons.notes,
                  label: 'Full day details',
                  onTap: () => DayDetailSheet.show(
                    context,
                    day: day,
                    severity: severity,
                  ),
                ),
                if (day.isRecorded) ...[
                  _ActionButton(
                    icon: ElaraIcons.editDate,
                    label: 'Move date',
                    onTap: () => _moveStart(context, day.date),
                  ),
                  _ActionButton(
                    icon: ElaraIcons.delete,
                    label: 'Remove',
                    variant: ProtoButtonVariant.danger,
                    onTap: () => _removeStart(context, day.date),
                  ),
                ] else if (!isFuture)
                  _ActionButton(
                    icon: ElaraIcons.drop,
                    label: 'Period started here',
                    variant: ProtoButtonVariant.secondary,
                    onTap: () => _logStartOnDay(context, day.date),
                  ),
                if (!isFuture)
                  _ActionButton(
                    icon: ElaraIcons.bandage,
                    label: 'Symptom',
                    variant: ProtoButtonVariant.secondary,
                    onTap: () =>
                        SymptomEditor.show(context, initialDate: day.date),
                  ),
                _ActionButton(
                  icon: ElaraIcons.notes,
                  label: 'Plan',
                  variant: ProtoButtonVariant.secondary,
                  onTap: () =>
                      CareReminderEditor.show(context, initialDate: day.date),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _moveStart(BuildContext context, DateTime date) async {
    final cycles = context.read<CycleProvider>();
    // `entryCovering`, not `entryOn`: the actions are offered on every day of a
    // recorded period, and `entryOn` only knows the start date. On any other day
    // it returned null, this returned early with no message, and the button was
    // simply dead.
    final entry = cycles.entryCovering(date);
    if (entry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('There is no recorded period covering this day.'),
        ),
      );
      return;
    }
    final today = dateOnly(DateTime.now());
    // `showElaraDateSheet` wires `onPick` so a tap on a day is captured
    // before the sheet's drag-to-dismiss can swallow it, and the sheet
    // now has a type-in date field as well as the calendar grid.
    final picked = await showElaraDateSheet(
      context,
      initial: entry.startDate,
      latest: today,
      earliest: DateTime(today.year - 3, today.month, 1),
    );
    if (picked == null) return;
    // Select the day she picked *before* awaiting the write, and without a
    // `context.mounted` guard.
    //
    // Both of those were the bug. The panel she is looking at kept the old day
    // because its update came after an `await` and behind `if (!context.mounted)
    // return;` - and by then the panel's element can be gone (the grid rebuilds
    // with the new period), so the selection was dropped on exactly the paths
    // where something had actually changed. The selection belongs to the screen
    // above, so it is reported while this context is certainly valid.
    onDateMoved?.call(dateOnly(picked));
    final ok = await cycles.moveStartDate(entry.id!, dateOnly(picked));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Moved to ${formatShortDate(dateOnly(picked))}.'
              : (cycles.lastError ?? 'Could not move that date.'),
        ),
      ),
    );
  }

  Future<void> _removeStart(BuildContext context, DateTime date) async {
    final cycles = context.read<CycleProvider>();
    final entry = cycles.entryCovering(date);
    if (entry == null) {
      // Same rule as the sheet: a tap that cannot act says why. Returning
      // silently here is indistinguishable from a dead button.
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('There is no period recorded on this day to remove.'),
        ),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: context.elara.bgCard,
        surfaceTintColor: context.elara.transparent,
        title: Text(
          'Remove this period?',
          style: context.type.title(context.elara.textPrimary, size: 18),
        ),
        // Named by its *start*, not by the day that was tapped. Tapping day
        // three of a five-day period and being asked to remove "the period
        // recorded on the 6th" was describing a start date that was not the one
        // under the finger.
        content: Text(
          'The period that started on ${formatDayMonth(entry.startDate)} will '
          'be removed, whole, and the prediction recalculated from what '
          'remains.',
          style: context.type.body(context.elara.textSecondaryStrong),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Remove',
              style: context.type.subtitle(context.elara.dangerText, size: 14),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final ok = await cycles.deleteCycle(entry.id!);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Removed.' : (cycles.lastError ?? 'Could not remove it.'),
        ),
      ),
    );
  }

  Future<void> _logStartOnDay(BuildContext context, DateTime date) async {
    final cycles = context.read<CycleProvider>();
    final entry = await cycles.addCycle(startDate: dateOnly(date));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          entry == null
              ? (cycles.lastError ?? 'Could not record that start.')
              : 'Period start recorded',
        ),
      ),
    );
  }
}

/// Whether the day carries anything in either half of "Reported that day".
///
/// The section prints its own empty state, so this answers the question once
/// for both lists rather than letting each announce its own version of it.
bool _hasAnythingOn(BuildContext context, DateTime date) =>
    context.watch<SymptomsProvider>().on(date).isNotEmpty ||
    context.watch<RemindersProvider>().on(date).isNotEmpty;

class _SymptomList extends StatelessWidget {
  const _SymptomList({required this.date});
  final DateTime date;
  @override
  Widget build(BuildContext context) {
    final symptoms = context.watch<SymptomsProvider>();
    final onDay = symptoms.on(date);
    // Silent when empty: the "Reported that day" section above prints the
    // empty state once for the day. Printing it here too is what made the
    // sentence appear twice.
    if (onDay.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final symptom in onDay)
          ElaraListRow(
            title: symptom.kind.label,
            subtitle: [
              symptom.severityLabel,
              if (symptom.note != null) symptom.note!,
            ].join(' · '),
            icon: iconForSymptom(symptom.kind),
            onTap: () => SymptomEditor.show(context, existing: symptom),
          ),
      ],
    );
  }
}

class _ReminderList extends StatelessWidget {
  const _ReminderList({required this.date, required this.future});
  final DateTime date;
  final bool future;
  @override
  Widget build(BuildContext context) {
    final reminders = context.watch<RemindersProvider>();
    final onDay = reminders.on(date);
    final tokens = context.elara;
    final type = context.type;
    // Same rule as the symptom half. `Planned` still owns its own empty state,
    // because on a future day it is the only block on the card and the day is
    // not "empty", it is simply ahead.
    if (onDay.isEmpty) {
      return future
          ? Text(
              'Nothing planned yet.',
              style: type.body(tokens.textSecondaryStrong),
            )
          : const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final reminder in onDay)
          ElaraListRow(
            title: reminder.title,
            subtitle: reminder.note,
            icon: reminder.done
                ? ElaraIcons.confirmed
                : ElaraIcons.notification,
            trailingText: reminder.done ? 'Done' : null,
            onTap: () => CareReminderEditor.show(
              context,
              initialDate: date,
              existing: reminder,
            ),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.variant = ProtoButtonVariant.secondary,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final ProtoButtonVariant variant;
  @override
  Widget build(BuildContext context) {
    return ProtoButton(
      variant: variant,
      icon: icon,
      onPressed: onTap,
      child: Text(label),
    );
  }
}

const List<String> _monthNames = [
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
String _formatMonthYear(DateTime month) =>
    '${_monthNames[month.month - 1]} ${month.year}';
double _cellHeight(BuildContext context) {
  final scaled = MediaQuery.textScalerOf(context).scale(54);
  return scaled < 54 ? 54 : scaled;
}
