import 'package:material_ui/material_ui.dart';
import '../../utils/voice.dart';
import '../../widgets/date_sheet.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../data/models/care_reminder.dart';
import '../../providers/reminders_provider.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/prototype_ui.dart';

class CareReminderEditor extends StatefulWidget {
  const CareReminderEditor({
    super.key,
    required this.initialDate,
    this.existing,
  });
  final DateTime initialDate;
  final CareReminder? existing;
  static Future<void> show(
    BuildContext context, {
    required DateTime initialDate,
    CareReminder? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          CareReminderEditor(initialDate: initialDate, existing: existing),
    );
  }

  @override
  State<CareReminderEditor> createState() => _CareReminderEditorState();
}

class _CareReminderEditorState extends State<CareReminderEditor> {
  // Not const: one of the four ideas is different in the other release, and a
  // const list could not read the voice. The rest of the list is the same
  // because all four are things to *do*, and doing them is useful either way.
  static List<String> get _suggestions => [
    'Restock supplies',
    Voice.current.reminderSuggestionDinner,
    'A quiet evening at home',
    'Ask how the day went',
  ];
  late DateTime _date;
  late final TextEditingController _title;
  late final TextEditingController _note;
  late bool _done;
  String? _error;
  bool get _editing => widget.existing != null;
  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _date = dateOnly(existing?.date ?? widget.initialDate);
    _title = TextEditingController(text: existing?.title ?? '');
    _note = TextEditingController(text: existing?.note ?? '');
    _done = existing?.done ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    // A reminder may be up to a year ahead, so this is the one picker whose
    // ceiling is in the future.
    final today = dateOnly(DateTime.now());
    final picked = await showElaraDateSheet(
      context,
      initial: _date,
      latest: today.add(const Duration(days: 365)),
      earliest: today.subtract(const Duration(days: 60)),
      // Same sheet, different question: this is not a period start.
      helpText: 'Which day?',
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  Future<void> _save() async {
    final reminders = context.read<RemindersProvider>();
    final existing = widget.existing;
    final ok = existing == null
        ? await reminders.add(date: _date, title: _title.text, note: _note.text)
        : await reminders.update(
            existing.copyWith(
              date: _date,
              title: _title.text,
              note: _note.text.trim().isEmpty ? null : _note.text,
              done: _done,
              clearNote: _note.text.trim().isEmpty,
            ),
          );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = reminders.lastError ?? 'Could not save that.');
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing?.id == null) return;
    await context.read<RemindersProvider>().delete(existing!.id!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Container(
          decoration: BoxDecoration(
            // Themed, not hardcoded cream. See log_sheet.dart.
            color: tokens.bgCard,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(34),
            ),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              ElaraSpacing.xl,
              ElaraSpacing.lg,
              ElaraSpacing.xl,
              ElaraSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _editing ? 'Edit this plan' : 'Plan something',
                  style: type.displayHeading(tokens.textPrimary),
                ),
                const SizedBox(height: ElaraSpacing.xxs),
                Text(
                  'A note for one day. Elara will not send this anywhere or '
                  'draw any conclusion from it.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.lg),

                ProtoField(
                  label: 'Which day',
                  children: ElaraPressable(
                    onTap: _pickDate,
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: tokens.bgCard,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: tokens.divider.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ElaraIcons.calendar,
                            size: 18,
                            color: tokens.textSecondaryStrong,
                          ),
                          const SizedBox(width: ElaraSpacing.sm),
                          Expanded(
                            child: Text(
                              _formatDate(_date),
                              style: type.bodyStrong(tokens.textPrimary, size: 15),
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
                ),
                const SizedBox(height: ElaraSpacing.lg),

                TextField(
                  controller: _title,
                  autofocus: !_editing,
                  maxLength: 80,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'What to remember',
                    hintText: 'Restock supplies',
                    errorText: _error,
                    border: InputBorder.none,
                  ),
                  style: type.body(tokens.textPrimary),
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Wrap(
                  spacing: ElaraSpacing.sm,
                  runSpacing: ElaraSpacing.sm,
                  children: [
                    for (final suggestion in _suggestions)
                      ProtoChip(
                        label: suggestion,
                        onTap: () => setState(() {
                          _title.text = suggestion;
                          _title.selection = TextSelection.collapsed(
                            offset: suggestion.length,
                          );
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.lg),
                TextField(
                  controller: _note,
                  maxLength: 140,
                  maxLines: 2,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _save(),
                  decoration: const InputDecoration(
                    labelText: 'Any detail (optional)',
                    hintText: 'The one from the shop on the corner',
                    border: InputBorder.none,
                  ),
                  style: type.body(tokens.textPrimary),
                ),
                if (_editing) ...[
                  const SizedBox(height: ElaraSpacing.lg),
                  Row(
                    children: [
                      ProtoToggle(
                        checked: _done,
                        onChanged: (value) => setState(() => _done = value),
                        label: 'Already done',
                      ),
                      const SizedBox(width: ElaraSpacing.md),
                      Expanded(
                        child: Text(
                          'Kept on the day so it is clear it was handled.',
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: ElaraSpacing.lg),
                Row(
                  children: [
                    if (_editing) ...[
                      TextButton(
                        onPressed: _delete,
                        child: Text(
                          'Remove',
                          style: TextStyle(color: tokens.dangerText),
                        ),
                      ),
                      const SizedBox(width: ElaraSpacing.sm),
                    ],
                    Expanded(
                      child: ProtoButton(
                        icon: ElaraIcons.plus,
                        onPressed: _save,
                        full: true,
                        child: Text(_editing ? 'Save' : 'Add'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
  static String _formatDate(DateTime date) {
    final today = dateOnly(DateTime.now());
    if (date == today) return 'Today, ${date.day} ${_months[date.month - 1]}';
    if (date == addCalendarDays(today, 1)) {
      return 'Tomorrow, ${date.day} ${_months[date.month - 1]}';
    }
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }
}
