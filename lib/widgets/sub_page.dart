import 'package:material_ui/material_ui.dart';
import '../theme/elara_theme.dart';
import 'icons.dart';

class ElaraSubPage extends StatelessWidget {
  const ElaraSubPage({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.trailing,
  });
  final String title;

  final String? subtitle;

  final Widget? trailing;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    final type = context.type;
    return Scaffold(
      backgroundColor: tokens.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                ElaraSpacing.md,
                ElaraSpacing.xs,
                ElaraSpacing.lg,
                0,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(ElaraIcons.previous),
                    color: tokens.textPrimary,
                    tooltip: 'Back',
                  ),
                ],
              ),
            ),
            // Eager rather than a lazy ListView. These sub-pages are short and
            // fully materialised anyway, and a lazy list drops the rows it has
            // not scrolled to: a widget test looking for a row further down
            // found nothing, and an accessibility pass or a find for a label
            // never saw it either. The content is a handful of cards, so the
            // cost of building all of it is negligible.
            Expanded(
              child: SingleChildScrollView(
                padding: ElaraSpacing.pageInsets(context, top: ElaraSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            // The prototype renders every title with the
                            // `display` serif: 40px, or 32px once the title is
                            // longer than 24 characters. This was 26px sans,
                            // so pushed pages were the one place the serif
                            // disappeared.
                            style: type.display(
                              tokens.textPrimary,
                              size: title.length > 24 ? 32 : 40,
                            ),
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: ElaraSpacing.md),
                          trailing!,
                        ],
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: ElaraSpacing.xs),
                      Text(
                        subtitle!,
                        style: type.body(tokens.textSecondaryStrong, size: 16),
                      ),
                    ],
                    const SizedBox(height: ElaraSpacing.lg),
                    ...children,
                    const SizedBox(height: ElaraSpacing.xxl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
