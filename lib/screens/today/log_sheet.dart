import 'package:material_ui/material_ui.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../calendar/period_start_flow.dart';
import '../symptoms/symptom_editor.dart';

Future<void> showLogSheet(BuildContext context) async {
  final choice = await showModalBottomSheet<_LogChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _LogSheet(),
  );
  if (choice == null || !context.mounted) return;
  switch (choice) {
    case _LogChoice.periodStart:
      await logPeriodStart(context);
    case _LogChoice.symptom:
      await SymptomEditor.show(context);
  }
}

enum _LogChoice { periodStart, symptom }

class _LogSheet extends StatelessWidget {
  const _LogSheet();
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          // The sheet surface follows the theme, as the redesign's Sheet does
          // with `bg-card`. It used to be a hardcoded cream: the text used
          // theme colours, so in dark mode the result was near-white text on
          // white paper - the "why is this like this in darkmode" report.
          color: tokens.bgCard,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(34),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ElaraSpacing.xl,
            ElaraSpacing.lg,
            ElaraSpacing.xl,
            ElaraSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Log',
                style: type.displayHeading(tokens.textPrimary),
              ),
              const SizedBox(height: ElaraSpacing.xxs),
              Text(
                'What would you like to write down?',
                style: type.caption(tokens.textSecondaryStrong),
              ),
              const SizedBox(height: ElaraSpacing.lg),
              ElaraPressable(
                onTap: () => Navigator.of(context).pop(_LogChoice.periodStart),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: ElaraSpacing.lg,
                    vertical: ElaraSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgCard,
                    borderRadius: BorderRadius.circular(ElaraRadii.card),
                    border: Border.all(
                      color: tokens.divider.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: tokens.divider.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          ElaraIcons.recorded,
                          size: 18,
                          color: tokens.textSecondaryStrong,
                        ),
                      ),
                      const SizedBox(width: ElaraSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A period start',
                              style: type.bodyStrong(
                                tokens.textPrimary,
                                size: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Choose the day it began.',
                              style: type.caption(tokens.textSecondaryStrong),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        ElaraIcons.disclosure,
                        size: 18,
                        color: tokens.textSecondaryStrong,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              ElaraPressable(
                onTap: () => Navigator.of(context).pop(_LogChoice.symptom),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: ElaraSpacing.lg,
                    vertical: ElaraSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgCard,
                    borderRadius: BorderRadius.circular(ElaraRadii.card),
                    border: Border.all(
                      color: tokens.divider.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: tokens.divider.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          ElaraIcons.symptom,
                          size: 18,
                          color: tokens.textSecondaryStrong,
                        ),
                      ),
                      const SizedBox(width: ElaraSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A symptom',
                              style: type.bodyStrong(
                                tokens.textPrimary,
                                size: 15,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Note what she felt, and when.',
                              style: type.caption(tokens.textSecondaryStrong),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        ElaraIcons.disclosure,
                        size: 18,
                        color: tokens.textSecondaryStrong,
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
}
