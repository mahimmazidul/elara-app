import 'package:elara_app/widgets/shell_observer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The shell observer is the one piece of the app the screenshot harness never
/// exercises: `pumpApp` builds its own `MaterialApp` and registers no
/// `navigatorObservers`, so every route those tests open went past this class
/// untouched. On a device it is registered, and it cast every pushed route to
/// [PageRoute] - which a bottom sheet and a dialog are not.
///
/// These tests register it the way `main.dart` does and open the two things a
/// person reaches for first on a bare tab.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A MaterialApp wired exactly as `main.dart` wires it - observers and all -
  /// with a button that runs `open` over the home tab, then returns the
  /// parallax progress the observer was given.
  Future<ValueNotifier<double>> pumpShell(
    WidgetTester tester,
    Future<void> Function(BuildContext context) open,
  ) async {
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [ShellNavigatorObserver(progress: progress)],
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => open(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return progress;
  }

  testWidgets('a bottom sheet over a bare tab does not take the app down', (
    tester,
  ) async {
    final progress = await pumpShell(
      tester,
      (context) => showModalBottomSheet<void>(
        context: context,
        builder: (sheetContext) => const Padding(
          padding: EdgeInsets.all(24),
          child: Text('sheet'),
        ),
      ),
    );

    expect(find.text('sheet'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Nothing is above the root to parallax against, so the root stays put.
    expect(progress.value, 0);
  });

  testWidgets('a dialog over a bare tab does not take the app down', (
    tester,
  ) async {
    await pumpShell(
      tester,
      (context) => showDialog<void>(
        context: context,
        builder: (dialogContext) =>
            const AlertDialog(content: Text('confirm')),
      ),
    );

    expect(find.text('confirm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a page pushed over the root still drives the parallax', (
    tester,
  ) async {
    final progress = await pumpShell(
      tester,
      (context) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (pageContext) =>
              const Scaffold(body: Text('pushed page')),
        ),
      ),
    );

    expect(find.text('pushed page'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(progress.value, 1);
  });
}
