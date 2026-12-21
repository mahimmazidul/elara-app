import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/elara_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The compact bar on [ElaraScreen].
///
/// Regression: the bar's gradient was multiplied by the scroll opacity but its
/// text was not, so at rest the compact title was painted at full strength
/// directly beside the page's large title - two "Settings" on one screen, on
/// every screen built from this scaffold.
void main() {
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: const ElaraScreen(
          title: 'Settings',
          subtitle: 'Everything Elara does, in one place.',
          children: [SizedBox(height: 2000)],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the compact title is not painted at rest', (tester) async {
    await pump(tester);

    final titles = tester.widgetList<Text>(find.text('Settings'));
    // The large title plus the compact bar's copy, which must be transparent.
    expect(titles, hasLength(2));

    final transparent = titles.where(
      (t) => t.style?.color?.a != null && t.style!.color!.a == 0,
    );
    expect(
      transparent,
      hasLength(1),
      reason: 'one copy must be fully transparent while the bar is hidden',
    );
  });

  testWidgets('scrolling brings the compact title in', (tester) async {
    await pump(tester);
    await tester.drag(find.byType(ElaraScreen), const Offset(0, -200));
    await tester.pumpAndSettle();

    final titles = tester.widgetList<Text>(find.text('Settings'));
    final opaque = titles.where((t) => (t.style?.color?.a ?? 0) > 0.5);
    expect(
      opaque.length,
      greaterThanOrEqualTo(1),
      reason: 'the compact title must be readable once the page has scrolled',
    );
  });

  testWidgets('the compact title has an opaque background', (tester) async {
    await pump(tester);
    await tester.drag(find.byType(ElaraScreen), const Offset(0, -200));
    await tester.pumpAndSettle();

    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(ElaraCompactBar),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    final stops = gradient.stops!;

    expect(stops[1], greaterThan(0.5));
    expect(gradient.colors[0].a, 1);
    expect(gradient.colors[1].a, 1);
    expect(gradient.colors[2].a, 0);
  });
}
