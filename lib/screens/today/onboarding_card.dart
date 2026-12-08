import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app_info.dart';
import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../care/partner_guide_screen.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/primitives.dart';
import '../../widgets/icons.dart';

class OnboardingCard extends StatefulWidget {
  const OnboardingCard({super.key});
  @override
  State<OnboardingCard> createState() => _OnboardingCardState();
}

class _OnboardingCardState extends State<OnboardingCard> {
  /// Pre-filled with today, as the prototype's `DatePicker` is: this is the
  /// same day most people are logging, and it means the primary action is
  /// never dead on arrival. The card used to open with Confirm disabled
  /// behind a date that had to be chosen first, and the picker's result was
  /// not reaching the card, so Confirm stayed disabled forever.
  DateTime _selectedDate = dateOnly(DateTime.now());
  bool _saving = false;

  /// The prototype does not open a system date dialog: `DatePicker` in
  /// `log/forms.tsx` is three quick chips plus a chip that reveals an
  /// `<input type="date">`. The Material `showDatePicker` we were using was
  /// the thing that would not take a tap ("today is 8 December, touch 2
  /// December" and nothing happened), and it also cannot honour this app's
  /// type scale or palette. So the calendar is drawn here, in the redesign's
  /// own idiom, and a tap on a day is a plain `setState`.
  Future<void> _pickDate() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _DateSheet(
        initial: _selectedDate,
        // Nothing in the future can be a last period start, which is the
        // prototype's `max` on the input.
        latest: dateOnly(DateTime.now()),
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = dateOnly(picked));
    }
  }

  /// The prototype's `quick` list for a past date: `[["Today", 0],
  /// ["Yesterday", -1], ["2 days ago", -2]]`.
  List<(String, DateTime)> get _quickPicks {
    final today = dateOnly(DateTime.now());
    return [
      ('Today', today),
      ('Yesterday', today.subtract(const Duration(days: 1))),
      ('2 days ago', today.subtract(const Duration(days: 2))),
    ];
  }

  bool get _isQuickPick =>
      _quickPicks.any((quick) => isSameDay(quick.$2, _selectedDate));

  Future<void> _confirm() async {
    final date = _selectedDate;
    if (_saving) return;
    setState(() => _saving = true);
    final provider = context.read<CycleProvider>();
    final stored = await provider.addCycle(startDate: date);
    if (!mounted) return;
    setState(() => _saving = false);
    if (stored == null) {
      // Always say something. The card used to fail silently when the save
      // returned null, so the only feedback was that nothing happened — which
      // is indistinguishable from the tap not registering.
      final message = provider.lastError ?? 'Could not save that date.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } else {
      // The board rebuilds itself off `cycles`, but a confirmation costs
      // nothing and removes all doubt that the date was taken.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved ${_formatDate(date)} as a period start.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final canConfirm = !_saving;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(ElaraSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: ProtoCard(
              padding: const EdgeInsets.all(ElaraSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ElaraOverline('Welcome'),
                  const SizedBox(height: ElaraSpacing.xs),
                  Text(
                    'Welcome to Elara',
                    style: type.displayHeading(tokens.textPrimary),
                  ),
                  const SizedBox(height: ElaraSpacing.sm),
                  Text(
                    'Everything you record stays on this phone.',
                    style: type.body(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: ElaraSpacing.xl),
                  Text(
                    "When did your wife's last period start?",
                    style: type.subtitle(tokens.textPrimary, size: 17),
                  ),
                  const SizedBox(height: ElaraSpacing.xs),
                  Text(
                    'This one date is enough for a first estimate. '
                    'More recorded starts make the prediction steadier.',
                    style: type.body(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: ElaraSpacing.lg),
                  // The prototype's `DatePicker`: three quick chips and a
                  // "Pick a date" escape hatch, not one row that opens a
                  // dialog. The dialog is the part that was failing — it
                  // opened, the header tracked the tapped day, and OK
                  // returned nothing — so the common cases no longer depend
                  // on it at all.
                  Wrap(
                    spacing: ElaraSpacing.sm,
                    runSpacing: ElaraSpacing.sm,
                    children: [
                      for (final quick in _quickPicks)
                        _DateChip(
                          label: quick.$1,
                          selected: isSameDay(_selectedDate, quick.$2),
                          onTap: _saving
                              ? null
                              : () => setState(() => _selectedDate = quick.$2),
                        ),
                      // Escape hatch, and a readout: once a custom date is
                      // chosen this chip carries it, so the card always shows
                      // the date that will be saved.
                      _DateChip(
                        label: _isQuickPick
                            ? 'Pick a date'
                            : _formatDate(_selectedDate),
                        selected: !_isQuickPick,
                        icon: ElaraIcons.day,
                        onTap: _saving ? null : _pickDate,
                      ),
                    ],
                  ),
                  const SizedBox(height: ElaraSpacing.xl),
                  ProtoButton(
                    icon: _saving
                        ? null
                        : ElaraIcons.confirmed,
                    onPressed: canConfirm ? _confirm : null,
                    full: true,
                    child: _saving
                        ? SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: tokens.onPhase,
                            ),
                          )
                        : const Text('Confirm'),
                  ),
                  const SizedBox(height: ElaraSpacing.md),
                  Text(
                    'Elara estimates from the dates you record. A fertile '
                    'window is only a window, and every estimate has a margin '
                    'of error. For contraception, talk to a clinician.',
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: ElaraSpacing.md),
                  ProtoButton(
                    icon: ElaraIcons.care,
                    variant: ProtoButtonVariant.ghost,
                    onPressed: () => Navigator.of(
                      context,
                    ).push(PartnerGuideScreen.route(context)),
                    full: true,
                    child: const Text('Read the phase guide'),
                  ),
                  const SizedBox(height: ElaraSpacing.sm),
                  // Which build this is, on the first screen. Three rounds of
                  // "the fix did not work" were spent on a phone that was
                  // running a build older than the fix; the version was only
                  // reachable from Settings > About, which nobody visits while
                  // a first-run screen is misbehaving.
                  Center(
                    child: Text(
                      'Elara ${AppInfo.version}',
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}

/// One of the prototype's quick date chips.
///
/// Stateful only for the press feel: a chip whose selected styling flips with
/// no motion under the finger reads as an unresponsive control even when the
/// tap did register. The scale is transform-only and 160 ms — the same rule
/// the janala app follows, and the cheapest thing to animate on a modest
/// phone. All state that matters still lives in the parent card.
class _DateChip extends StatefulWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  State<_DateChip> createState() => _DateChipState();
}

class _DateChipState extends State<_DateChip> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final selected = widget.selected;
    final icon = widget.icon;
    // The prototype's chip: `bg-ink text-on-ink` when chosen, otherwise
    // `bg-card ring-1 ring-line-strong`.
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapUp: (_) => setState(() => _down = false),
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.lg),
          decoration: BoxDecoration(
            color: selected ? tokens.textPrimary : tokens.bgCard,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? tokens.textPrimary : tokens.divider,
            ),
          ),
          // Flexible around the label: a chip wider than the row (a custom
          // date on a narrow screen) overflowed by a pixel or two, which is a
          // hard error in a widget test and a clipped label on a phone.
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? tokens.onHero : tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.sm),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: type.bodyStrong(
                    selected ? tokens.onHero : tokens.textPrimary,
                    size: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "2 December 2026" — the readout in the date sheet's header.
String _formatFull(DateTime date) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

/// "2 Dec" — short enough for the sheet's confirm button.
String _formatShort(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

/// The redesign's calendar, used instead of Material's `showDatePicker`.
///
/// Why this exists: the system dialog was the reported bug. On the user's
/// phone a tap on a day did nothing, so "today is 8 December, touch 2
/// December" left the card still reading today. This sheet has no such
/// indirection — a day cell is a `GestureDetector` whose tap sets
/// `_picked` with `setState`, the header reads the same value, and the
/// confirm button pops that exact `DateTime`. There is nothing left to
/// mismatch.
///
/// It also matches the prototype: the month grid is drawn in the app's own
/// serif and numerals, on the same paper sheet, at the same type sizes, so it
/// looks like Elara rather than like Android.
class _DateSheet extends StatefulWidget {
  const _DateSheet({required this.initial, required this.latest});
  final DateTime initial;

  /// The newest selectable day. A last period start cannot be in the future.
  final DateTime latest;

  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState extends State<_DateSheet> {
  late DateTime _picked;
  late DateTime _month;

  static const List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  // Monday-first, matching the app's calendar grid.
  static const List<String> _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    _picked = dateOnly(widget.initial);
    _month = DateTime(_picked.year, _picked.month);
  }

  /// The sheet is paper in every theme, so its ink pair is fixed too.
  /// `onInk` lives on the tokens wrapper rather than the raw palette, and
  /// `_buildCell`/`_quickRow` need it outside `build`.
  ElaraTokens get _light => ElaraTokens(
    palette: ElaraPalette.light,
    typography: context.type,
    isDark: false,
  );

  void _shiftMonth(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    // Do not walk past the month holding the newest selectable day.
    if (next.isAfter(DateTime(widget.latest.year, widget.latest.month))) {
      return;
    }
    setState(() => _month = next);
  }

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    // The sheet is always paper, so it uses the light palette whatever the
    // app theme is. Before this, the headings were drawn from the *theme*
    // tokens on a hardcoded cream background: in dark mode they came out
    // near-white on cream and the whole sheet looked faded and broken.
    final paper = ElaraPalette.light;

    // Days from Monday. `DateTime.weekday` is already 1..7 with Monday = 1.
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cellCount = ((leading + daysInMonth) / 7).ceil() * 7;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: paper.bgPrimary,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(ElaraRadii.sheet),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: ElaraSpacing.sm),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: paper.textSecondaryStrong.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  ElaraSpacing.xl,
                  ElaraSpacing.md,
                  ElaraSpacing.sm,
                  0,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Last period start',
                            style: type.displayHeading(
                              paper.textPrimary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(height: 2),
                          // A live readout, so the choice is never in doubt
                          // before the sheet is confirmed.
                          Text(
                            _formatFull(_picked),
                            style: type.body(
                              paper.accentText,
                              size: 14,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(ElaraIcons.close),
                      color: paper.textSecondaryStrong,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ElaraSpacing.lg,
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(ElaraIcons.previous),
                      color: paper.textPrimary,
                      onPressed: () => _shiftMonth(-1),
                      tooltip: 'Previous month',
                    ),
                    Expanded(
                      child: Text(
                        '${_months[_month.month - 1]} ${_month.year}',
                        textAlign: TextAlign.center,
                        style: type.display(paper.textPrimary, size: 19),
                      ),
                    ),
                    IconButton(
                      // Disabled at the current month: there is nothing later
                      // a last period start could be.
                      onPressed:
                          (_month.year == widget.latest.year &&
                                  _month.month == widget.latest.month)
                              ? null
                              : () => _shiftMonth(1),
                      icon: const Icon(ElaraIcons.next),
                      color: paper.textPrimary,
                      tooltip: 'Next month',
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: ElaraSpacing.lg,
                ),
                child: Row(
                  children: [
                    for (final label in _weekdays)
                      Expanded(
                        child: Center(
                          child: Text(
                            label,
                            style: type
                                .overline(paper.textSecondaryStrong)
                                .copyWith(fontSize: 11),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: ElaraSpacing.xs),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    ElaraSpacing.lg,
                    0,
                    ElaraSpacing.lg,
                    ElaraSpacing.md,
                  ),
                  child: Column(
                    children: [
                      for (var row = 0; row < cellCount ~/ 7; row++)
                        Row(
                          children: [
                            for (var col = 0; col < 7; col++)
                              Expanded(
                                child: _buildCell(
                                  row * 7 + col - leading + 1,
                                  daysInMonth,
                                  paper,
                                  type,
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              _quickRow(paper),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  ElaraSpacing.lg,
                  ElaraSpacing.sm,
                  ElaraSpacing.lg,
                  ElaraSpacing.xl,
                ),
                child: ProtoButton(
                  full: true,
                  onPressed: () => Navigator.of(context).pop(_picked),
                  child: Text('Use ${_formatShort(_picked)}'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCell(
    int day,
    int daysInMonth,
    ElaraPalette paper,
    ElaraTypography type,
  ) {
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 44);
    }
    final date = DateTime(_month.year, _month.month, day);
    final isPicked = date == _picked;
    final isFuture = date.isAfter(widget.latest);
    final isToday = date == dateOnly(DateTime.now());
    return GestureDetector(
      // A future day cannot be a period start, and an inert cell that still
      // looks tappable is exactly the "it does nothing" feeling this sheet
      // exists to remove — so those days are drawn muted and take no tap.
      onTap: isFuture
          ? null
          : () => setState(() {
              _picked = date;
              // Tapping a day is the whole interaction, so it also closes the
              // sheet. The date sheet is one question with one answer.
              Navigator.of(context).pop(date);
            }),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 44,
        child: Center(
          child: Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isPicked ? paper.textPrimary : Colors.transparent,
              shape: BoxShape.circle,
              border: isToday && !isPicked
                  ? Border.all(color: paper.accentText, width: 1.5)
                  : null,
            ),
            child: Text(
              '$day',
              style: type.number(
                isPicked
                    ? _light.onInk
                    : isFuture
                        ? paper.textSecondaryStrong.withValues(alpha: 0.4)
                        : paper.textPrimary,
                size: 15,
                weight: isPicked ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The prototype's three quick chips, kept here as well as on the card:
  /// they are the fastest way to answer the question the sheet is asking.
  Widget _quickRow(ElaraPalette paper) {
    final today = dateOnly(DateTime.now());
    final quick = [
      ('Today', today),
      ('Yesterday', today.subtract(const Duration(days: 1))),
      ('2 days ago', today.subtract(const Duration(days: 2))),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.lg),
      child: Wrap(
        spacing: ElaraSpacing.sm,
        runSpacing: ElaraSpacing.sm,
        children: [
          for (final (label, date) in quick)
            GestureDetector(
              onTap: () => Navigator.of(context).pop(date),
              // No `alignment` on the Container: a non-null alignment makes
              // it expand to fill the constraints it is given, and inside a
              // Wrap that turned three pills into three full-width bars.
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(
                  horizontal: ElaraSpacing.lg,
                ),
                decoration: BoxDecoration(
                  color: date == _picked ? paper.textPrimary : paper.bgCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: date == _picked ? paper.textPrimary : paper.divider,
                  ),
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    style: context.type.bodyStrong(
                      date == _picked ? _light.onInk : paper.textPrimary,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
