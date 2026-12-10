import 'dart:math';
import 'package:material_ui/material_ui.dart';
import '../../services/care_recommender.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';

class CareSuggestions extends StatelessWidget {
  const CareSuggestions({
    super.key,
    required this.suggestions,
    required this.phaseKey,
  });

  final List<CareSuggestion> suggestions;
  final String phaseKey;
  @override
  Widget build(BuildContext context) {
    final type = context.type;

    if (suggestions.isEmpty) {
      return Text(
        'Nothing she has told you yet. Add something in Preferences, or record '
        'a symptom, and these become specific to her.',
        style: type.caption(context.elara.textSecondaryStrong),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < suggestions.length; i++) ...[
          if (i > 0) const SizedBox(height: ElaraSpacing.md),
          CareCard(suggestion: suggestions[i], phaseKey: phaseKey),
        ],
      ],
    );
  }
}

class CareCard extends StatelessWidget {
  const CareCard({
    super.key,
    required this.suggestion,
    this.phaseKey = 'unknown',
  });
  final CareSuggestion suggestion;
  final String phaseKey;
  @override
  Widget build(BuildContext context) {
    final known = suggestion.basis.isKnown;

    final content = _CareCardContent(
      suggestion: suggestion,
      phaseKey: phaseKey,
    );
    if (known) {
      return ElaraGlass(child: content);
    }

    return DashedCard(child: content);
  }
}

class DashedCard extends StatelessWidget {
  const DashedCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    // No `ClipRRect`: the `_DashedFramePainter` already draws its own
    // rounded perimeter, and the content is padded well inside the radius,
    // so nothing overflows the corners. A `ClipRRect` would force a
    // saveLayer on every suggestion card in the Today scroll list.
    return Container(
      padding: ElaraSpacing.card,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DashedFramePainter(
                color: tokens.divider,
                radius: ElaraRadii.card,
              ),
              size: Size.infinite,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _DashedFramePainter extends CustomPainter {
  _DashedFramePainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  static const double _dashLength = 7;
  static const double _gapLength = 5;

  static const double _step = 0.75;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final inset = 0.75;
    final points = _perimeter(size, radius, inset);
    final dashSteps = (_dashLength / _step).ceil();
    final gapSteps = (_gapLength / _step).ceil();
    var i = 0;
    while (i < points.length - 1) {
      final end = (i + dashSteps).clamp(i + 1, points.length - 1);
      canvas.drawLine(points[i], points[end], paint);
      i = end + gapSteps;
    }
  }

  List<Offset> _perimeter(Size size, double radius, double inset) {
    final w = size.width - 2 * inset;
    final h = size.height - 2 * inset;
    final r = radius.clamp(0.0, min(w, h) / 2);
    final pts = <Offset>[];
    void line(Offset a, Offset b) {
      final dx = b.dx - a.dx;
      final dy = b.dy - a.dy;
      final length = sqrt(dx * dx + dy * dy);
      final steps = max(1, (length / _step).ceil());
      for (var i = 0; i <= steps; i++) {
        pts.add(Offset(a.dx + dx * i / steps, a.dy + dy * i / steps));
      }
    }

    void arc(Offset center, double start, double end) {
      const steps = 12;
      for (var i = 0; i <= steps; i++) {
        final angle = start + (end - start) * i / steps;
        pts.add(Offset(center.dx + r * cos(angle), center.dy + r * sin(angle)));
      }
    }

    final top = inset;
    final bottom = size.height - inset;
    final left = inset;
    final right = size.width - inset;
    line(Offset(left + r, top), Offset(right - r, top));
    arc(Offset(right - r, top + r), -pi / 2, 0);
    line(Offset(right, top + r), Offset(right, bottom - r));
    arc(Offset(right - r, bottom - r), 0, pi / 2);
    line(Offset(right - r, bottom), Offset(left + r, bottom));
    arc(Offset(left + r, bottom - r), pi / 2, pi);
    line(Offset(left, bottom - r), Offset(left, top + r));
    arc(Offset(left + r, top + r), pi, 3 * pi / 2);
    return pts;
  }

  @override
  bool shouldRepaint(covariant _DashedFramePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _CareCardContent extends StatelessWidget {
  const _CareCardContent({required this.suggestion, required this.phaseKey});
  final CareSuggestion suggestion;
  final String phaseKey;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final known = suggestion.basis.isKnown;
    final tint = tokens.phaseFill(phaseKey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: known
                    ? tint.withValues(alpha: 0.18)
                    : tokens.transparent,
                borderRadius: BorderRadius.circular(20),
                border: known
                    ? null
                    : Border.all(color: tokens.divider, width: 1),
              ),
              child: Icon(
                iconFor(suggestion.kind),
                size: 20,
                color: known
                    ? tokens.phaseText(phaseKey)
                    : tokens.textSecondaryStrong,
              ),
            ),
            if (suggestion.detail != null) ...[
              const SizedBox(width: ElaraSpacing.sm),
              Flexible(
                child: Text(
                  suggestion.detail!,
                  style: type.caption(tokens.textSecondaryStrong, size: 12),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: ElaraSpacing.md),
        Text(
          suggestion.title,
          style: type.subtitle(tokens.textPrimary, size: 16),
        ),
        const SizedBox(height: ElaraSpacing.xs),
        // No clamp.
        //
        // This list needed one when the column was three suggestions deep on a
        // phone; the row scrolls sideways now, and a card that is its own
        // screenful can afford the whole sentence. Every screenshot of a
        // paused or contraception-mode Today was ending its bodies in "…".
        Text(
          suggestion.body,
          style: type.caption(tokens.textSecondaryStrong, size: 13.5),
        ),
        const SizedBox(height: ElaraSpacing.sm),
        BasisLine(basis: suggestion.basis, phaseKey: phaseKey),
      ],
    );
  }
}

class GeneralGuidanceList extends StatelessWidget {
  const GeneralGuidanceList({
    super.key,
    required this.items,
    required this.phaseKey,
  });
  final List<CareSuggestion> items;
  final String phaseKey;
  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: ElaraSpacing.lg),
          _Secondary(
            suggestion: items[i],
            showSource: true,
            phaseKey: phaseKey,
          ),
        ],
      ],
    );
  }
}

