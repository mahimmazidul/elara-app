import 'package:material_ui/material_ui.dart';

/// Scroll behavior for widget tests.
///
/// material_ui's default [MaterialScrollBehavior] decorates every Scrollable
/// with a [StretchingOverscrollIndicator] on the (default) Android test
/// platform. That sliver needs real viewport geometry and crashes during
/// layout under the widget-test binding with "Null check operator used on a
/// null value". The overscroll glow is invisible in a test, so the behavior
/// passes the child through unchanged.
class NoOverscrollScrollBehavior extends MaterialScrollBehavior {
  const NoOverscrollScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) =>
      child;
}
