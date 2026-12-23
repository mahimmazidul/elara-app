import 'package:elara_app/screens/root_scaffold.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/primitives.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpGroup(WidgetTester tester, List<Widget> children) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: Scaffold(body: ProtoGroup(children: children)),
      ),
    );
    await tester.pump();
  }

  testWidgets('bare rows get one standard row wrapper and one 68dp height', (
    tester,
  ) async {
    await pumpGroup(tester, const [Text('First'), Text('Second')]);

    expect(tester.takeException(), isNull);
    expect(find.byType(ProtoGroupRow), findsNWidgets(2));
    for (final element in find.byType(ProtoGroupRow).evaluate()) {
      expect(tester.getSize(find.byWidget(element.widget)).height, 68);
    }
  });

  testWidgets('a custom row keeps its own smaller metrics', (tester) async {
    await pumpGroup(tester, [
      const ProtoGroupRow(
        minHeight: 54,
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Text('Compact'),
      ),
    ]);

    expect(tester.takeException(), isNull);
    expect(find.byType(ProtoGroupRow), findsOneWidget);
    expect(tester.getSize(find.byType(ProtoGroupRow)).height, 54);
  });

  testWidgets('an explicit spacer survives with one following divider', (
    tester,
  ) async {
    const spacerKey = Key('group-spacer');
    await pumpGroup(tester, [
      const Text('Before'),
      const SizedBox(key: spacerKey, height: 12),
      const Text('After'),
    ]);

    expect(tester.takeException(), isNull);
    expect(find.byKey(spacerKey), findsOneWidget);
    expect(tester.getSize(find.byKey(spacerKey)).height, 12);
    final dividers = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(ProtoGroup),
            matching: find.byType(Container),
          ),
        )
        .where((container) => container.constraints?.maxHeight == 1)
        .toList();
    expect(dividers, hasLength(1));
  });

  testWidgets('a pressable row keeps its padding in the hit area', (
    tester,
  ) async {
    var taps = 0;
    await pumpGroup(tester, [
      ProtoGroupRow(
        minHeight: 54,
        padding: const EdgeInsets.symmetric(vertical: 10),
        onTap: () => taps += 1,
        child: const Text('Link'),
      ),
    ]);

    final rect = tester.getRect(find.byType(ProtoGroupRow));
    await tester.tapAt(Offset(rect.center.dx, rect.top + 5));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the centre Log rotation honors reduced motion', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: MediaQuery(
          data: const MediaQueryData(
            disableAnimations: true,
            size: Size(390, 844),
          ),
          child: Scaffold(
            body: ElaraNavBar(
              selectedIndex: 0,
              onSelected: (_) {},
              onLog: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final rotation = tester.widget<AnimatedRotation>(
      find.descendant(
        of: find.byType(ElaraNavBar),
        matching: find.byType(AnimatedRotation),
      ),
    );
    expect(rotation.duration, Duration.zero);
    final scales = tester.widgetList<AnimatedScale>(
      find.descendant(
        of: find.byType(ElaraNavBar),
        matching: find.byType(AnimatedScale),
      ),
    );
    expect(scales, isNotEmpty);
    for (final scale in scales) {
      expect(scale.duration, Duration.zero);
    }
    expect(tester.takeException(), isNull);
  });
}
