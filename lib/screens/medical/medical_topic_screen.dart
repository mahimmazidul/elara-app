import 'package:material_ui/material_ui.dart';
import '../../data/medical_content.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../utils/open_link.dart';
import '../../widgets/back_button.dart';
import '../../widgets/edge_back_gesture.dart';
import '../../widgets/primitives.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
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
    return ElaraEdgeBackGesture(
      child: Scaffold(
        backgroundColor: tokens.bgPrimary,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(parent: ElaraMotion.scroll),
            padding: ElaraSpacing.pageInsets(context, underStatusBar: false),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              ElaraRise(
                child: ProtoSectionHeader(
                  leading: const ElaraBackButton(size: 40),
                  title: topic.title,
                  subtitle: topic.summary,
                ),
              ),
              ElaraRise(
                child: ProtoCard(
                  tone: ProtoCardTone.flat,
                  child: Row(
                    children: [
                      Icon(
                        ElaraIcons.info,
                        size: 18,
                        color: tokens.textSecondaryStrong,
                      ),
                      const SizedBox(width: ElaraSpacing.sm),
                      Expanded(
                        child: Text(
                          medicalDisclaimer,
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ElaraSpacing.lg),
              if (topic.urgentNote != null) ...[
                ElaraRise(child: _UrgentBlock(text: topic.urgentNote!)),
                const SizedBox(height: ElaraSpacing.lg),
              ],
              for (final section in topic.sections) ...[
                ElaraRise(
                  child: ProtoCard(
                    tone: ProtoCardTone.raised,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              ElaraIcons.care,
                              size: 17,
                              color: tokens.phaseText('follicular'),
                            ),
                            const SizedBox(width: ElaraSpacing.sm),
                            Expanded(
                              child: Text(
                                section.heading,
                                style: type.bodyStrong(
                                  tokens.textPrimary,
                                  size: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: ElaraSpacing.sm),
                        for (final paragraph in section.paragraphs) ...[
                          Text(
                            paragraph,
                            style: type.body(tokens.textPrimary),
                          ),
                          const SizedBox(height: ElaraSpacing.sm),
                        ],
                        if (section.bullets.isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final bullet in section.bullets)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: ElaraSpacing.xxs,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '\u2022  ',
                                        style: type.body(
                                          tokens.textSecondaryStrong,
                                        ),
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
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: ElaraSpacing.lg),
              ],

              ElaraRise(
                child: ProtoCard(
                  tone: ProtoCardTone.sunken,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            ElaraIcons.warning,
                            size: 17,
                            color: tokens.dangerText,
                          ),
                          const SizedBox(width: ElaraSpacing.sm),
                          Expanded(
                            child: Text(
                              'When to see a clinician',
                              style: type.bodyStrong(
                                tokens.dangerText,
                                size: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: ElaraSpacing.sm),
                      for (final flag in topic.whenToSeekHelp)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: ElaraSpacing.xs,
                          ),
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: ElaraSpacing.lg),

              ElaraRise(
                child: ProtoGroup(
                  label: 'Sources',
                  children: [
                    Text(
                      'Checked $medicalSourcesChecked. Tap a reference to copy '
                      'its address.',
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                    const SizedBox(height: ElaraSpacing.sm),
                    for (final source in topic.sources)
                      _SourceRow(source: source),
                  ],
                ),
              ),
              const SizedBox(height: ElaraSpacing.lg),
              ElaraRise(
                child: Text(
                  'This page is general education and is not reviewed against '
                  'her own history. If something here worries you, or does not '
                  'match what she has told you, ask a clinician rather than '
                  'relying on the app.',
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ),
              const SizedBox(height: ElaraSpacing.xxl),
            ],
            ),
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
    return ProtoCard(
      tone: ProtoCardTone.flat,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: tokens.dangerText.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              ElaraIcons.warning,
              size: 18,
              color: tokens.dangerText,
            ),
          ),
          const SizedBox(width: ElaraSpacing.md),
          Expanded(
            child: Text(text, style: type.body(tokens.textPrimary)),
          ),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: tokens.divider.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            ElaraIcons.medical,
            size: 15,
            color: tokens.textSecondaryStrong,
          ),
        ),
        const SizedBox(width: ElaraSpacing.md),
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
        const SizedBox(width: ElaraSpacing.xs),
        ElaraPressable(
          onTap: () => openLink(context, source.url),
          child: Padding(
            padding: const EdgeInsets.only(left: ElaraSpacing.xs),
            child: Icon(
              ElaraIcons.disclosure,
              size: 16,
              color: tokens.textSecondaryStrong,
            ),
          ),
        ),
      ],
    );
  }
}
