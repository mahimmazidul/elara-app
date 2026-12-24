import 'package:elara_app/widgets/edge_back_gesture.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> openPage(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => page)),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('a left-edge horizontal drag pops a pushed page', (tester) async {
    await openPage(
      tester,
      const ElaraEdgeBackGesture(
        child: Scaffold(body: Center(child: Text('pushed page'))),
      ),
    );

    final gesture = await tester.startGesture(const Offset(4, 400));
    await gesture.moveTo(
      const Offset(180, 400),
      timeStamp: const Duration(milliseconds: 100),
    );
    await gesture.up(timeStamp: const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('pushed page'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short edge drag does not pop the page', (tester) async {
    await openPage(
      tester,
      const ElaraEdgeBackGesture(
        child: Scaffold(body: Center(child: Text('pushed page'))),
      ),
    );

    final gesture = await tester.startGesture(const Offset(4, 400));
    await gesture.moveTo(
      const Offset(34, 400),
      timeStamp: const Duration(milliseconds: 100),
    );
    await gesture.up(timeStamp: const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('pushed page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a short fast flick can still pop the page', (tester) async {
    await openPage(
      tester,
      const ElaraEdgeBackGesture(
        child: Scaffold(body: Center(child: Text('pushed page'))),
      ),
    );

    final gesture = await tester.startGesture(const Offset(4, 400));
    await gesture.moveTo(
      const Offset(54, 400),
      timeStamp: const Duration(milliseconds: 25),
    );
    await gesture.up(timeStamp: const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('pushed page'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a vertical edge drag still scrolls the page', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await openPage(
      tester,
      ElaraEdgeBackGesture(
        child: Scaffold(
          body: ListView(
            controller: controller,
            children: [
              for (var i = 0; i < 20; i++)
                SizedBox(height: 100, child: Center(child: Text('row $i'))),
            ],
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(const Offset(4, 700));
    await gesture.moveTo(
      const Offset(4, 300),
      timeStamp: const Duration(milliseconds: 100),
    );
    await gesture.up(timeStamp: const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(controller.offset, greaterThan(0));
    expect(find.byType(ListView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
