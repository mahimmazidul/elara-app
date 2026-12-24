import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../data/models/care_reminder.dart';
import '../../providers/reminders_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/back_button.dart';
import '../../widgets/edge_back_gesture.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import 'care_reminder_editor.dart';
import '../../widgets/elara_route.dart';

class RemindersScreen extends StatelessWidget {
  const RemindersScreen({super.key});

  static Route<void> route(BuildContext context) =>
      elaraRoute<void>(context, const RemindersScreen(), name: 'reminders');

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final provider = context.watch<RemindersProvider>();
    final today = dateOnly(DateTime.now());
    final all = provider.all;
    final pending = all.where((r) => !r.done).toList();
    final done = all.where((r) => r.done).toList();
    final past = pending.where((r) => r.date.isBefore(today)).toList();
    final upcoming = pending.where((r) => !r.date.isBefore(today)).toList();

    return ElaraEdgeBackGesture(
      child: Scaffold(
        backgroundColor: tokens.bgPrimary,
      body: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElaraSpacing.readableWidth),
          child: ListView(
            padding: ElaraSpacing.pageInsets(context, underStatusBar: false)
                .copyWith(bottom: ElaraSpacing.xxl),
            children: [
              ElaraRise(
                child: ProtoSectionHeader(
                  leading: const ElaraBackButton(size: 40),
                  title: 'Care reminders',
                  subtitle:
                      'Small, useful things: supplies before they run out, an '
                      'errand, an evening she\u2019d enjoy. Just notes for a day, '
                      'kept apart from anything the app estimates.',
                  action: 'Plan',
                  onAction: () =>
                      CareReminderEditor.show(context, initialDate: today),
                ),
              ),

              const SizedBox(height: ElaraSpacing.lg),
              ElaraRise(
                child: ProtoCard(
                  tone: ProtoCardTone.flat,
                  child: Row(
                    children: [
                      Icon(
                        ElaraIcons.notification,
                        size: 18,
                        color: tokens.textSecondaryStrong,
                      ),
                      const SizedBox(width: ElaraSpacing.sm),
                      Expanded(
                        child: Text(
                          provider.summary,
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                      ),
                      if (pending.isNotEmpty)
                        ProtoBadge(
                          '${pending.length} pending',
                          tone: ProtoBadgeTone.warn,
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: ElaraSpacing.xl),
              if (all.isEmpty)
                ElaraRise(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EmptyState(
                        icon: ElaraIcons.notification,
                        title: 'Nothing planned yet',
                        message:
                            'Adding something is up to you. If you\u2019d rather not '
                            'plan ahead, Elara works the same without it.',
                      ),
                      const SizedBox(height: ElaraSpacing.lg),
                      ProtoButton(
                        icon: ElaraIcons.plus,
                        variant: ProtoButtonVariant.secondary,
                        onPressed: () => CareReminderEditor.show(
                          context,
                          initialDate: DateTime.now().add(
                            const Duration(days: 1),
                          ),
                        ),
                        child: const Text('Plan something'),
                      ),
                    ],
                  ),
                )
              else ...[
                if (past.isNotEmpty) ...[
                  ElaraRise(
                    child: ProtoGroup(
                      label: 'Past',
                      children: [
                        for (final reminder in past)
                          _ReminderRow(
                            reminder: reminder,
                            dateLabel: _pastLabel(reminder.date, today),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: ElaraSpacing.lg),
                ],
                if (upcoming.isNotEmpty) ...[
                  ElaraRise(
                    child: ProtoGroup(
                      label: 'Coming up',
                      children: [
                        for (final reminder in upcoming)
                          _ReminderRow(
                            reminder: reminder,
                            dateLabel:
                                _upcomingLabel(reminder.date, today),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: ElaraSpacing.lg),
                ],
                if (done.isNotEmpty)
                  ElaraRise(
                    child: ProtoGroup(
                      label: 'Done',
                      children: [
                        for (final reminder in done)
                          _ReminderRow(
                            reminder: reminder,
                            dateLabel: _pastLabel(reminder.date, today),
                          ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }

  static const List<String> _months = [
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
  static String _upcomingLabel(DateTime date, DateTime today) {
    if (date == today) return 'Today';
    if (date == addCalendarDays(today, 1)) return 'Tomorrow';
    return '${date.day} ${_months[date.month - 1]}';
  }

  static String _pastLabel(DateTime date, DateTime today) {
    if (date == today) return 'Today';
    return '${date.day} ${_months[date.month - 1]}';
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.reminder, required this.dateLabel});
  final CareReminder reminder;
  final String dateLabel;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final provider = context.read<RemindersProvider>();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProtoCheckCircle(
          checked: reminder.done,
          onChanged: (value) =>
              provider.setDone(reminder, value),
        ),
        const SizedBox(width: ElaraSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      reminder.title,
                      style: context.type.subtitle(
                        reminder.done
                            ? tokens.textSecondaryStrong
                            : tokens.textPrimary,
                        size: 15,
                      ),
                    ),
                  ),
                  if (reminder.done)
                    ProtoBadge('Done', tone: ProtoBadgeTone.good),
                ],
              ),
              if (reminder.note != null) ...[
                const SizedBox(height: 2),
                Text(
                  reminder.note!,
                  style: context.type.caption(tokens.textSecondaryStrong),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                '· $dateLabel',
                style: context.type.caption(tokens.textSecondaryStrong),
              ),
            ],
          ),
        ),
        const SizedBox(width: ElaraSpacing.xs),
        ElaraPressable(
          onTap: () => CareReminderEditor.show(
            context,
            initialDate: reminder.date,
            existing: reminder,
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: ElaraSpacing.xs),
            child: Icon(
              ElaraIcons.disclosure,
              size: 18,
              color: tokens.textSecondaryStrong,
            ),
          ),
        ),
      ],
    );
  }
}
