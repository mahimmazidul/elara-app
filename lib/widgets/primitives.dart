import 'package:material_ui/material_ui.dart';
import '../theme/elara_motion.dart';
import '../theme/elara_theme.dart';
import 'icons.dart';
import 'motion.dart';

class ElaraCard extends StatelessWidget {
  const ElaraCard({
    super.key,
    required this.child,
    this.padding = ElaraSpacing.card,
    this.color,
    this.borderColor,
    this.onTap,
    this.elevated = false,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  final bool elevated;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? tokens.bgCard,
        borderRadius: BorderRadius.circular(ElaraRadii.card),
        border: borderColor == null ? null : Border.all(color: borderColor!),
        boxShadow: elevated ? ElaraShadows.card : ElaraShadows.none,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ElaraRadii.card),
      child: card,
    );
  }
}

class ElaraGlass extends StatelessWidget {
  const ElaraGlass({
    super.key,
    required this.child,
    this.padding = ElaraSpacing.card,
    this.radius,
    this.tint,
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radius;

  final Color? tint;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final r = radius ?? ElaraRadii.glass;

    final base = tint ?? tokens.glassBase;

    if (tokens.isDark) {
      final flat = DecoratedBox(
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: tokens.divider),
        ),
        child: Padding(padding: padding, child: child),
      );
      if (onTap == null) return flat;
      return ElaraPressable(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r),
          child: flat,
        ),
      );
    }

    final top = Color.alphaBlend(Colors.white.withValues(alpha: 0.06), base);
    final bottom = Color.alphaBlend(Colors.black.withValues(alpha: 0.03), base);

    final panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        boxShadow: ElaraShadows.glass,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, bottom],
          ),
          borderRadius: BorderRadius.circular(r),
          border: Border.all(color: tokens.glassSheen, width: 1),
        ),
        child: Stack(
          children: [
            Padding(padding: padding, child: child),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1,
              child: IgnorePointer(
                child: ColoredBox(color: tokens.glassTopEdge),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 1,
              child: IgnorePointer(child: ColoredBox(color: tokens.glassRim)),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return panel;
    return ElaraPressable(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r),
        child: panel,
      ),
    );
  }
}

class ElaraGlassGroup extends StatelessWidget {
  const ElaraGlassGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    const rowInset = EdgeInsets.symmetric(horizontal: ElaraSpacing.lg);
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(
          Padding(
            padding: rowInset,
            child: Divider(height: 1, thickness: 1, color: tokens.divider),
          ),
        );
      }
      rows.add(Padding(padding: rowInset, child: children[i]));
    }
    return ElaraGlass(
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.xs),
      child: Column(children: rows),
    );
  }
}

class ElaraOverline extends StatelessWidget {
  const ElaraOverline(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Text(
      text.toUpperCase(),
      style: context.type.overline(color ?? tokens.textSecondaryStrong),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Padding(
      padding: const EdgeInsets.only(bottom: ElaraSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: context.type.title(tokens.textPrimary, size: 17),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class NumberText extends StatelessWidget {
  const NumberText(
    this.value, {
    super.key,
    this.style,
    this.color,
    this.size = 18,
    this.suffix,
  });
  final String value;
  final TextStyle? style;
  final Color? color;
  final double size;
  final String? suffix;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final base =
        style ?? context.type.number(color ?? tokens.textPrimary, size: size);
    return Text.rich(
      TextSpan(
        text: value,
        children: [
          if (suffix != null)
            TextSpan(
              text: suffix,
              style: context.type.label(
                base.color ?? tokens.textSecondaryStrong,
              ),
            ),
        ],
      ),
      style: base,
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon = ElaraIcons.insights,
  });
  final String title;
  final String message;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return ElaraCard(
      child: Column(
        children: [
          Icon(icon, size: 28, color: tokens.textSecondaryStrong),
          const SizedBox(height: ElaraSpacing.sm),
          Text(title, style: context.type.subtitle(tokens.textPrimary)),
          const SizedBox(height: ElaraSpacing.xs),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.type.caption(tokens.textSecondaryStrong),
          ),
        ],
      ),
    );
  }
}

class ElaraContentWidth extends StatelessWidget {
  const ElaraContentWidth({
    super.key,
    required this.child,
    this.maxWidth = 560,
    this.alignment = Alignment.topCenter,
  });
  final Widget child;
  final double maxWidth;
  final AlignmentGeometry alignment;
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: LayoutBuilder(
        builder: (context, constraints) => ConstrainedBox(
          // Preserve the incoming height bound while capping the width, so
          // scrollables nested here receive a bounded height (a
          // ConstrainedBox with only maxWidth would drop the height and make
          // a CustomScrollView/ListView report "unbounded height").
          constraints: constraints.copyWith(
            maxWidth: maxWidth.isFinite ? maxWidth : double.infinity,
          ),
          child: child,
        ),
      ),
    );
  }
}

