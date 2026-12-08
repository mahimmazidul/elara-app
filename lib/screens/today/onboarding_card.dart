import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../app_info.dart';
import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../care/partner_guide_screen.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/icons.dart';

class OnboardingCard extends StatefulWidget {
  const OnboardingCard({super.key});
  @override
  State<OnboardingCard> createState() => _OnboardingCardState();
}

class _OnboardingCardState extends State<OnboardingCard> {
  DateTime? _selectedDate;
  bool _saving = false;
  Future<void> _pickDate() async {
    final tokens = context.elara;
    final now = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,

      firstDate: DateTime(now.year - 3),
      lastDate: now,
      helpText: 'Last period start',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            datePickerTheme: DatePickerThemeData(
              backgroundColor: tokens.bgCard,
              surfaceTintColor: tokens.transparent,
              headerBackgroundColor: tokens.bgPrimary,
              headerForegroundColor: tokens.textPrimary,
              todayForegroundColor: WidgetStateProperty.all(tokens.accentText),
              dayBackgroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? tokens.accent
                    : tokens.transparent,
              ),
              dayForegroundColor: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.selected)
                    ? tokens.onPhase
                    : tokens.textPrimary,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = dateOnly(picked));
    }
  }

  Future<void> _confirm() async {
    final date = _selectedDate;
    if (date == null || _saving) return;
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
    final canConfirm = _selectedDate != null && !_saving;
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
                  ElaraPressable(
                    onTap: _saving ? null : _pickDate,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: ElaraSpacing.lg,
                        vertical: ElaraSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.bgPrimary,
                        borderRadius: BorderRadius.circular(ElaraRadii.chip),
                        border: Border.all(color: tokens.divider),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ElaraIcons.day,
                            size: 18,
                            color: tokens.textSecondaryStrong,
                          ),
                          const SizedBox(width: ElaraSpacing.md),
                          Expanded(
                            child: Text(
                              _selectedDate == null
                                  ? 'Choose a date'
                                  : _formatDate(_selectedDate!),
                              style: type.bodyStrong(
                                _selectedDate == null
                                    ? tokens.textSecondaryStrong
                                    : tokens.textPrimary,
                                size: 15,
                              ),
                            ),
                          ),
                          Icon(
                            ElaraIcons.disclosure,
                            size: 16,
                            color: tokens.textSecondaryStrong,
                          ),
                        ],
                      ),
                    ),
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
