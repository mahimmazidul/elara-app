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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: ElaraSystemUiOverlayStyle.forBrightness(brightness),
      child: child,
    );
  }
}
