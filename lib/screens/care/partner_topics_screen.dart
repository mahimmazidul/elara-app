import 'package:material_ui/material_ui.dart';
import '../../data/partner_topics.dart';
import '../../theme/elara_theme.dart';
import '../../utils/voice.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import '../../widgets/sub_page.dart';

/// Everything a partner needs that is not a phase of the cycle.
///
/// Reached from the "Ways to help" `See all` sheet and from the Today page's
/// "More for you" card. The phase guide stays what it was - "what is happening
/// this week" - and this is the reference shelf beside it.
class PartnerTopicsScreen extends StatelessWidget {
  const PartnerTopicsScreen({super.key, this.initialKey});

  /// Which topic to open on, if the caller knows. The page always shows all of
  /// them; this only decides the scroll position and the order.
  final String? initialKey;

  static Route<void> route(BuildContext context, {String? initialKey}) {
    return MaterialPageRoute<void>(
      builder: (_) => PartnerTopicsScreen(initialKey: initialKey),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    // The topic the user came for comes first, then the rest in their own
    // order. No content changes - only where the eye lands.
    final ordered = <PartnerTopic>[
      if (initialKey != null && partnerTopicFor(initialKey!) != null)
        partnerTopicFor(initialKey!)!,
      ...partnerTopics.where((topic) => topic.key != initialKey),
    ];

    final audienceNote = Voice.current.guideAudienceNote;
    return ElaraSubPage(
      title: 'More for you',
      children: [
        if (audienceNote != null) ...[
          Text(audienceNote!, style: type.body(tokens.textSecondaryStrong)),
          const SizedBox(height: ElaraSpacing.lg),
        ],
        Text(
          'Advice that is not about one phase of the cycle: contraception, '
          'bathing while she is bleeding, a pregnancy loss, and the first weeks '
          'after a birth. Each card says where it comes from.',
          style: type.body(tokens.textSecondaryStrong),
        ),
        const SizedBox(height: ElaraSpacing.lg),

        // The 200-women survey. Its own block, because it is the only thing here
        // that is about behaviour rather than medicine, and it should not be
        // read as though it were a guideline.
        _SurveyCard(
          title: 'Two rules that always apply',
          points: partnerGroundRules,
          source: partnerModesSource,
        ),
        const SizedBox(height: ElaraSpacing.lg),
        _SurveyCard(
          title: 'Four kinds of day',
          points: partnerModes,
          source: partnerModesSource,
        ),

        for (final topic in ordered) ...[
          const SizedBox(height: ElaraSpacing.xl),
          _TopicCard(topic: topic),
        ],
        const SizedBox(height: ElaraSpacing.lg),
        Text(
          'Nothing here overrides her own answer, and none of it is a diagnosis. '
          'Symptoms that are severe, new, or that she cannot live around are a '
          'reason to see a clinician.',
          style: type.caption(tokens.textSecondaryStrong),
        ),
      ],
    );
  }
}

class _SurveyCard extends StatelessWidget {
  const _SurveyCard({
    required this.title,
    required this.points,
    required this.source,
  });

  final String title;
  final List<PartnerPoint> points;
  final String source;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return ProtoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: type.display(tokens.textPrimary, size: 20)),
          const SizedBox(height: ElaraSpacing.sm),
          for (final point in points) ...[
            Text(
              point.title,
              style: type.subtitle(tokens.textPrimary, size: 15),
            ),
            const SizedBox(height: 2),
            Text(point.body, style: type.body(tokens.textSecondaryStrong)),
            if (point != points.last) const SizedBox(height: ElaraSpacing.md),
          ],
          const SizedBox(height: ElaraSpacing.md),
          const Hairline(margin: 0),
          const SizedBox(height: ElaraSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                ElaraIcons.notes,
                size: 14,
                color: tokens.textSecondaryStrong,
              ),
              const SizedBox(width: ElaraSpacing.xs),
              Expanded(
                child: Text(
                  source,
                  style: type.caption(tokens.textSecondaryStrong),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({required this.topic});
  final PartnerTopic topic;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ElaraOverline(topic.tag),
        const SizedBox(height: ElaraSpacing.xs),
        Text(topic.title, style: type.display(tokens.textPrimary, size: 22)),
        const SizedBox(height: ElaraSpacing.xs),
        // No clamp: the summary is where the point of the card is made, and an
        // ellipsis on it would be the same "not readable fully" report again.
        Text(topic.summary, style: type.body(tokens.textSecondaryStrong)),
        const SizedBox(height: ElaraSpacing.md),
        ProtoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ElaraOverline('What helps'),
              const SizedBox(height: ElaraSpacing.sm),
              for (final point in topic.doThis) ...[
                _Point(
                  point: point,
                  icon: ElaraIcons.confirmed,
                  tint: tokens.accentText,
                ),
                if (point != topic.doThis.last)
                  const SizedBox(height: ElaraSpacing.md),
              ],
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.md),
        ProtoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ElaraOverline('What makes it worse'),
              const SizedBox(height: ElaraSpacing.sm),
              for (final point in topic.avoid) ...[
                _Point(
                  point: point,
                  icon: ElaraIcons.close,
                  tint: tokens.dangerText,
                ),
                if (point != topic.avoid.last)
                  const SizedBox(height: ElaraSpacing.md),
              ],
            ],
          ),
        ),
        const SizedBox(height: ElaraSpacing.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ElaraIcons.notes, size: 14, color: tokens.textSecondaryStrong),
            const SizedBox(width: ElaraSpacing.xs),
            Expanded(
              child: Text(
                topic.source,
                style: type.caption(tokens.textSecondaryStrong),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.point, required this.icon, required this.tint});
  final PartnerPoint point;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nudged onto the first line rather than centred against the paragraph:
        // a centred tick beside four lines of text wanders.
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(icon, size: 16, color: tint),
        ),
        const SizedBox(width: ElaraSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                point.title,
                style: type.subtitle(tokens.textPrimary, size: 15),
              ),
              const SizedBox(height: 2),
              Text(point.body, style: type.body(tokens.textSecondaryStrong)),
            ],
          ),
        ),
      ],
    );
  }
}
