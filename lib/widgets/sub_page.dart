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
            Expanded(
              child: ListView(
                padding: ElaraSpacing.pageInsets(context, top: ElaraSpacing.sm),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: type.headline(tokens.textPrimary, size: 26),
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
                      style: type.caption(tokens.textSecondaryStrong),
                    ),
                  ],
                  const SizedBox(height: ElaraSpacing.lg),
                  ...children,
                  const SizedBox(height: ElaraSpacing.xxl),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
