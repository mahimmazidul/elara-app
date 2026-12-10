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
  /// The date that will be saved. Pre-filled with today so the primary
  /// action is never dead on arrival.
  DateTime _selectedDate = dateOnly(DateTime.now());

  /// The month the inline calendar is showing.
  late DateTime _month;
  final TextEditingController _dateController = TextEditingController();
  String? _dateError;
  bool _saving = false;

  static const List<String> _months = [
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

  // Monday-first, matching the app's calendar grid.
  static const List<String> _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  void initState() {
    super.initState();
    _month = DateTime(_selectedDate.year, _selectedDate.month);
    _dateController.text = _formatFull(_selectedDate);
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    final latest = dateOnly(DateTime.now());
    final next = DateTime(_month.year, _month.month + delta);
    // Do not walk past the month holding the newest selectable day.
    if (next.isAfter(DateTime(latest.year, latest.month))) return;
    setState(() => _month = next);
  }

  /// Applies a typed date: parses it, validates it is not in the future,
  /// and sets the selected date and the calendar month.
  void _applyTypedDate(String raw) {
    final parsed = parseFlexibleDate(raw);
    final latest = dateOnly(DateTime.now());
    if (parsed == null) {
      _dateError = 'Could not read that date. Try 2 Dec 2026 or 02/12/2026';
      setState(() {});
      return;
    }
    if (parsed.isAfter(latest)) {
      _dateError = 'That date is in the future';
      setState(() {});
      return;
    }
    _dateError = null;
    setState(() {
      _selectedDate = parsed;
      _month = DateTime(parsed.year, parsed.month);
      _dateController.text = _formatFull(parsed);
    });
  }

  void _selectDay(int day) {
    final latest = dateOnly(DateTime.now());
    final date = DateTime(_month.year, _month.month, day);
    if (date.isAfter(latest)) return;
    setState(() {
      _selectedDate = date;
      _dateController.text = _formatFull(date);
      _dateError = null;
    });
  }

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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved ${_formatDate(date)} as a period start.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final canConfirm = !_saving;

    // The calendar is drawn on the card itself, in the app's own serif and
    // numerals, on the same paper — no bottom sheet, no quick chips, no
    // "Pick a date" escape hatch. A day is a tap; a date can also be typed
    // into the field below. Both feed the same selected date.
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cellCount = ((leading + daysInMonth) / 7).ceil() * 7;
    final today = dateOnly(DateTime.now());

    // The page gutter, plus clearance for the floating bar.
    //
    // This card is a full-screen page on the Today tab, so the bar is drawn
    // over its bottom 88dp. It had only `EdgeInsets.all(xl)`, which is 20 - the
    // Confirm button and the phase-guide link underneath it rendered *under*
    // the bar, and the capture run could never tap Confirm: the app stayed on
    // this card and every later capture photographed it. `pageInsets` is the
    // same function the rest of the app reserves space with, so it stays right
    // on a short window or beside the rail.
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: ElaraSpacing.pageInsets(context),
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

                  // The typed-date input.
                  Row(
                    children: [
                      Icon(
                        ElaraIcons.editDate,
                        size: 16,
                        color: tokens.textSecondaryStrong,
                      ),
                      const SizedBox(width: ElaraSpacing.xs),
                      Expanded(
                        child: Text(
                          'Type a date',
                          style: type.overline(tokens.textSecondaryStrong),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ElaraSpacing.xs),
                  TextField(
                    controller: _dateController,
                    textCapitalization: TextCapitalization.sentences,
                    style: type.body(tokens.textPrimary, size: 15),
                    decoration: InputDecoration(
                      hintText: '2 Dec 2026  or  02/12/2026',
                      hintStyle: type.body(
                        tokens.textSecondaryStrong.withValues(alpha: 0.5),
                        size: 14,
                      ),
                      filled: true,
                      fillColor: tokens.bgCard,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(ElaraRadii.chip),
                        borderSide: BorderSide(color: tokens.divider),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(ElaraRadii.chip),
                        borderSide: BorderSide(color: tokens.divider),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(ElaraRadii.chip),
                        borderSide: BorderSide(color: tokens.accentText),
                      ),
                      errorText: _dateError,
                      errorStyle: type.body(
                        tokens.dangerText.withValues(alpha: 0.9),
                        size: 12,
                      ),
                    ),
                    onSubmitted: _applyTypedDate,
                  ),
                  const SizedBox(height: ElaraSpacing.lg),

                  // The inline calendar.
                  Row(
                    children: [
                      // onTapDown, not onTap: a tap's micro-movement can let a
                      // competing gesture win the race and onTap never fires.
                      GestureDetector(
                        onTapDown: (_) => _shiftMonth(-1),
                        behavior: HitTestBehavior.opaque,
                        child: Icon(
                          ElaraIcons.previous,
                          color: tokens.textPrimary,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${_months[_month.month - 1]} ${_month.year}',
                          textAlign: TextAlign.center,
                          style: type.display(tokens.textPrimary, size: 16),
                        ),
                      ),
                      GestureDetector(
                        onTapDown:
                            (_month.year == today.year &&
                                _month.month == today.month)
                            ? null
                            : (_) => _shiftMonth(1),
                        behavior: HitTestBehavior.opaque,
                        child: Icon(
                          ElaraIcons.next,
                          color:
                              (_month.year == today.year &&
                                  _month.month == today.month)
                              ? tokens.textSecondaryStrong.withValues(
                                  alpha: 0.4,
                                )
                              : tokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: ElaraSpacing.sm),
                  Row(
                    children: [
                      for (final label in _weekdays)
                        Expanded(
                          child: Center(
                            child: Text(
                              label,
                              style: type
                                  .overline(tokens.textSecondaryStrong)
                                  .copyWith(fontSize: 11),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: ElaraSpacing.xs),
                  for (var row = 0; row < cellCount ~/ 7; row++)
                    Row(
                      children: [
                        for (var col = 0; col < 7; col++)
                          Expanded(
                            child: _buildCell(
                              row * 7 + col - leading + 1,
                              daysInMonth,
                              tokens,
                              type,
                              today,
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: ElaraSpacing.lg),

                  // The live readout, so the choice is never in doubt before
                  // the card is confirmed.
                  Text(
                    'Selected: ${_formatDate(_selectedDate)}',
                    style: type
                        .body(tokens.accentText, size: 14)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: ElaraSpacing.xl),
                  ProtoButton(
                    icon: _saving ? null : ElaraIcons.confirmed,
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

  Widget _buildCell(
    int day,
    int daysInMonth,
    ElaraTokens tokens,
    ElaraTypography type,
    DateTime today,
  ) {
    if (day < 1 || day > daysInMonth) {
      return const SizedBox(height: 40);
    }
    final date = DateTime(_month.year, _month.month, day);
    final isPicked = date == _selectedDate;
    final isFuture = date.isAfter(today);
    final isToday = date == today;
    return GestureDetector(
      // onTapDown, not onTap: on this phone the finger's micro-movement on a
      // tap can let a competing gesture win the race and onTap never fires,
      // so the day looks dead. Reporting on pointer-down captures the tap
      // before anything can swallow it.
      onTapDown: isFuture ? null : (_) => _selectDay(day),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 40,
        child: Center(
          child: Container(
            // 32px circle: small enough to fit the narrowest cell at
            // 320dp (~38px per day after card padding) and readable at
            // every width, so the calendar never overflows its row.
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isPicked ? tokens.textPrimary : Colors.transparent,
              shape: BoxShape.circle,
              border: isToday && !isPicked
                  ? Border.all(color: tokens.accentText, width: 1.5)
                  : null,
            ),
            child: Text(
              '$day',
              style: type.number(
                // The selected day sits on `textPrimary` - which is *not* the
                // same colour in both themes. It is near-black in the light
                // palette and near-white in the dark one, so `onInk` (a fixed
                // pale cream) was the ink for a dark disc. On this phone, in
                // dark mode, the chosen day was 2 in cream on cream: a ghost.
                // The disc and its ink have to come from the same palette.
                isPicked
                    ? tokens.bgPrimary
                    : isFuture
                    ? tokens.textSecondaryStrong.withValues(alpha: 0.4)
                    : tokens.textPrimary,
                size: 14,
                weight: isPicked ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatFull(DateTime date) {
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_months[date.month - 1].substring(0, 3)} ${date.year}';
  }
}
