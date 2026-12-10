import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/sub_page.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../reminders/reminders_screen.dart';
import '../symptoms/symptoms_screen.dart';
import 'day_notes.dart';

class NotesPage extends StatelessWidget {
  const NotesPage({super.key});
  static Route<void> route(BuildContext context) {
    return MaterialPageRoute<void>(builder: (_) => const NotesPage());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraSubPage(
      title: 'Notes and plans',
      subtitle:
          'Symptoms she has recorded and reminders you have written. Both stay '
          'on this phone.',
      children: [
        ElaraRise(child: DayNotes()),
        const SizedBox(height: ElaraSpacing.lg),

        ElaraRise(
          child: ProtoGroup(
            label: 'History',
            children: [
              ElaraPressable(
                onTap: () =>
                    Navigator.of(context).push(SymptomsScreen.route(context)),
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
                            'Symptom history',
                            style: type.bodyStrong(
                              tokens.textPrimary,
                              size: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _symptomSummary(context),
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
              ElaraPressable(
                onTap: () =>
                    Navigator.of(context).push(RemindersScreen.route(context)),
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
                        ElaraIcons.notification,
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
                            'Care reminders',
                            style: type.bodyStrong(
                              tokens.textPrimary,
                              size: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _reminderSummary(context),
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
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.lg),
        ElaraRise(
          child: Text(
            'A symptom recorded here is what the suggestions on Today read. '
            'Nothing is inferred from a day with no records: an empty log is a '
            'normal log.',
            style: type.caption(tokens.textSecondaryStrong),
          ),
        ),
      ],
    );
  }

  static String _symptomSummary(BuildContext context) {
    final recent = context.watch<SymptomsProvider>().recent;
    if (recent.isEmpty) return 'Nothing recorded yet';
    final days = recent.map((s) => dateOnly(s.date)).toSet().length;
    return days == 1 ? 'Recorded on 1 day' : 'Recorded on $days days';
  }

  static String _reminderSummary(BuildContext context) {
    final upcoming = context.watch<RemindersProvider>().upcoming();
    if (upcoming.isEmpty) return 'Nothing planned';
    if (upcoming.length == 1) return '1 planned in the next week';
    return '${upcoming.length} planned in the next week';
  }
}