class ElaraSection extends StatelessWidget {
  const ElaraSection({
    super.key,
    required this.title,
    required this.children,
    this.icon,
    this.trailing,
    this.padding,
    this.separator = true,
  });
  final String title;
  final List<Widget> children;

  final IconData? icon;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  final bool separator;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: ElaraIcons.size,
                  color: tokens.textSecondaryStrong,
                ),
                const SizedBox(width: ElaraSpacing.sm),
              ],
              Expanded(
                child: Text(
                  title,
                  style: type.title(tokens.textPrimary, size: 17),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: ElaraSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

class Hairline extends StatelessWidget {
  const Hairline({super.key, this.margin = ElaraSpacing.xl});
  final double margin;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: EdgeInsets.symmetric(vertical: margin),
      color: context.elara.divider,
    );
  }
}

class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.trailingIcon,
    this.valueColor,
    this.numeric = false,
  });
  final String label;
  final String value;
  final IconData? icon;
  final IconData? trailingIcon;
  final Color? valueColor;

  final bool numeric;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final colour = valueColor ?? tokens.textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                icon,
                size: ElaraIcons.size,
                color: tokens.textSecondaryStrong,
              ),
            ),
            const SizedBox(width: ElaraSpacing.md),
          ],
          Expanded(
            child: Text(label, style: type.body(tokens.textSecondaryStrong)),
          ),
          const SizedBox(width: ElaraSpacing.md),
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (trailingIcon != null) ...[
                  Icon(
                    trailingIcon,
                    size: 15,
                    color: valueColor ?? tokens.textSecondaryStrong,
                  ),
                  const SizedBox(width: ElaraSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: numeric
                        ? type.number(colour, size: 15)
                        : type.subtitle(colour, size: 15),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ElaraListRow extends StatelessWidget {
  const ElaraListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailingText,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.padding = const EdgeInsets.symmetric(vertical: ElaraSpacing.md),
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? trailingText;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final titleColour = destructive ? tokens.dangerText : tokens.textPrimary;
    final row = Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                icon,
                size: ElaraIcons.rowSize,
                color: destructive
                    ? tokens.dangerText
                    : tokens.textSecondaryStrong,
              ),
            ),
            const SizedBox(width: ElaraSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: type.subtitle(titleColour, size: 15)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: type.caption(tokens.textSecondaryStrong),
                  ),
                ],
              ],
            ),
          ),
          if (trailingText != null) ...[
            const SizedBox(width: ElaraSpacing.md),
            Text(trailingText!, style: type.label(tokens.textSecondaryStrong)),
          ],
          if (trailing != null) ...[
            const SizedBox(width: ElaraSpacing.sm),
            trailing!,
          ],
          if (onTap != null && trailing == null && trailingText == null)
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
    if (onTap == null) return row;

    // InkWell needs a Material ancestor for its ink splash. Screens reached
    // through the RootScaffold get it from the Scaffold, but a pushed screen
    // (or a widget test rendering it directly under MaterialApp) has none —
    // so each tappable row carries its own transparent Material, as ListTile
    // does.
    return ElaraPressable(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(ElaraRadii.chip),
          child: row,
        ),
      ),
    );
  }
}