class _Secondary extends StatelessWidget {
  const _Secondary({
    required this.suggestion,
    this.showSource = false,
    this.phaseKey = 'unknown',
  });
  final CareSuggestion suggestion;

  final bool showSource;

  final String phaseKey;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(
            showSource ? ElaraIcons.info : iconFor(suggestion.kind),
            size: ElaraIcons.size,
            color: tokens.textSecondaryStrong,
          ),
        ),
        const SizedBox(width: ElaraSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                suggestion.title,
                style: type.subtitle(tokens.textPrimary, size: 15),
              ),
              const SizedBox(height: ElaraSpacing.xs),
              Text(
                suggestion.body,
                style: type.caption(tokens.textSecondaryStrong, size: 13.5),
              ),
              const SizedBox(height: ElaraSpacing.sm),
              if (showSource && suggestion.source != null)
                Text(
                  suggestion.source!,
                  style: type.caption(tokens.textSecondaryStrong, size: 12),
                )
              else
                BasisLine(basis: suggestion.basis),
            ],
          ),
        ),
      ],
    );
  }
}

class BasisLine extends StatelessWidget {
  const BasisLine({super.key, required this.basis, this.phaseKey});
  final CareBasis basis;
  final String? phaseKey;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final colour = basis.isKnown
        ? (phaseKey == null
              ? tokens.textSecondaryStrong
              : tokens.phaseText(phaseKey!))
        : tokens.textSecondaryStrong;
    return BasisTag(
      label: basis.label,
      icon: basis.isKnown ? ElaraIcons.confirmed : ElaraIcons.observation,
      color: colour,
    );
  }
}

IconData iconFor(CareKind kind) {
  switch (kind) {
    case CareKind.food:
      return ElaraIcons.food;
    case CareKind.activity:
      return ElaraIcons.calendar;
    case CareKind.comfort:
      return ElaraIcons.care;
    case CareKind.gesture:
      return ElaraIcons.care;
    case CareKind.ask:
      return ElaraIcons.talk;
    case CareKind.avoid:
      return ElaraIcons.warning;
    case CareKind.prepare:
      return ElaraIcons.symptom;
    case CareKind.rest:
      return ElaraIcons.moon;
  }
}
