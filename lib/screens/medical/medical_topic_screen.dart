import 'package:material_ui/material_ui.dart';
import '../../data/medical_content.dart';
import '../../theme/elara_theme.dart';
import '../../utils/open_link.dart';
import '../../widgets/primitives.dart';
import '../../widgets/icons.dart';
import '../../widgets/elara_route.dart';

class MedicalTopicScreen extends StatelessWidget {
  const MedicalTopicScreen({super.key, required this.topic});
  final MedicalTopic topic;

  static Route<void> route(BuildContext context, MedicalTopic topic) =>
      elaraRoute<void>(
        context,
        MedicalTopicScreen(topic: topic),
        name: 'medical/${topic.id}',
      );
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Scaffold(
      appBar: AppBar(title: Text(topic.title, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: ElaraSpacing.readableWidth,
            ),
            child: ListView(
              padding: ElaraSpacing.pageInsets(context),
              children: [
                Text(
                  medicalDisclaimer,
                  style: type.caption(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.lg),
                if (topic.urgentNote != null) ...[
                  _UrgentBlock(text: topic.urgentNote!),
                  const SizedBox(height: ElaraSpacing.lg),
                ],
                for (final section in topic.sections) ...[
                  ElaraOverline(section.heading),
                  const SizedBox(height: ElaraSpacing.xs),
                  for (final paragraph in section.paragraphs) ...[
                    Text(paragraph, style: type.body(tokens.textPrimary)),
                    const SizedBox(height: ElaraSpacing.sm),
                  ],
                  if (section.bullets.isNotEmpty)
                    for (final bullet in section.bullets)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: ElaraSpacing.xxs,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '•  ',
                              style: type.body(tokens.textSecondaryStrong),
                            ),
                            Expanded(
                              child: Text(
                                bullet,
                                style: type.body(tokens.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                  const SizedBox(height: ElaraSpacing.lg),
                ],

                ElaraOverline(
                  'When to see a clinician',
                  color: tokens.dangerText,
                ),
                const SizedBox(height: ElaraSpacing.xs),
                for (final flag in topic.whenToSeekHelp)
                  Padding(
                    padding: const EdgeInsets.only(bottom: ElaraSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: tokens.dangerText,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: ElaraSpacing.sm),
                        Expanded(
                          child: Text(
                            flag,
                            style: type.body(tokens.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: ElaraSpacing.lg),
                const Hairline(margin: 0),
                const SizedBox(height: ElaraSpacing.lg),
                ElaraOverline('Sources'),
                const SizedBox(height: ElaraSpacing.xs),
                Text(
                  'Checked $medicalSourcesChecked. Tap a reference to copy its '
                  'address.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.sm),
                for (final source in topic.sources) _SourceRow(source: source),
                const SizedBox(height: ElaraSpacing.lg),
                Text(
                  'This page is general education and is not reviewed against '
                  'her own history. If something here worries you, or does not '
                  'match what she has told you, ask a clinician rather than '
                  'relying on the app.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
                const SizedBox(height: ElaraSpacing.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UrgentBlock extends StatelessWidget {
  const _UrgentBlock({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Container(
      padding: const EdgeInsets.all(ElaraSpacing.md),
      decoration: BoxDecoration(
        color: tokens.bgCard,
        borderRadius: BorderRadius.circular(ElaraRadii.card),
        border: Border.all(color: tokens.dangerText.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(ElaraIcons.warning, size: 18, color: tokens.dangerText),
          const SizedBox(width: ElaraSpacing.sm),
          Expanded(child: Text(text, style: type.body(tokens.textPrimary))),
        ],
      ),
    );
  }
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.source});
  final MedicalSource source;

  static String _site(String url) {
    final host = Uri.tryParse(url)?.host ?? '';
    return host.startsWith('www.') ? host.substring(4) : host;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return InkWell(
      borderRadius: BorderRadius.circular(ElaraRadii.chip),
      onTap: () => openLink(context, source.url),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    source.label,
                    style: type.label(tokens.textSecondaryStrong),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Opens ${_site(source.url)}',
                    style: type.bodyStrong(tokens.accentText, size: 13),
                  ),
                ],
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
    );
  }
}