class BasisTag extends StatelessWidget {
  const BasisTag({super.key, required this.label, this.icon, this.color});
  final String label;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final tint = color ?? tokens.textSecondaryStrong;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: tint),
          const SizedBox(width: ElaraSpacing.xs),
        ],
        Flexible(
          child: Text(label, style: context.type.caption(tint, size: 12)),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------
// Prototype primitives
// The component vocabulary the web prototype builds every screen from,
// ported one-to-one from src/ui/primitives.tsx. These sit beside the older
// Elara* primitives above; screens built to the prototype use these.
// -----------------------------------------------------------------------

enum ProtoCardTone { raised, flat, dashed, sunken }

/// The prototype's `Card`: a rounded surface with a tone. `raised` carries
/// the lift shadow, `flat` a hairline ring, `dashed` an estimate outline
/// (drawn by hand, since Flutter has no dashed border and PathMetric is not
/// exported in this SDK), and `sunken` a pressed, unshadowed surface.
class ProtoCard extends StatelessWidget {
  const ProtoCard({
    super.key,
    required this.child,
    this.tone = ProtoCardTone.raised,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.shadow,
  });

  final Widget child;
  final ProtoCardTone tone;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// Overrides the raised tone's default elevation. The prototype has two
  /// shadows: `--sh-card` for grouped rows, `--sh-lift` for the hero-scale
  /// surfaces. Using lift on a row group drops a long ambient shadow that
  /// reads as a grey band beneath the card.
  final List<BoxShadow>? shadow;

  BoxDecoration _decoration(ElaraTokens tokens) {
    // The prototype has two radii: rounded-[28px] for row groups and cards,
    // rounded-[40px] for the hero panel and sheets. `hero - 2` was a guess
    // that sat between them and matched neither.
    final radius = BorderRadius.circular(ElaraRadii.card);
    return switch (tone) {
      ProtoCardTone.raised => BoxDecoration(
        color: tokens.bgCard,
        borderRadius: radius,
        boxShadow: shadow ?? ElaraShadows.lift,
      ),
      ProtoCardTone.flat => BoxDecoration(
        color: tokens.bgCard,
        borderRadius: radius,
        border: Border.all(color: tokens.divider),
      ),
      // `dashed` still has to be a *card*. It used to fill with `bgPrimary`,
      // which is exactly the page colour behind it, so in dark mode the
      // outline (divider, 8% white) and the fill were both invisible: the
      // card's text sat directly on the page with nothing holding it, and
      // "Just a general idea" cards read as loose text rather than as the same
      // card as their neighbours. That is the "not readable properly" report -
      // the words were legible, the surface was not there.
      //
      // The dashed ring still carries "this is an estimate, not something she
      // told you"; only the fill changed, so the tone keeps its meaning.
      ProtoCardTone.dashed => BoxDecoration(
        color: tokens.bgCard,
        borderRadius: radius,
      ),
      ProtoCardTone.sunken => BoxDecoration(
        color: tokens.bgPrimary,
        borderRadius: radius,
        border: Border.all(color: tokens.divider),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final decoration = _decoration(tokens);
    final card = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );
    if (tone == ProtoCardTone.dashed) {
      final radius = BorderRadius.circular(ElaraRadii.hero - 2);
      // Not StackFit.expand. An expanding Stack takes the tightest height it is
      // offered, and inside a scroll view that is infinite — which is an
      // invalid constraint and throws during layout. Painting the dashed
      // outline behind the card only needs the outline to be as big as the
      // card, so the Stack is loose and the outline follows the first child.
      return Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: DashedRoundedRectPainter(
                color: tokens.divider,
                radius: radius,
              ),
            ),
          ),
          card,
        ],
      );
    }
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: decoration.borderRadius as BorderRadius,
      child: card,
    );
  }
}

/// A card that belongs to a phase, and says so in three agreeing ways.
///
/// The request was that the ways-to-help boxes "have different … design" per
/// phase rather than one grey box repeated four times. Three rules from the
/// card-design literature shaped how this answers that:
///
///  * **One containment cue.** The tinted fill is what separates this card from
///    the page. There is deliberately no ring and no resting shadow stacked on
///    top of it: a box carrying a border, a shadow *and* a tint says "separate"
///    three times, and Material's elevated/filled/outlined cards are offered as
///    alternatives for exactly that reason.
///  * **The phase is named, not just coloured.** A hue alone communicates
///    nothing to a colour-blind reader and nothing at all to a screen reader,
///    so [label] renders as text. Colour reinforces the word; it does not
///    replace it.
///  * **The accent survives dark mode.** Depth on a dark surface comes from
///    tone, not from a black shadow that has nothing to darken against, so the
///    phase is carried by a [phaseTint] fill and a solid leading rail — both of
///    which are still visible when the shadow token is effectively inert.
///
/// The rail is a 3dp left border in the phase dye — the width the design
/// literature calls the cheapest strong category signal. A border rather than a
/// filled child, because these cards live in a horizontal scroll row: stretching
/// a child across an unbounded cross axis forces an infinite height.
class PhaseCard extends StatelessWidget {
  const PhaseCard({
    super.key,
    required this.phaseKey,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
    this.onTap,
    this.label,
    this.muted = false,
  });

