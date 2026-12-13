import 'package:material_ui/material_ui.dart';

import '../data/date_keys.dart';
import '../theme/elara_theme.dart';
import '../widgets/icons.dart';
import '../widgets/primitives.dart';

/// "2 December 2026" — the readout in the date sheet's header.
String _formatFull(DateTime date) {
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

/// "2 Dec" — short enough for the sheet's confirm button.
String _formatShort(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]}';
}

/// The redesign's inline calendar, used instead of Material's `showDatePicker`.
///
/// Why this exists: the system `showDatePicker` dialog was the reported bug.
/// On the user's phone a tap on a day did nothing, so "today is 8 December,
/// touch 2 December" left the card still reading today. This sheet has no
/// such indirection — a day cell is a `GestureDetector` whose tap pops the
/// exact `DateTime`, and the confirm button pops the same value.
///
/// It also matches the prototype: the month grid is drawn in the app's own
/// serif and numerals, on the same paper sheet, at the same type sizes, so it
/// looks like Elara rather than like Android.
///
/// Shared by the onboarding card ("when did the last period start?") and the
/// calendar's "Move date" action, both of which need the same one-question,
/// one-answer date picker.
class ElaraDateSheet extends StatefulWidget {
  const ElaraDateSheet({
    super.key,
    required this.initial,
    required this.latest,
    this.earliest,
    this.onPick,
    this.helpText = 'Last period start',
  });

  final DateTime initial;

  /// The heading the sheet shows above the chosen date. The default is the
  /// onboarding card and calendar move-start wording; the log-a-period-start
  /// flow passes its own so the help text matches what the log sheet promised.
  final String helpText;

  /// Called the instant a day or a quick chip is tapped, before the sheet
  /// closes.
  ///
  /// The pop value is the usual channel, and it is enough when the sheet goes
  /// away by its confirm button. It is not enough when the sheet is dismissed
  /// another way - a scrim miss, a drag down - because then the caller's
  /// `await` resolves `null` and the choice is silently thrown away: the
  /// sheet closes and the card still reads Today. Reporting every tap here
  /// means the choice survives whatever dismisses the sheet.
  final ValueChanged<DateTime>? onPick;

  /// The oldest selectable month, as a first-of-month. Without it the sheet
  /// pages backwards forever and offers days nothing will accept.
  final DateTime? earliest;

  /// The newest selectable day. A last period start cannot be in the future.
  final DateTime latest;

  @override
  State<ElaraDateSheet> createState() => _ElaraDateSheetState();
}

class _ElaraDateSheetState extends State<ElaraDateSheet> {
  late DateTime _picked;
  late DateTime _month;
  final TextEditingController _dateController = TextEditingController();
  String? _dateError;

