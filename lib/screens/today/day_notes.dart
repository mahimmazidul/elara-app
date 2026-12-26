import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../data/models/symptom.dart';
import '../../providers/reminders_provider.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_theme.dart';
import '../../utils/voice.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../reminders/care_reminder_editor.dart';
import '../symptoms/symptom_editor.dart';

class DayNotes extends StatelessWidget {
  const DayNotes({super.key});
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final symptoms = context.watch<SymptomsProvider>();
    final reminders = context.watch<RemindersProvider>();
    final today = dateOnly(DateTime.now());

    final recent = symptoms.recent
        .where(
          (s) => !dateOnly(
            s.date,
          ).isBefore(today.subtract(const Duration(days: 1))),
        )
        .toList();
    final planned = reminders.upcoming(days: 1);
    if (recent.isEmpty && planned.isEmpty) {
      return Wrap(
        spacing: ElaraSpacing.sm,
        runSpacing: ElaraSpacing.sm,
        children: [
          ProtoButton(
            icon: ElaraIcons.symptom,
            variant: ProtoButtonVariant.secondary,
            onPressed: () => SymptomEditor.show(context),
            child: const Text('Record a symptom'),
          ),
          ProtoButton(
            icon: ElaraIcons.disclosure,
            variant: ProtoButtonVariant.secondary,
            onPressed: () => CareReminderEditor.show(
              context,
              initialDate: today.add(const Duration(days: 1)),
            ),
            child: const Text('Plan something'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Icon(
                ElaraIcons.symptom,
                size: ElaraIcons.size,
                color: tokens.textSecondaryStrong,
              ),
              const SizedBox(width: ElaraSpacing.sm),
              Expanded(
                child: Text(
                  Voice.current.mentionedPrefix + _symptomLine(recent),
                  style: type.body(tokens.textSecondaryStrong),
                ),
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.xs),
        ],
        if (planned.isNotEmpty)
          for (final reminder in planned)
            Row(
              children: [
                Icon(
                  ElaraIcons.notification,
                  size: ElaraIcons.size,
                  color: tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.sm),
                Expanded(
                  child: Text(
                    '${_when(reminder.date, today)}: ${reminder.title}',
                    style: type.body(tokens.textSecondaryStrong),
                  ),
                ),
                ElaraPressable(
                  onTap: () => CareReminderEditor.show(
                    context,
                    initialDate: reminder.date,
                    existing: reminder,
                  ),
                  child: Text(
                    'Edit',
                    style: type.bodyStrong(tokens.accentText, size: 13),
                  ),
                ),
              ],
            ),
        const SizedBox(height: ElaraSpacing.sm),
        Wrap(
          spacing: ElaraSpacing.sm,
          runSpacing: ElaraSpacing.sm,
          children: [
            ProtoButton(
              icon: ElaraIcons.plus,
              variant: ProtoButtonVariant.secondary,
              onPressed: () => SymptomEditor.show(context),
              child: const Text('Record a symptom'),
            ),
            ProtoButton(
              icon: ElaraIcons.plus,
              variant: ProtoButtonVariant.secondary,
              onPressed: () => CareReminderEditor.show(
                context,
                initialDate: today.add(const Duration(days: 1)),
              ),
              child: const Text('Plan something'),
            ),
          ],
        ),
      ],
    );
  }

  static String _symptomLine(List<Symptom> symptoms) {
    final today = dateOnly(DateTime.now());
    final parts = <String>[];
    for (final symptom in symptoms) {
      final day = dateOnly(symptom.date);
      final when = day == today ? 'today' : 'yesterday';
      parts.add('${symptom.kind.label.toLowerCase()} $when');
    }
    if (parts.length == 1) return parts.first;
    return '${parts.take(parts.length - 1).join(', ')} and ${parts.last}';
  }

  static String _when(DateTime date, DateTime today) {
    final day = dateOnly(date);
    if (day == today) return 'Today';
    if (day == today.add(const Duration(days: 1))) return 'Tomorrow';
    if (day.isBefore(today)) return 'Overdue';
    return 'Coming up';
  }
}