  final String phaseKey;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  /// The phase word, rendered as text next to the colour so the two never carry
  /// meaning alone. Null hides it, for a card whose section heading already
  /// names the phase.
  final String? label;

  /// True for content that was *inferred* rather than published or recorded —
  /// the card keeps the shape but drops to a neutral dye, so an estimate never
  /// borrows the confidence of a fact.
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final dye = muted ? tokens.textSecondaryStrong : tokens.phaseFill(phaseKey);
    final radius = BorderRadius.circular(ElaraRadii.way);

    final body = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        // 7% of the phase dye mixed into the card colour. Enough to read as a
        // different surface per phase, low enough that body text keeps its
        // contrast in both themes.
        color: muted ? tokens.bgCard : tokens.phaseTint(phaseKey, pct: 7),
        // The rail is a border, not a stretched child. A Row inside this card
        // cannot use CrossAxisAlignment.stretch: the card sits in a scroll view,
        // where the cross axis is unbounded, and stretching a child to it forces
        // an infinite height - the same trap `DashedCard` documents. A left
        // border follows the rounded radius for free and costs no layout pass.
        border: Border(left: BorderSide(color: dye, width: 3)),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (label != null) ...[
              Row(
                children: [
                  SizedBox(
                    width: 7,
                    height: 7,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: dye,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: ElaraOverline(label!, color: dye)),
                ],
              ),
              const SizedBox(height: ElaraSpacing.sm),
            ],
            child,
          ],
        ),
      ),
    );

    if (onTap == null) return body;
    return InkWell(onTap: onTap, borderRadius: radius, child: body);
  }
}

/// A dashed rounded-rect outline on its own, for a surface that already has
/// its fill painted elsewhere. The Calendar's projected days fill through one
/// positioned layer and need the dashed outline as a separate overlay, so they
/// cannot use [ProtoCardTone.dashed].
class DashedRoundedRectOutline extends StatelessWidget {
  const DashedRoundedRectOutline({
    super.key,
    required this.color,
    required this.radius,
  });

  final Color color;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: DashedRoundedRectPainter(color: color, radius: radius),
      );
}

/// Draws a dashed rounded-rect outline.
///
/// This used to walk the perimeter by hand, sampling the four edges and the
/// four corner arcs at 1px steps and drawing line segments. That was wrong in
/// two ways that only showed up at the size the Calendar draws it: the corner
/// arcs swept outside the rect, so a cell with an 18px radius on a 34px-tall
/// box grew loops hanging below the grid, and the gap between dashes was a
/// single skipped sample, so the line read as solid.
///
/// `Path.computeMetrics()` does exist in Flutter, so the outline is now the
/// RRect's own path, walked by arc length and cut into alternating dashes.
class DashedRoundedRectPainter extends CustomPainter {
  DashedRoundedRectPainter({
    required this.color,
    required this.radius,
    this.dash = 3,
    this.gap = 2.5,
    this.strokeWidth = 1.5,
  });

  final Color color;
  final BorderRadius radius;
  final double dash;
  final double gap;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    if (rect.isEmpty) return;

    // Corner radii larger than the box are legal on a BorderRadius but not
    // drawable; clamp so a small cell gets a pill outline, not a tangle.
    final maxR = rect.shortestSide / 2;
    Radius clampR(Radius r) => Radius.elliptical(
          r.x.clamp(0.0, maxR),
          r.y.clamp(0.0, maxR),
        );

    final rrect = RRect.fromRectAndCorners(
      rect,
      topLeft: clampR(radius.topLeft),
      topRight: clampR(radius.topRight),
      bottomRight: clampR(radius.bottomRight),
      bottomLeft: clampR(radius.bottomLeft),
    );

