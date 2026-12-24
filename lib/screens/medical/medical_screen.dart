import 'package:material_ui/material_ui.dart';
import '../../data/medical_content.dart';
import '../../theme/elara_motion.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/back_button.dart';
import '../../widgets/edge_back_gesture.dart';
import '../../widgets/icons.dart';
import '../../widgets/motion.dart';
import '../../widgets/primitives.dart';
import 'medical_topic_screen.dart';
import '../../widgets/elara_route.dart';

class MedicalScreen extends StatelessWidget {
  const MedicalScreen({super.key});

  static Route<void> route(BuildContext context) =>
      elaraRoute<void>(context, const MedicalScreen(), name: 'medical');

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
                    title: 'Health information',
                    subtitle:
                        'General, educational information \u2014 the same for '
                        'everyone who opens the app.',
                  ),
                ),
                ElaraRise(
                  child: ProtoCard(
                    tone: ProtoCardTone.flat,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                ElaraIcons.medical,
                                size: 18,
                                color: tokens.textSecondaryStrong,
                              ),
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
                        const SizedBox(height: ElaraSpacing.xs),
                        Text(
                          'Every topic below is written from the published '
                          'sources listed on it. The suggestions on Today are '
                          'different: those are based on what has been recorded '
                          'here and are labelled as estimates.',
                          style: type.caption(tokens.textSecondaryStrong),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: ElaraSpacing.xl),

                ElaraRise(
                  child: ProtoGroup(
                    label: 'Topics',
                    children: [
                      for (final topic in medicalTopics)
                        _TopicRow(topic: topic),
                    ],
                  ),
                ),
                const SizedBox(height: ElaraSpacing.xl),

                // The sources, in one place.
                //
                // The Today cards cite a leaf per card - "NHS", "Tommy's", "WHO" -
                // and until this list existed there was nowhere to read what those
                // were or when they were checked. It is also the honest answer to
                // "where does the advice come from": these twelve, nothing else.
                ElaraRise(
                  child: ProtoGroup(
                    label: 'Sources',
                    children: [
                      for (final source in elaraSources)
                        ElaraListRow(
                          title: source.name,
                          subtitle: source.usedFor,
                          icon: ElaraIcons.medical,
                          // ProtoGroup supplies the row's vertical geometry.
                          padding: EdgeInsets.zero,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: ElaraSpacing.lg),
                ElaraRise(
                  child: Text(
                    'Sources checked $medicalSourcesChecked. Elara is not a '
                    'medical device, has not been clinically reviewed, and does '
                    'not replace advice from a qualified clinician.',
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

class _TopicRow extends StatelessWidget {
  const _TopicRow({required this.topic});
  final MedicalTopic topic;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: tokens.divider.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            ElaraIcons.medical,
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
                topic.title,
                style: type.bodyStrong(tokens.textPrimary, size: 15),
              ),
              const SizedBox(height: 2),
              Text(
                topic.summary,
                style: type.caption(tokens.textSecondaryStrong),
              ),
            ],
          ),
        ),
        const SizedBox(width: ElaraSpacing.xs),
        ElaraPressable(
          onTap: () => Navigator.of(
            context,
          ).push(MedicalTopicScreen.route(context, topic)),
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
