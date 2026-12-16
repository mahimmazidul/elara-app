import 'package:elara_app/theme/system_overlay_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The status-bar and navigation-bar icons must not strobe.
///
/// Two things write `SystemUiOverlayStyle`: `MaterialApp._themeBuilder`, which
/// hands the platform its hard-coded preset on every theme build, and our
/// [ElaraSystemUiRegion], applied by `RenderView` on every frame. The two only
/// stay quiet if they agree, so `SystemChrome.setSystemUIOverlayStyle` can
/// deduplicate. When they disagree the platform is handed alternating styles
/// and the icons flip light/dark over a page whose colour never changed -
/// which is what the recording showed: 140 flips in 27s, status *and*
/// navigation glyphs together, status-bar background byte-identical at 242.
///
/// This records every payload that reaches the platform and asserts the icon
/// brightness settles on one value and stays there.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// A `MaterialApp` wired exactly the way `main.dart` wires it.
  Widget app(ThemeMode mode) => MaterialApp(
    themeMode: mode,
    theme: ThemeData.light(),
    darkTheme: ThemeData.dark(),
    builder: (context, child) => ElaraSystemUiRegion(
      // Same rule `MaterialApp._themeBuilder` resolves its theme with:
      // `themeMode` plus the platform brightness. Never `Theme.of`, whose
      // context sits inside `AnimatedTheme` and can report the outgoing
      // brightness while the app already rebuilt onto the incoming one.
      brightness: switch (mode) {
        ThemeMode.dark => Brightness.dark,
        ThemeMode.light => Brightness.light,
        ThemeMode.system => MediaQuery.platformBrightnessOf(context),
      },
      child: child ?? const SizedBox.shrink(),
    ),
    home: const Scaffold(body: Text('rest')),
  );

  testWidgets('system bar icon brightness never alternates', (tester) async {
    final sent = <Map<String, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setSystemUIOverlayStyle') {
          final raw = call.arguments as Map;
          sent.add(
            raw.map((key, value) => MapEntry(key.toString(), value)),
          );
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    Future<void> runFrames() async {
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
    }

    await tester.pumpWidget(app(ThemeMode.light));
    await runFrames();
    expect(sent, isNotEmpty, reason: 'nothing reached the platform');

    Set<Object?> valuesOf(String key) =>
        sent.map((style) => style[key]).toSet();

    // The whole point: one value, held for every frame.
    expect(
      valuesOf('statusBarIconBrightness'),
      hasLength(1),
      reason: 'status-bar icons alternated: $sent',
    );
    expect(
      valuesOf('systemNavigationBarIconBrightness'),
      hasLength(1),
      reason: 'navigation-bar icons alternated: $sent',
    );
    expect(valuesOf('statusBarColor'), hasLength(1));
    expect(valuesOf('systemNavigationBarColor'), hasLength(1));

    // A theme change must settle onto a new style, not oscillate between the
    // outgoing and incoming one forever. Note how few messages this is: the
    // platform is only told when the style actually changes. The flicker seen
    // on device was 140 flips in 27s, so a regression would show up here as
    // dozens of re-sends, not one.
    final before = sent.length;
    await tester.pumpWidget(app(ThemeMode.dark));
    await runFrames();
    expect(sent.length, greaterThan(before), reason: 'theme change not applied');
    expect(
      sent.length,
      lessThanOrEqualTo(before + 2),
      reason: 'the style was re-sent repeatedly: $sent',
    );
    final tail = sent.sublist(before);
    expect(
      tail.map((style) => style['statusBarIconBrightness']).toSet(),
      hasLength(1),
      reason: 'still alternating after the theme settled: $tail',
    );
  });
}