    final source = Path()..addRRect(rrect);
    final dashed = Path();
    for (final metric in source.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        dashed.addPath(metric.extractPath(distance, next), Offset.zero);
        distance = next + gap;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(covariant DashedRoundedRectPainter oldDelegate) =>
      color != oldDelegate.color ||
      radius != oldDelegate.radius ||
      dash != oldDelegate.dash ||
      gap != oldDelegate.gap ||
      strokeWidth != oldDelegate.strokeWidth;
}

/// The vertical geometry of one row inside a [ProtoGroup].
///
/// The group owns the card and its horizontal inset. Keeping the vertical
/// padding and minimum height here makes the ownership explicit: a row cannot
/// accidentally receive the group's 17dp padding a second time. The minimum
/// includes the padding, so the default is the prototype's 68dp row rather
/// than 68dp of content plus another 34dp.
class ProtoGroupRow extends StatelessWidget {
  const ProtoGroupRow({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 17),
    this.minHeight = 68,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double minHeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: padding,
        child: Align(
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
    );
    // Keep the press target around the row's vertical padding as well as its
    // content. Putting ElaraPressable inside Padding would make only the text
    // row tappable.
    return onTap == null ? row : ElaraPressable(onTap: onTap, child: row);
  }
}

/// The prototype's `Group`: an overline, a card holding rows separated by
/// hairlines, and an optional footer note.
///
/// Children are responsible for their own vertical row geometry, normally by
/// using [ProtoGroupRow]. A `SizedBox` child is an explicit spacer, not a row;
/// it is preserved and the next real row still receives one divider. This
/// keeps deliberate spacing without dropping content or drawing a pair of
/// rules around an empty band.
class ProtoGroup extends StatelessWidget {
  const ProtoGroup({
    super.key,
    required this.children,
    this.label,
    this.footer,
  });

  final List<Widget> children;
  final String? label;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final rows = <Widget>[];
    var hasRow = false;
    for (final child in children) {
      if (child is SizedBox) {
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.lg),
            child: child,
          ),
        );
        continue;
      }
      if (hasRow) {
        rows.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.lg),
            child: Container(height: 1, color: tokens.divider),
          ),
        );
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: ElaraSpacing.lg),
          child: child is ProtoGroupRow ? child : ProtoGroupRow(child: child),
        ),
      );
      hasRow = true;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          const SizedBox(height: ElaraSpacing.sm),
          ElaraOverline(label!),
          const SizedBox(height: ElaraSpacing.sm),
        ],
        ProtoCard(
          padding: EdgeInsets.zero,
          tone: ProtoCardTone.raised,
          shadow: ElaraShadows.card,
          child: Column(children: rows),
        ),
        if (footer != null) ...[
          const SizedBox(height: ElaraSpacing.md),
          Text(
            footer!,
            style: context.type.caption(tokens.textSecondaryStrong),
          ),
        ],
      ],
    );
  }
}

/// The prototype's `SectionHeader`: a display-serif heading with a
/// subtitle and an optional action label on the right.
class ProtoSectionHeader extends StatelessWidget {
  const ProtoSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.onAction,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final String? action;
  final VoidCallback? onAction;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Padding(
      padding: const EdgeInsets.only(bottom: ElaraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading != null) ...[
            Align(alignment: Alignment.centerLeft, child: leading!),
            const SizedBox(height: ElaraSpacing.sm),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: context.type.displayHeading(tokens.textPrimary),
                ),
              ),
              if (action != null)
                GestureDetector(
                  onTap: onAction,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ElaraSpacing.xs,
                      vertical: ElaraSpacing.xs,
                    ),
                    child: Text(
                      action!,
                      style: context.type.bodyStrong(
                        tokens.phaseText('unknown'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: ElaraSpacing.xxs),
            Text(
              subtitle!,
              style: context.type.caption(tokens.textSecondaryStrong),
            ),
          ],
        ],
      ),
    );
  }
}

enum ProtoButtonVariant { primary, phase, secondary, ghost, danger }

/// A tap-down scale, the Flutter equivalent of `whileTap`.
///
/// Scales to [scale] while a finger is down and springs back on release. It
/// wraps rather than replaces the control, so the control keeps whatever
/// gesture handling it already has; this only adds the visual response.
class ProtoPressScale extends StatefulWidget {
  const ProtoPressScale({
    super.key,
    required this.child,
    this.scale = ElaraMotion.pressButton,
    this.enabled = true,
  });

  final Widget child;
  final double scale;
  final bool enabled;

  @override
  State<ProtoPressScale> createState() => _ProtoPressScaleState();
}

