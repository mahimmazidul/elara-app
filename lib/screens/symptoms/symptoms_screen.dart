import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../data/date_keys.dart';
import '../../data/models/symptom.dart';
import '../../providers/symptoms_provider.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/back_button.dart';
import '../../widgets/edge_back_gesture.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import 'symptom_editor.dart';
import '../../widgets/elara_route.dart';

class SymptomsScreen extends StatelessWidget {
  const SymptomsScreen({super.key});

  static Route<void> route(BuildContext context) =>
      elaraRoute<void>(context, const SymptomsScreen(), name: 'symptoms');

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final symptoms = context.watch<SymptomsProvider>();

    final byDay = <DateTime, List<Symptom>>{};
    for (final symptom in symptoms.recent) {
      final day = dateOnly(symptom.date);
      byDay.putIfAbsent(day, () => []).add(symptom);
    }
    final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));

    return ElaraEdgeBackGesture(
      child: Scaffold(
        backgroundColor: tokens.bgPrimary,
      body: SafeArea(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ElaraSpacing.readableWidth),
          child: ListView(
            padding: ElaraSpacing.pageInsets(context, underStatusBar: false),
            children: [
              ElaraRise(
                child: ProtoSectionHeader(
                  leading: const ElaraBackButton(size: 40),
                  title: 'Symptoms',
                  subtitle:
                      'Anything she\u2019s mentioned, written down so it doesn\u2019t '
                      'get lost. Recording is optional, and a blank day is normal.',
                  action: 'Record',
                  onAction: () => SymptomEditor.show(context),
                ),
              ),

              const SizedBox(height: ElaraSpacing.lg),
              ElaraRise(
                child: ProtoCard(
                  tone: ProtoCardTone.flat,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            ElaraIcons.symptom,
                            size: 18,
                            color: tokens.textSecondaryStrong,
                          ),
                          const SizedBox(width: ElaraSpacing.sm),
                          Expanded(
                            child: Text(
                              symptoms.summary,
                              style: type.caption(tokens.textSecondaryStrong),
                            ),
                          ),
                          ProtoBadge(
                            '${byDay.length} ${byDay.length == 1 ? 'day' : 'days'}',
                            tone: ProtoBadgeTone.neutral,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: ElaraSpacing.xl),
              if (days.isEmpty)
                ElaraRise(
                  child: EmptyState(
                    icon: ElaraIcons.symptom,
                    title: 'Nothing recorded yet',
                    message:
                        'That\u2019s a perfectly ordinary state for this screen. '
                        'A day with nothing to note is a day that needs no note.',
                  ),
                )
              else
                for (final day in days) ...[
                  ElaraRise(
                    child: ProtoGroup(
                      label: _dayLabel(day),
                      children: [
                        for (final symptom in byDay[day]!)
                          _SymptomRow(symptom: symptom),
                      ],
                    ),
                  ),
                  const SizedBox(height: ElaraSpacing.lg),
                ],

              const SizedBox(height: ElaraSpacing.md),
              ElaraRise(
                child: Text(
                  'Elara does not diagnose anything from these notes, and never '
                  'guesses at a symptom from the estimated phase. Severe or '
                  'unusual pain, heavy bleeding, or a symptom that keeps coming '
                  'back is worth a clinician\u2019s opinion \u2014 not a note in an '
                  'app.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ),
              const SizedBox(height: ElaraSpacing.xl),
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
  static String _dayLabel(DateTime day) {
    final today = dateOnly(DateTime.now());
    if (day == today) return 'Today';
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return '${day.day} ${_months[day.month - 1]}';
  }
}

class _SymptomRow extends StatelessWidget {
  const _SymptomRow({required this.symptom});
  final Symptom symptom;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ElaraPressable(
      onTap: () => SymptomEditor.show(context, existing: symptom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tokens.divider.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              iconForSymptom(symptom.kind),
              size: 19,
              color: tokens.textSecondaryStrong,
            ),
          ),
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
                      symptom.kind.label,
                      style: type.subtitle(tokens.textPrimary, size: 15),
                    ),
                  ),
                  ProtoBadge(
                    symptom.severityLabel,
                    tone: symptom.severity == 3
                        ? ProtoBadgeTone.warn
                        : ProtoBadgeTone.neutral,
                  ),
                ],
              ),
              if (symptom.note != null) ...[
                const SizedBox(height: 2),
                Text(
                  symptom.note!,
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: ElaraSpacing.xs),
        Padding(
          padding: const EdgeInsets.only(left: ElaraSpacing.xs),
          child: Icon(
            ElaraIcons.disclosure,
            size: 18,
            color: tokens.textSecondaryStrong,
          ),
        ),
      ],
      ),
    );
  }
}
