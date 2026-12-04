import 'package:material_ui/material_ui.dart';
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
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, bottom],
            ),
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
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth.isFinite ? maxWidth : double.infinity,
        ),
        child: child,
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
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? trailingText;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    final titleColour = destructive ? tokens.dangerText : tokens.textPrimary;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: ElaraSpacing.md),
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

    return ElaraPressable(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ElaraRadii.chip),
        child: row,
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