class _ProtoPressScaleState extends State<ProtoPressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final animate =
        !widget.enabled || ElaraMotion.reduceMotion(context);
    return Listener(
      onPointerDown: animate ? null : (_) => setState(() => _down = true),
      onPointerUp: animate ? null : (_) => setState(() => _down = false),
      onPointerCancel: animate ? null : (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: animate
            ? Duration.zero
            : (_down ? ElaraMotion.press : ElaraMotion.medium),
        curve: ElaraMotion.ease,
        child: widget.child,
      ),
    );
  }
}

/// The prototype's `Button`: a full-width-by-default pill with a variant.
class ProtoButton extends StatelessWidget {
  const ProtoButton({
    super.key,
    required this.child,
    this.variant = ProtoButtonVariant.primary,
    this.icon,
    this.onPressed,
    this.full = false,
    this.size = ProtoButtonSize.md,
  });

  final Widget child;
  final ProtoButtonVariant variant;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool full;
  final ProtoButtonSize size;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final (bg, fg) = switch (variant) {
      ProtoButtonVariant.primary => (tokens.textPrimary, tokens.onHero),
      ProtoButtonVariant.phase => (
        tokens.heroFill('follicular'),
        tokens.onHero,
      ),
      ProtoButtonVariant.secondary => (tokens.bgCard, tokens.textPrimary),
      ProtoButtonVariant.ghost => (Colors.transparent, tokens.textPrimary),
      ProtoButtonVariant.danger => (
        tokens.danger.withValues(alpha: 0.12),
        tokens.dangerText,
      ),
    };
    final height = size == ProtoButtonSize.sm ? 40.0 : 52.0;
    final padding = EdgeInsets.symmetric(
      horizontal: size == ProtoButtonSize.sm ? 20 : 28,
    );
    // The prototype's `whileTap={{ scale: 0.96 }}` on every Button. There was
    // no press feedback at all here, so a tap looked the same as a failed tap.
    return ProtoPressScale(
      scale: ElaraMotion.pressButton,
      enabled: onPressed != null,
      child: SizedBox(
      height: height,
      width: full ? double.infinity : null,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(height / 2),
          ),
          padding: padding,
          textStyle: context.type.bodyStrong(
            fg,
            size: size == ProtoButtonSize.sm ? 14.5 : 16.5,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: size == ProtoButtonSize.sm ? 18 : 20, color: fg),
              const SizedBox(width: ElaraSpacing.sm),
            ],
            Flexible(child: child),
          ],
        ),
      ),
      ),
    );
  }
}

enum ProtoButtonSize { sm, md }

/// The prototype's `Toggle`: a custom pill switch, not the Material switch.
class ProtoToggle extends StatelessWidget {
  const ProtoToggle({
    super.key,
    required this.checked,
    required this.onChanged,
    required this.label,
  });

  final bool checked;
  final ValueChanged<bool> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final fill = checked
        ? tokens.heroFill('follicular')
        : tokens.textPrimary.withValues(alpha: 0.16);
    return Semantics(
      button: true,
      checked: checked,
      label: label,
      child: GestureDetector(
        onTap: () => onChanged(!checked),
        child: SizedBox(
          height: 32,
          width: 54,
          child: AnimatedContainer(
            duration: ElaraMotion.duration(
              context,
              const Duration(milliseconds: 300),
            ),
            curve: ElaraMotion.ease,
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: checked ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x22000000),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The prototype's `CheckCircle`: a round tick box for a single confirmed
/// state, rather than a list checkbox.
class ProtoCheckCircle extends StatelessWidget {
  const ProtoCheckCircle({
    super.key,
    required this.checked,
    this.onChanged,
    this.size = 22,
    this.color,
  });

  final bool checked;
  final ValueChanged<bool>? onChanged;
  final double size;

  /// The fill when checked. Defaults to the phase hero colour, matching the
  /// prototype, whose checked circle is `bg-phase-hero`. It was hardcoded to
  /// follicular green, so the ring on a selected Cycle mode card was today's
  /// phase while the tick inside it was always green.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final body = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: checked ? (color ?? tokens.accentText) : Colors.transparent,
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: tokens.divider, width: 1.5),
      ),
      child: checked
          ? Icon(ElaraIcons.confirmed, size: size * 0.6, color: tokens.onHero)
          : null,
    );
    if (onChanged == null) return body;
    return GestureDetector(onTap: () => onChanged!(!checked), child: body);
  }
}

