import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app_info.dart';
import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../care/partner_guide_screen.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/date_sheet.dart';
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
    // `onPick` as well as the pop value: if the sheet is dismissed by a scrim
    // miss or a drag, the pop value is null, and the tapped day would be lost
    // (the sheet closes and the chip still reads Today).
    var tapped = _selectedDate;
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ElaraDateSheet(
        initial: _selectedDate,
        // Nothing in the future can be a last period start, which is the
        // prototype's `max` on the input.
        latest: dateOnly(DateTime.now()),
        onPick: (date) => tapped = dateOnly(date),
      ),
    );
    final resolved = dateOnly(picked ?? tapped);
    if (mounted && resolved != _selectedDate) {
      setState(() => _selectedDate = resolved);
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
