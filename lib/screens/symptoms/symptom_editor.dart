import 'package:material_ui/material_ui.dart';
import '../../widgets/date_sheet.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../data/models/symptom.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import '../../widgets/prototype_ui.dart';

IconData iconForSymptom(SymptomKind kind) {
  switch (kind) {
    case SymptomKind.cramps:
      return ElaraIcons.pain;
    case SymptomKind.headache:
      return ElaraIcons.mood;
    case SymptomKind.fatigue:
      return ElaraIcons.energy;
    case SymptomKind.bloating:
      return ElaraIcons.other;
    case SymptomKind.nausea:
      return ElaraIcons.symptomGeneral;
    case SymptomKind.breastTenderness:
      return ElaraIcons.sleep;
    case SymptomKind.moodChange:
      return ElaraIcons.cloud;
    case SymptomKind.bleeding:
      return ElaraIcons.water;
  }
}

class SymptomEditor extends StatefulWidget {
  const SymptomEditor({
    super.key,
    this.existing,
    this.initialDate,
    this.initialKind,
  });

  final Symptom? existing;
  final DateTime? initialDate;
  final SymptomKind? initialKind;
  static Future<void> show(
    BuildContext context, {
    Symptom? existing,
    DateTime? initialDate,
    SymptomKind? initialKind,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SymptomEditor(
        existing: existing,
        initialDate: initialDate,
        initialKind: initialKind,
      ),
    );
  }

  @override
  State<SymptomEditor> createState() => _SymptomEditorState();
}

class _SymptomEditorState extends State<SymptomEditor> {
  late DateTime _date;
  late SymptomKind _kind;
  late int _severity;
  late final TextEditingController _note;
  String? _error;
  bool get _editing => widget.existing != null;
  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _date = existing?.date ?? dateOnly(widget.initialDate ?? DateTime.now());
    _kind = existing?.kind ?? widget.initialKind ?? SymptomKind.cramps;
    _severity = existing?.severity ?? 2;
    _note = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showElaraDateSheet(
      context,
      initial: _date,
      latest: today,
      earliest: today.subtract(const Duration(days: 365)),
      // Same sheet, different question: this is not a period start.
      helpText: 'Which day?',
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  Future<void> _save() async {
    final symptoms = context.read<SymptomsProvider>();
    final ok = await symptoms.log(
      date: _date,
      kind: _kind,
      severity: _severity,
      note: _note.text,
      replacing: widget.existing,
    );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = symptoms.lastError ?? 'Could not save that.');
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing?.id == null) return;
    final symptoms = context.read<SymptomsProvider>();
    await symptoms.delete(existing!.id!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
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
                  _editing ? 'Edit this record' : 'Record a symptom',
                  style: type.displayHeading(tokens.textPrimary),
                ),
                const SizedBox(height: ElaraSpacing.xxs),
                Text(
                  'Optional. A note of what she reported, kept as what was '
                  'said \u2014 not as an assessment. Elara won\u2019t guess at a '
                  'cause.',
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

                ElaraOverline('What'),
                const SizedBox(height: ElaraSpacing.sm),
                Wrap(
                  spacing: ElaraSpacing.sm,
                  runSpacing: ElaraSpacing.sm,
                  children: [
                    for (final kind in SymptomKind.values)
                      ProtoChip(
                        label: kind.label,
                        icon: iconForSymptom(kind),
                        selected: _kind == kind,
                        onTap: () => setState(() => _kind = kind),
                      ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.lg),
                ElaraOverline(_kind.isFlow ? 'How heavy' : 'How bad'),
                const SizedBox(height: ElaraSpacing.sm),
                Wrap(
                  spacing: ElaraSpacing.sm,
                  children: [
                    for (final (value, label) in [
                      (1, _kind.scaleLow),
                      (2, _kind.scaleMid),
                      (3, _kind.scaleHigh),
                    ])
                      ProtoChip(
                        label: label,
                        selected: _severity == value,
                        onTap: () => setState(() => _severity = value),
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
                    labelText: 'A note (optional)',
                    hintText: 'Worse in the evening, helped by a hot pad',
                    border: InputBorder.none,
                  ),
                  style: type.body(tokens.textPrimary),
                ),
                if (_error != null) ...[
                  const SizedBox(height: ElaraSpacing.xs),
                  Text(
                    _error!,
                    style: type.caption(tokens.dangerText),
                  ),
                ],
                const SizedBox(height: ElaraSpacing.md),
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
                        icon: ElaraIcons.confirmed,
                        onPressed: _save,
                        full: true,
                        child: Text(_editing ? 'Save' : 'Record'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ElaraSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Not now'),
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
    if (date == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${date.day} ${_months[date.month - 1]}';
    }
    return '${date.day} ${_months[date.month - 1]} ${date.year}';
  }
}
