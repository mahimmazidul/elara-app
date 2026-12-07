import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/models/preference.dart';
import '../../providers/preferences_provider.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/elara_screen.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../../widgets/elara_route.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  static Route<void> route(BuildContext context) =>
      elaraRoute<void>(context, const PreferencesScreen(), name: 'preferences');
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<PreferencesProvider>();
    return ElaraScreen(
      back: true,
      title: 'Preferences',
      subtitle:
          'Two lists. What she has told you carries more weight than what '
          'you have noticed, and Today says which it used.',
      children: [
        _Section(
          icon: ElaraIcons.talk,
          headline: 'What she has said',
          body: 'She fills this in herself, if she wants to. Each answer can '
              'be kept private. Everything is stored on this phone, and '
              'whoever holds it can open this screen.',
          rows: prefs.herAnswers,
          herPerspective: true,
          addLabel: 'Add an answer she gave',
          onAdd: () =>
              _openEditor(context, source: PreferenceSource.herAnswer),
        ),
        const SizedBox(height: ElaraSpacing.xxl),
        _Section(
          icon: ElaraIcons.observation,
          headline: 'What you have noticed',
          body: 'Your own notes. They are treated as observations, not facts, '
              'and they rank below anything she has said.',
          rows: prefs.observations,
          herPerspective: false,
          addLabel: 'Add something you noticed',
          onAdd: () =>
              _openEditor(context, source: PreferenceSource.partnerObservation),
        ),
      ],
    );
  }

  static Future<void> _openEditor(
    BuildContext context, {
    required PreferenceSource source,
    Preference? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PreferenceEditor(source: source, existing: existing),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.headline,
    required this.body,
    required this.rows,
    required this.herPerspective,
    required this.addLabel,
    required this.onAdd,
  });
  final IconData icon;
  final String headline;
  final String body;
  final List<Preference> rows;
  final bool herPerspective;
  final String addLabel;
  final VoidCallback onAdd;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: tokens.textPrimary),
            const SizedBox(width: ElaraSpacing.sm),
            Expanded(
              // The prototype's section headline is `display` serif at 22px,
              // and it wraps rather than truncating.
              child: Text(
                headline,
                style: type.displayHeading(tokens.textPrimary, size: 22),
              ),
            ),
          ],
        ),
        const SizedBox(height: ElaraSpacing.sm),
        Text(body, style: type.body(tokens.textSecondaryStrong, size: 14.5)),
        const SizedBox(height: ElaraSpacing.md),
        ElaraGlassGroup(
          children: [
            for (final preference in rows) ...[
              _PreferenceRow(
                preference: preference,
                herPerspective: herPerspective,
              ),
              const Hairline(margin: 0),
            ],
            ElaraListRow(
              title: addLabel,
              icon: ElaraIcons.plus,
              onTap: onAdd,
            ),
          ],
        ),
      ],
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.preference,
    required this.herPerspective,
  });
  final Preference preference;
  final bool herPerspective;
  @override
  Widget build(BuildContext context) {
    final subtitle = preference.isHerOwn
        ? '${preference.category.label} · '
            '${preference.shared ? 'Shared with you' : 'Kept private'}'
        : '${preference.category.label} · '
            '${preference.status == PreferenceStatus.confirmed
                ? 'She confirmed'
                : 'Unconfirmed'}';
    return ElaraListRow(
      title: preference.value,
      subtitle: subtitle,
      icon: herPerspective ? ElaraIcons.confirmed : ElaraIcons.observation,
      onTap: () => PreferencesScreen._openEditor(
        context,
        source: preference.source,
        existing: preference,
      ),
    );
  }
}

class _PreferenceEditor extends StatefulWidget {
  const _PreferenceEditor({required this.source, this.existing});
  final PreferenceSource source;
  final Preference? existing;
  @override
  State<_PreferenceEditor> createState() => _PreferenceEditorState();
}

