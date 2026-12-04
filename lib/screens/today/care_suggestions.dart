import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../services/care_recommender.dart';
import '../../theme/elara_theme.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';

/// The care suggestions on Today.
///
/// Each suggestion is its own [CareCard], drawn in the app's solid/dashed
/// language: a suggestion grounded in something she said or reported is a
/// solid card, an estimate is a dashed one. The same two states are what the
/// calendar uses to tell a recorded day from an inferred one, so the reader
/// learns the language once and it means the same thing everywhere.
///
/// Every card also carries its [CareBasis] as a label with an icon, so the
/// user can always see whether they are acting on something she said or on
/// something the app inferred. That line is not decoration; it is the
/// difference between care and assumption.
class CareSuggestions extends StatelessWidget {
  const CareSuggestions({
    super.key,
    required this.suggestions,
    required this.phaseKey,
  });

  /// What the app knows about her: her answers, what she reported, what you
  /// noticed, the weather. In that order.
  final List<CareSuggestion> suggestions;

  final String phaseKey;

  @override
  Widget build(BuildContext context) {
    final type = context.type;

    // Nothing personal yet. The screen does not apologise for that here,
    // because the phase block below it is already filling the space with
    // something sourced; one line saying why is enough.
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

/// One care suggestion as a card.
///
/// The shape of the card is the message. A suggestion that rests on something
/// she said or reported is solid: a filled panel with a phase-tinted icon
/// chip, because it is grounded in her. A suggestion that is an estimate is
/// dashed: no fill, a dashed outline, a plain icon ring, because it is the
/// app's inference and should read as one. The title, the body and the basis
/// label are the same in both; only the frame changes.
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
    final tokens = context.elara;
    final known = suggestion.basis.isKnown;

    // The inner content is built once and framed differently, so the two card
    // states cannot drift in what they say, only in how they are drawn.
    final content = _CareCardContent(
      suggestion: suggestion,
      phaseKey: phaseKey,
    );

    if (known) {
      // Solid: the filled card tone the app already uses for its panels.
      return ElaraGlass(child: content);
    }

    // Dashed: a transparent card whose only separation is a dashed outline.
    // No fill, no shadow - a dashed box with a fill would read as a solid card
    // that had not finished rendering. The dash is drawn by hand: this
    // toolchain's [BorderStyle] only knows solid and none, so a dashed border
    // is a painted rounded rect, not a decoration.
    return DashedCard(child: content);
  }
}

/// A card framed by a hand-painted dashed outline.
///
/// Flutter cannot draw a dashed border from a [BoxDecoration], so the frame is
/// a [CustomPainter] drawn behind the content and clipped to the card's own
/// rounded rectangle. The dash pattern is short and even, so the outline reads
/// as "this is an estimate" at a glance rather than as a broken solid line.
class DashedCard extends StatelessWidget {
  const DashedCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;

    return ClipRRect(
      borderRadius: BorderRadius.circular(ElaraRadii.card),
      child: Container(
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
      ),
    );
  }
}

/// Draws the dashed rounded-rectangle outline of a [DashedCard].
///
/// This toolchain's `dart:ui` has no dashed-stroke effect, so the dashes are
/// drawn as individual short segments: the rounded rect's perimeter is sampled
/// at a fine step, and the samples are walked in dash/gap runs, each dash
/// drawn as one line with a round cap. The geometry is computed here rather
/// than read off a path metric, because the metric API's point sampler is not
/// available either.
class _DashedFramePainter extends CustomPainter {
  _DashedFramePainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  /// Dash and gap lengths, in logical pixels.
  static const double _dashLength = 7;
  static const double _gapLength = 5;

  /// Sampling step along the perimeter. Half the stroke width keeps the
  /// sampled points dense enough that a dash's ends land on clean geometry.
  static const double _step = 0.75;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // Inset by half the stroke width so the line sits centred on the card's
    // edge rather than spilling outside it.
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

  /// The points of a rounded rectangle's perimeter, walked clockwise from the
  /// top-left, sampled at [step]. Angles follow canvas convention: 0 is right,
  /// positive angles run clockwise because the y axis points down.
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

/// The interior of a [CareCard]: icon chip, title, body and basis label.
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
            // The icon chip: tinted and filled for a grounded suggestion, a
            // plain ring for an estimate. The same solid/dashed idea at the
            // size of an icon.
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
        Text(
          suggestion.body,
          style: type.caption(tokens.textSecondaryStrong, size: 13.5),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: ElaraSpacing.sm),
        BasisLine(basis: suggestion.basis, phaseKey: phaseKey),
      ],
    );
  }
}

/// One general, sourced item for the phase.
///
/// Rendered with the citation instead of a basis tag: the basis is always the
/// same ("this is published guidance"), so the useful line is which guidance.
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

  /// General advice names its source, because "a general idea" is not a
  /// citation. Personal advice does not need one: the source is her.
  final bool showSource;

  /// Only used for the general layer, whose icon carries the phase dot.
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
            // General advice is reference material rather than a suggestion
            // about her, and it draws the reference glyph so the eye can tell
            // the two layers apart without reading the heading.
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

/// The "where did this come from" line.
///
/// Known information is stated plainly in the secondary ink; an assumption is
/// marked with an outline icon and phrased as an estimate. The distinction is
/// the reason this widget exists rather than being folded into the body text.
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

/// Maps a suggestion kind to its glyph.
///
/// Centralised so a "food" suggestion looks the same everywhere it appears,
/// including in the calendar sheet.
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
