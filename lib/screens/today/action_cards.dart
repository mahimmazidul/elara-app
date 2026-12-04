import 'package:elara_core/elara_core.dart' as core;
import 'package:material_ui/material_ui.dart';
import '../../services/care_recommender.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/food_chip_row.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';
import 'care_suggestions.dart';

class ActionCards extends StatelessWidget {
  const ActionCards({
    super.key,
    required this.action,
    required this.phaseKey,
    this.general = const [],
    this.unavailableReason,
  });

  final core.ActionResult? action;
  final String phaseKey;

  final List<CareSuggestion> general;

  final String? unavailableReason;

  List<core.ActionCard> _extraCards(core.ActionResult result) {
    final foods = result.foodSuggestions.join(', ').toLowerCase();
    return result.cards.skip(1).where((card) {
      final body = card.body.toLowerCase().trim();
      final title = card.title.toLowerCase().trim();

      if (title == 'food idea') return false;
      if (body.isEmpty) return false;
      return !foods.contains(body);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final result = action;
    final accent = tokens.phaseText(phaseKey);

    return Container(
      padding: const EdgeInsets.only(top: ElaraSpacing.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ElaraIcons.care, size: ElaraIcons.size, color: accent),
              const SizedBox(width: ElaraSpacing.xs),
              Expanded(
                child: ElaraOverline('From the estimated phase', color: accent),
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.sm),
          if (result == null) ...[
            Text(
              unavailableReason ??
                  'Phase guidance appears once the current phase can be '
                      'estimated from recorded history.',
              style: type.body(tokens.textSecondaryStrong),
            ),
          ] else ...[
            Text(
              result.cards.isNotEmpty
                  ? result.cards.first.title
                  : 'Ask how today actually feels before planning around it.',
              style: type.subtitle(tokens.textPrimary, size: 16),
            ),
            if (result.cards.isNotEmpty) ...[
              const SizedBox(height: ElaraSpacing.xs),
              Text(
                result.cards.first.body,
                style: type.body(tokens.textSecondaryStrong),
              ),
            ],

            ..._extraCards(result).map(
              (card) => Padding(
                padding: const EdgeInsets.only(top: ElaraSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(card.title, style: type.label(tokens.textPrimary)),
                    const SizedBox(height: ElaraSpacing.xxs),
                    Text(
                      card.body,
                      style: type.body(tokens.textSecondaryStrong),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: ElaraSpacing.lg),

            GeneralGuidanceList(items: general, phaseKey: phaseKey),
            if (general.isNotEmpty) const SizedBox(height: ElaraSpacing.lg),

            FoodChipRow(foods: result.foodSuggestions, phaseKey: phaseKey),
            const SizedBox(height: ElaraSpacing.sm),
            Text(
              'Everyday food ideas to offer when she feels like having them.',
              style: type.caption(tokens.textSecondaryStrong),
            ),
          ],
          const SizedBox(height: ElaraSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  ElaraIcons.observation,
                  size: 14,
                  color: tokens.textSecondaryStrong,
                ),
              ),
              const SizedBox(width: ElaraSpacing.xs),
              Expanded(
                child: Text(
                  'A suggestion, not a forecast. Her own words always matter '
                  'more than the calendar.',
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
