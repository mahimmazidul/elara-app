import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class ElaraSystemUiOverlayStyle {
  const ElaraSystemUiOverlayStyle._();

  static SystemUiOverlayStyle forBrightness(
    Brightness brightness, {
    Brightness? navigationIconBrightness,
  }) {
    final bool darkPage = brightness == Brightness.dark;

    final Brightness iconBrightness = darkPage
        ? Brightness.light
        : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: darkPage ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: iconBrightness,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness:
          navigationIconBrightness ?? iconBrightness,
      systemStatusBarContrastEnforced: false,
    );
  }
}

class ElaraSystemUiRegion extends StatelessWidget {
  const ElaraSystemUiRegion({
    super.key,
    required this.brightness,
    required this.child,
  });

  final Brightness brightness;

  final Widget child;
  @override
  Widget build(BuildContext context) {
    // One source of truth, read at the same instant the AppBar reads its own
    // region: the ambient theme's [AppBarTheme.systemOverlayStyle], which the
    // app sets to [ElaraSystemUiOverlayStyle.forBrightness] in `elara_theme`.
    // Deriving the value here instead of from a resolved brightness keeps this
    // region and the AppBar's region byte-identical at every frame, including
    // the 200ms `AnimatedTheme` window around a theme change — the window
    // where an instant root value and a lerping AppBar value used to
    // disagree, and the bars flipped while they did. [brightness] is the
    // fallback for trees built without the app's theme.
    final styled = Theme.of(context).appBarTheme.systemOverlayStyle;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: styled ?? ElaraSystemUiOverlayStyle.forBrightness(brightness),
      child: child,
    );
  }
}