class _PreferenceEditorState extends State<_PreferenceEditor> {
  late final TextEditingController _controller;
  late PreferenceCategory _category;
  late bool _shared;
  late bool _confirmed;
  String? _error;
  bool get _isHerAnswer => widget.source == PreferenceSource.herAnswer;
  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _controller = TextEditingController(text: existing?.value ?? '');
    _category = existing?.category ?? PreferenceCategory.food;
    _shared = existing?.shared ?? true;
    _confirmed = existing?.status == PreferenceStatus.confirmed;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final prefs = context.read<PreferencesProvider>();
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Write something first.');
      return;
    }
    final existing = widget.existing;
    final ok = existing != null
        ? await prefs.update(
            existing.copyWith(
              category: _category,
              value: text,
              shared: _isHerAnswer ? _shared : existing.shared,
              status: _isHerAnswer
                  ? existing.status
                  : (_confirmed
                        ? PreferenceStatus.confirmed
                        : PreferenceStatus.unconfirmed),
            ),
          )
        : _isHerAnswer
        ? await prefs.addHerAnswer(
            category: _category,
            value: text,
            share: _shared,
          )
        : await prefs.addObservation(
            category: _category,
            value: text,
            confirmedByHer: _confirmed,
          );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _error = prefs.lastError ?? 'Could not save that.');
    }
  }

  Future<void> _delete() async {
    final existing = widget.existing;
    if (existing == null) return;
    final prefs = context.read<PreferencesProvider>();
    await prefs.delete(existing.id!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final editing = widget.existing != null;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            ElaraSpacing.lg,
            0,
            ElaraSpacing.lg,
            ElaraSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                editing
                    ? 'Edit'
                    : _isHerAnswer
                    ? 'An answer she gave'
                    : 'Something you noticed',
                style: type.title(tokens.textPrimary, size: 20),
              ),
              const SizedBox(height: ElaraSpacing.xs),
              Text(
                _isHerAnswer
                    ? 'Only write what she actually said. You can mark it '
                        'private if she does not want it used.'
                    : 'Phrase it as something you observed. Whether it is '
                        'true is for her to say.',
                style: type.caption(tokens.textSecondaryStrong),
              ),
              const SizedBox(height: ElaraSpacing.lg),
              Text('About', style: type.label(tokens.textSecondaryStrong)),
              const SizedBox(height: ElaraSpacing.sm),
              Wrap(
                spacing: ElaraSpacing.sm,
                runSpacing: ElaraSpacing.sm,
                children: [
                  for (final category in PreferenceCategory.values)
                    ChoiceChip(
                      label: Text(category.label),
                      selected: _category == category,
                      onSelected: (_) => setState(() => _category = category),
                    ),
                ],
              ),
              const SizedBox(height: ElaraSpacing.lg),
              Text(
                'In their own words',
                style: type.label(tokens.textSecondaryStrong),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              TextField(
                controller: _controller,
                autofocus: !editing,
                textCapitalization: TextCapitalization.sentences,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: 'What it is',
                  hintText: _hintFor(_category),
                  errorText: _error,
                ),
              ),
              const SizedBox(height: ElaraSpacing.lg),
              Container(
                padding: const EdgeInsets.all(ElaraSpacing.md),
                decoration: BoxDecoration(
                  color: tokens.bgCard,
                  borderRadius: BorderRadius.circular(ElaraRadii.card - 6),
                  border: Border.all(color: tokens.divider),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isHerAnswer
                                ? 'Happy to shape suggestions'
                                : 'She has confirmed this',
                            style: type.bodyStrong(tokens.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _isHerAnswer
                                ? 'Off keeps it here without using it on '
                                    'Today.'
                                : 'Only she can make it a fact.',
                            style: type.caption(
                                tokens.textSecondaryStrong, size: 13.5),
                          ),
                        ],
                      ),
                    ),
                    ProtoToggle(
                      checked: _isHerAnswer ? _shared : _confirmed,
                      onChanged: (value) => setState(() {
                        if (_isHerAnswer) {
                          _shared = value;
                        } else {
                          _confirmed = value;
                        }
                      }),
                      label: _isHerAnswer ? 'Share' : 'Confirmed',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: ElaraSpacing.lg),
              Row(
                children: [
                  if (editing) ...[
                    ProtoButton(
                      onPressed: _delete,
                      variant: ProtoButtonVariant.danger,
                      child: const Text('Remove'),
                    ),
                    const SizedBox(width: ElaraSpacing.sm),
                  ],
                  Expanded(
                    child: ProtoButton(
                      onPressed: _save,
                      variant: ProtoButtonVariant.phase,
                      full: true,
                      child: Text(editing ? 'Save' : 'Add'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _hintFor(PreferenceCategory category) {
    switch (category) {
      case PreferenceCategory.food:
        return 'Khichuri, warm, no chilli';
      case PreferenceCategory.activity:
        return 'Long walks in the evening';
      case PreferenceCategory.comfort:
        return 'Hot water bottle, the grey blanket';
      case PreferenceCategory.gesture:
        return 'A note left on the table';
      case PreferenceCategory.avoid:
        return 'Being asked to decide when tired';
      case PreferenceCategory.dateIdea:
        return 'Small cafés instead of big dinners';
      case PreferenceCategory.note:
        return 'Anything else worth remembering';
    }
  }
}