enum ProtoBadgeTone { neutral, good, phase, warn }

/// The prototype's `Badge`: a small tinted pill for a status or count.
class ProtoBadge extends StatelessWidget {
  const ProtoBadge(this.text, {super.key, this.tone = ProtoBadgeTone.neutral});

  final String text;
  final ProtoBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final (bg, fg) = switch (tone) {
      ProtoBadgeTone.neutral => (
        tokens.divider.withValues(alpha: 0.4),
        tokens.textSecondaryStrong,
      ),
      ProtoBadgeTone.good => (
        tokens.success.withValues(alpha: 0.16),
        tokens.successText,
      ),
      ProtoBadgeTone.phase => (
        tokens.heroFill('follicular').withValues(alpha: 0.16),
        tokens.phaseText('follicular'),
      ),
      ProtoBadgeTone.warn => (
        tokens.warning.withValues(alpha: 0.16),
        tokens.warningText,
      ),
    };
    return Container(
      constraints: const BoxConstraints(minWidth: 22),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.type
            .caption(fg, size: 11)
            .copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// The prototype's `Disclosure`: an expandable block whose title row is
/// always there and whose body slides open, with a chevron that turns.
class ProtoDisclosure extends StatefulWidget {
  const ProtoDisclosure({
    super.key,
    required this.title,
    required this.child,
    this.initiallyOpen = false,
    this.color,
  });

  final String title;
  final String child;

  /// The prototype's `Disclosure` starts closed (`useState(false)`). Insights
  /// used to open it, which put a paragraph of method text above the fold of
  /// the chart card; About wants it the other way round, so it is a flag.
  final bool initiallyOpen;

  /// The label colour. The prototype paints it `text-phase-ink`; Insights
  /// should use the chart's phase, so this stays optional.
  final Color? color;

  @override
  State<ProtoDisclosure> createState() => _ProtoDisclosureState();
}

class _ProtoDisclosureState extends State<ProtoDisclosure>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late bool _open = widget.initiallyOpen;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
      value: widget.initiallyOpen ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    final open = !_open;
    setState(() => _open = open);
    final duration = ElaraMotion.duration(
      context,
      const Duration(milliseconds: 300),
    );
    if (duration == Duration.zero) {
      _controller.value = open ? 1 : 0;
      return;
    }
    _controller.animateTo(
      open ? 1 : 0,
      duration: duration,
      curve: ElaraMotion.ease,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // `InkWell`, not `GestureDetector`, and full width with the row's own
        // padding: a bare GestureDetector gave the label no hit area beyond
        // its glyphs, so "The name" on About was a green line that did not
        // look like a control and only toggled if you hit the text exactly.
        InkWell(
          onTap: _toggle,
          borderRadius: BorderRadius.circular(ElaraRadii.chip),
          child: Container(
            // Same 68px minimum as a group row, so a disclosure inside a card
            // reads as one more row rather than a floating label.
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(
            children: [
              Text(
                widget.title,
                style: context.type.bodyStrong(
                  widget.color ?? tokens.phaseText('follicular'),
                ),
              ),
              const Spacer(),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: ElaraMotion.duration(context, ElaraMotion.medium),
                curve: ElaraMotion.ease,
                child: Icon(
                  ElaraIcons.disclosure,
                  size: 18,
                  color: tokens.textSecondaryStrong,
                ),
              ),
            ],
          ),
          ),
        ),
        SizeTransition(
          alignment: Alignment.bottomCenter,
          axis: Axis.vertical,
          sizeFactor: CurvedAnimation(
            parent: _controller,
            curve: ElaraMotion.ease,
          ),
          child: Padding(
            padding: const EdgeInsets.only(top: ElaraSpacing.md),
            child: Text(
              widget.child,
              style: context.type.caption(tokens.textSecondaryStrong),
            ),
          ),
        ),
      ],
    );
  }
}

/// The prototype's `Dot`: a small coloured square for legends, optionally
/// dashed to mean an estimate.
class ProtoDot extends StatelessWidget {
  const ProtoDot({
    super.key,
    required this.color,
    this.dashed = false,
    this.size = 10,
  });

  final Color color;
  final bool dashed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: dashed ? Colors.transparent : color,
        borderRadius: const BorderRadius.all(Radius.circular(3)),
        border: dashed ? Border.all(color: color, width: 1.5) : null,
      ),
    );
  }
}