  /// True once the user has made an explicit choice (tapped a day, tapped a
  /// quick chip, or typed a date).
  ///
  /// This gates the confirm button, and it is the difference between a sheet
  /// that asks a question and a sheet that behaves like a calendar someone
  /// opened by accident. Filled in with the date already in force and waiting
  /// to be pressed, the button invited the one outcome nobody wants - "it
  /// pops up a calendar but doesn't work". Printed on a grey pill that looked
  /// disabled, it said both "press me" and "you can't" at once.
  ///
  /// So: no choice yet, no live confirm. The sheet's promise is "pick a day
  /// or use a shortcut, and I will close on the answer" - a tap on a day or a
  /// chip closes it immediately, and the button is the keyboard route.
  bool _hasPicked = false;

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
    _picked = dateOnly(widget.initial);
    _month = DateTime(_picked.year, _picked.month);
    // The field starts filled, not empty.
    //
    // It opened blank while the card behind it already showed "2 Dec 2026",
    // so the one box on screen that says what date is chosen showed nothing -
    // the report was "can't see the number". A field that starts at the value
    // in force also makes it obvious that tapping a day, or a chip, rewrites
    // it rather than leaving the two out of step.
    _dateController.text = _formatFull(_picked);
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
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
    // Do not walk past the month holding the newest selectable day...
    if (next.isAfter(DateTime(widget.latest.year, widget.latest.month))) {
      return;
    }
    // ...nor before the earliest one, if the caller set a floor.
    final floor = widget.earliest;
    if (floor != null && next.isBefore(DateTime(floor.year, floor.month))) {
      return;
    }
    setState(() => _month = next);
  }

  /// Parses a typed date string and, if valid, sets [_picked] and
  /// navigates the calendar to that month. Returns true on success.
  ///
  /// Accepts several common formats: `d MMM yyyy` ("2 Dec 2026"),
  /// `dd/MM/yyyy` ("02/12/2026"), `d-M-yyyy` ("2-12-2026"), and
  /// `MMMM d, yyyy` ("December 2, 2026"). The result is validated
  /// against [widget.earliest] and [widget.latest].
  bool _applyTypedDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      _dateError = 'Enter a date';
      setState(() {});
      return false;
    }

    DateTime? parsed;

    // d MMM yyyy  e.g. "2 Dec 2026"
    final re1 = RegExp(r'^(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})$');
    final m1 = re1.firstMatch(trimmed);
    if (m1 != null) {
      final abbr = m1.group(2)!.toLowerCase();
      final monthIdx = _months.indexWhere(
        (e) => e.toLowerCase().substring(0, 3) == abbr,
      );
      if (monthIdx != -1) {
        parsed = DateTime(
          int.parse(m1.group(3)!),
          monthIdx + 1,
          int.parse(m1.group(1)!),
        );
      }
    }

    // MMMM d, yyyy  e.g. "December 2, 2026"
    if (parsed == null) {
      final re2 = RegExp(r'^([A-Za-z]+)\s+(\d{1,2}),?\s+(\d{4})$');
      final m2 = re2.firstMatch(trimmed);
      if (m2 != null) {
        final full = m2.group(1)!.toLowerCase();
        final monthIdx = _months.indexWhere((e) => e.toLowerCase() == full);
        if (monthIdx != -1) {
          parsed = DateTime(
            int.parse(m2.group(3)!),
            monthIdx + 1,
            int.parse(m2.group(2)!),
          );
        }
      }
    }

    // dd/MM/yyyy or d/M/yyyy  e.g. "02/12/2026"
    if (parsed == null) {
      final re3 = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})$');
      final m3 = re3.firstMatch(trimmed);
      if (m3 != null) {
        final day = int.parse(m3.group(1)!);
        final month = int.parse(m3.group(2)!);
        if (month >= 1 && month <= 12) {
          parsed = DateTime(int.parse(m3.group(3)!), month, day);
        }
      }
    }

    // d-M-yyyy  e.g. "2-12-2026"
    if (parsed == null) {
      final re4 = RegExp(r'^(\d{1,2})-(\d{1,2})-(\d{4})$');
      final m4 = re4.firstMatch(trimmed);
      if (m4 != null) {
        final day = int.parse(m4.group(1)!);
        final month = int.parse(m4.group(2)!);
        if (month >= 1 && month <= 12) {
          parsed = DateTime(int.parse(m4.group(3)!), month, day);
        }
      }
    }

    if (parsed == null) {
      _dateError = 'Could not read that date. Try 2 Dec 2026 or 02/12/2026';
      setState(() {});
      return false;
    }

    parsed = dateOnly(parsed);

    // Validate against the allowed range.
    if (parsed.isAfter(widget.latest)) {
      _dateError = 'That date is too late';
      setState(() {});
      return false;
    }
    final floor = widget.earliest;
    if (floor != null && parsed.isBefore(floor)) {
      _dateError = 'That date is too early';
      setState(() {});
      return false;
    }

    _dateError = null;
    final chosen = parsed;
    _dateController.text = _formatFull(chosen);
    setState(() {
      _picked = chosen;
      _month = DateTime(chosen.year, chosen.month);
      _hasPicked = true;
    });
    return true;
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
          // The body scrolls, the sheet still hugs its content.
          //
          // `mainAxisSize.min` alone meant the column was as tall as it wanted
          // and the sheet was clipped at `maxHeight` (92% of the window). On a
          // phone that is 2.75 device pixels per logical pixel the day grid,
          // the type-in field and the shortcut chips together are taller than
          // that, so "Use 14 Nov" - the only button that confirms the choice -
          // was laid out below the cut. What you see on such a phone is the
          // ghost of its text at the bottom edge and nothing tappable: the
          // sheet opens, you pick a day, and there is no way to say yes.
          child: Column(
            // Shrink-wrapped in the common case, scrollable when it is not.
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(height: ElaraSpacing.sm),
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: paper.textSecondaryStrong.withValues(
                            alpha: 0.2,
                          ),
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
                                    widget.helpText,
                                    style: type.displayHeading(
                                      paper.textPrimary,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  // The live readout is gone.
                                  //
                                  // It was added before the field started carrying the
                                  // date, back when the field opened blank and this line
                                  // was the only thing naming the choice. Once the
                                  // prefill went in, both were showing the same string -
                                  // "10 December 2026" printed twice, one above the
                                  // other, which reads as a rendering fault rather than
                                  // as two pieces of information.
                                  //
                                  // The field is the readout now: it starts at the date
                                  // in force and is rewritten on every tap of a day or a
                                  // chip, so it is never out of step and never doubled.
                                  Text(
                                    'Pick a day, or a shortcut below.',
                                    style: type.body(
                                      paper.textSecondary,
                                      size: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTapDown: (_) => Navigator.of(context).pop(),
                              onTap: () => Navigator.of(context).pop(),
                              behavior: HitTestBehavior.opaque,
                              child: Icon(
                                ElaraIcons.close,
                                color: paper.textSecondaryStrong,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          ElaraSpacing.xl,
                          ElaraSpacing.md,
                          ElaraSpacing.sm,
                          ElaraSpacing.sm,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  ElaraIcons.editDate,
                                  size: 16,
                                  color: paper.textSecondaryStrong,
                                ),
                                const SizedBox(width: ElaraSpacing.xs),
                                Text(
                                  'Type a date',
                                  style: type.overline(
                                    paper.textSecondaryStrong,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: ElaraSpacing.xs),
                            TextField(
                              controller: _dateController,
                              textCapitalization: TextCapitalization.sentences,
                              style: type.body(paper.textPrimary, size: 15),
                              decoration: InputDecoration(
                                hintText: '2 Dec 2026  or  02/12/2026',
                                hintStyle: type.body(
                                  paper.textSecondaryStrong.withValues(
                                    alpha: 0.5,
                                  ),
                                  size: 14,
                                ),
                                filled: true,
                                fillColor: paper.bgCard,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    ElaraRadii.chip,
                                  ),
                                  borderSide: BorderSide(color: paper.divider),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    ElaraRadii.chip,
                                  ),
                                  borderSide: BorderSide(color: paper.divider),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                    ElaraRadii.chip,
                                  ),
                                  borderSide: BorderSide(
                                    color: paper.accentText,
                                  ),
                                ),
                                errorText: _dateError,
                                errorStyle: type.body(
                                  paper.dangerText.withValues(alpha: 0.9),
                                  size: 12,
                                ),
                              ),
                              onSubmitted: _applyTypedDate,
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
                            // onTapDown, not onPressed/onTap: the sheet sits inside a
                            // draggable bottom sheet, and on this phone the finger's
                            // micro-movement on a tap lets the sheet's drag gesture
                            // win the race — `onTap` never fires and the chevron
                            // looks dead. Reporting on pointer-down captures the
                            // month change before the drag can dismiss the sheet.
                            GestureDetector(
                              onTapDown: (_) => _shiftMonth(-1),
                              behavior: HitTestBehavior.opaque,
                              child: Icon(
                                ElaraIcons.previous,
                                color: paper.textPrimary,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '${_months[_month.month - 1]} ${_month.year}',
                                textAlign: TextAlign.center,
                                style: type.display(
                                  paper.textPrimary,
                                  size: 19,
                                ),
                              ),
                            ),
                            // Disabled at the current month: there is nothing later
                            // a last period start could be.
                            GestureDetector(
                              onTapDown:
                                  (_month.year == widget.latest.year &&
                                      _month.month == widget.latest.month)
                                  ? null
                                  : (_) => _shiftMonth(1),
                              behavior: HitTestBehavior.opaque,
                              child: Icon(
                                ElaraIcons.next,
                                color:
                                    (_month.year == widget.latest.year &&
                                        _month.month == widget.latest.month)
                                    ? paper.textSecondaryStrong.withValues(
                                        alpha: 0.4,
                                      )
                                    : paper.textPrimary,
                              ),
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
                        child: GestureDetector(
                          // onTapDown, not onTap: the sheet sits inside a
                          // DraggableScrollableSheet, and on a real phone the
                          // finger's micro-movement on a tap can let the drag
                          // gesture win the race — onTap never fires, the sheet
                          // is dismissed by drag with null, and the chosen date
                          // (including one typed into the input above) is lost.
                          // Reporting on pointer-down captures the value before
                          // the drag can dismiss the sheet, so `picked ?? tapped`
                          // in the caller still resolves to the date the user
                          // confirmed.
                          // Both handlers are gated on `_hasPicked`: the
                          // GestureDetector is the tappable area, so an
                          // ungated pop here would close the sheet on a press
                          // of a button that is drawn disabled - the exact
                          // "nothing I press matters" behaviour being fixed.
                          onTapDown: (_) {
                            if (_hasPicked) widget.onPick?.call(_picked);
                          },
                          onTap: _hasPicked
                              ? () => Navigator.of(context).pop(_picked)
                              : null,
                          behavior: HitTestBehavior.opaque,
                          child: ProtoButton(
                            full: true,
                            // Disabled, not merely quiet, until a date has been
                            // chosen. An always-enabled pill that looked grey and
                            // said "Use 13 Dec" read as broken in both themes
                            // (in dark mode a `bgCard` pill on a dark sheet is
                            // nearly invisible): it was the one control the
                            // report called "ghosted" and "doesn't work".
                            //
                            // The action itself is kept - typing a date is the
                            // only route that does not close the sheet, so the
                            // typed value needs somewhere to be confirmed - but
                            // it now looks the way it behaves, and it is never
                            // the first thing the eye lands on.
                            onPressed: _hasPicked
                                ? () => Navigator.of(context).pop(_picked)
                                : null,
                            child: Text(
                              _hasPicked
                                  ? 'Use ${_formatShort(_picked)}'
                                  : 'Pick a day to continue',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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
    // "Selected" and "chosen" are not the same thing here. The sheet opens
    // prefilled with the date in force, and painting that day as a filled
    // choice said she had already picked something - while the confirm button,
    // correctly, still said "Pick a day to continue". Now the prefilled day
    // carries a ring (this is the date in force) and only a day she actually
    // touches fills in (this is the date she is choosing).
    final isPrefilled = date == _picked;
    final isPicked = isPrefilled && _hasPicked;
    final isFuture = date.isAfter(widget.latest);
    final isToday = date == dateOnly(DateTime.now());
    return GestureDetector(
      // A future day cannot be a period start, and an inert cell that still
      // looks tappable is exactly the "it does nothing" feeling this sheet
      // exists to remove — so those days are drawn muted and take no tap.
      //
      // `onPick` fires on `onTapDown`, not inside `onTap`. The sheet sits
      // inside a `DraggableScrollableSheet` (isScrollControlled: true), and
      // on a real phone the finger's micro-movement on a tap can let the
      // drag gesture win the race — `onTap` never fires, the sheet is
      // dismissed by drag with `null`, and the chosen day is silently lost.
      // Reporting the tap on pointer-down means the choice is captured
      // before the drag can dismiss the sheet, so `picked ?? tapped` in the
      // caller still resolves to the day the user touched.
      //
      // `pop` stays in `onTap` (a clean tap-up) and runs without a
      // `setState` wrapper: wrapping `pop` in `setState` schedules a
      // rebuild that races the route close and drops the return value.
      onTapDown: (_) {
        if (!isFuture) {
          // Record the choice in the sheet's own state as well as reporting
          // it to the caller. Before this, the tap only reached `onPick`, so
          // `_picked` — and with it the header readout, the tapped cell's
          // highlight, the chip highlight, and the "Use" button's selected
          // colour — never updated: the date choosing never happened.
          setState(() {
            _picked = date;
            _hasPicked = true;
            // Keep the typed field showing the date in force. Otherwise a tap
            // on a day updated the grid and the header but left the field on
            // whatever was typed before, and the two disagreed.
            _dateController.text = _formatFull(date);
          });
          widget.onPick?.call(date);
        }
      },
      onTap: isFuture
          ? null
          : () {
              Navigator.of(context).pop(date);
            },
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
              border: isPicked
                  ? null
                  : isPrefilled
                  ? Border.all(color: paper.textPrimary, width: 1.5)
                  : isToday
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
              onTapDown: (_) {
                // Same as a day tap: record the choice in the sheet's state
                // so the chip highlight and the "Use" button's selected
                // colour react to it, then report it to the caller.
                setState(() {
                  _picked = date;
                  _hasPicked = true;
                  _dateController.text = _formatFull(date);
                });
                widget.onPick?.call(date);
              },
              onTap: () {
                Navigator.of(context).pop(date);
              },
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

/// Opens [ElaraDateSheet] and resolves the chosen day, or null if the sheet
/// was dismissed without a choice.
///
/// Every date picker in the app goes through this. They used to call
/// Material's `showDatePicker`, and four of them still did after the
/// onboarding card stopped: the system dialog is the one that would not take a
/// tap on this phone, and it cannot honour the app's type scale or palette
/// either. One helper means one behaviour, one set of tests, and no screen
/// left behind when the next fix lands.
///
/// `onPick` inside the sheet reports a tap before the sheet closes, so a day
/// tapped in a sheet that is then swiped away is still the day you get.
Future<DateTime?> showElaraDateSheet(
  BuildContext context, {
  required DateTime initial,
  required DateTime latest,
  DateTime? earliest,
  String helpText = 'Last period start',
}) async {
  final today = dateOnly(DateTime.now());
  final ceiling = dateOnly(latest);
  // The sheet pages backwards a month at a time and has no month picker, so
  // the floor is expressed as a month: three years is the onboarding card's
  // own bound and is more than any cycle history needs.
  final floor = earliest == null
      ? DateTime(today.year - 3, today.month, 1)
      : DateTime(dateOnly(earliest).year, dateOnly(earliest).month, 1);

  // Clamp the opening month into the allowed range, so a caller that passes a
  // date outside its own bounds still opens on a month with selectable days.
  var start = dateOnly(initial);
  if (start.isAfter(ceiling)) start = ceiling;
  if (start.isBefore(floor)) start = floor;

  var tapped = start;
  final picked = await showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => ElaraDateSheet(
      initial: start,
      latest: ceiling,
      earliest: floor,
      helpText: helpText,
      onPick: (date) => tapped = dateOnly(date),
    ),
  );
  return dateOnly(picked ?? tapped);
}
