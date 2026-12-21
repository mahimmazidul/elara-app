import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/theme/system_overlay_style.dart';

/// One writer, one value: the contract behind the top and bottom bars.
///
/// People reported the status and navigation bars strobing on real phones.
/// The cause was three writers of the same system state: a vendored
/// `MaterialApp` re-sent the platform defaults on every rebuild, the AppBar's
/// annotated region carried a style that differed from the root's in the
/// contrast fields, and the root region carried the app's real style. Whose
/// value landed changed from rebuild to rebuild, and the bars showed every
/// disagreement.
///
/// This suite pins both halves of the fix: nothing may set the overlay style
/// imperatively (a new imperative writer is exactly the regression), and every
/// `AnnotatedRegion<SystemUiOverlayStyle>` in the tree must carry the same
/// value from `ElaraSystemUiOverlayStyle.forBrightness`, in light and dark,
/// across rebuilds and a brightness change.
void main() {
  late List<MethodCall> systemCalls;
  const codec = JSONMethodCodec();

  setUp(() {
    systemCalls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(SystemChannels.system.name, (message) async {
      if (message != null) {
        systemCalls.add(codec.decodeMethodCall(message));
      }
      return codec.encodeSuccessEnvelope(null);
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(SystemChannels.system.name, null);
  });

  Widget frame({required Brightness brightness, required Widget child}) {
    return MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        platformBrightness: brightness,
      ),
      child: ElaraSystemUiRegion(
        brightness: brightness,
        child: MaterialApp(
          themeMode: brightness == Brightness.dark
              ? ThemeMode.dark
              : ThemeMode.light,
          theme: ElaraTheme.light(),
          darkTheme: ElaraTheme.dark(),
          home: child,
        ),
      ),
    );
  }

  Widget pageWithBar() {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: const Center(child: Text('body')),
    );
  }

  List<AnnotatedRegion<SystemUiOverlayStyle>> regionsOf(WidgetTester tester) =>
      tester
          .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .toList();

  void expectOneStyleEverywhere(
    WidgetTester tester,
    Brightness brightness,
  ) {
    final expected = ElaraSystemUiOverlayStyle.forBrightness(brightness);
    final regions = regionsOf(tester);
    // The root region and the AppBar's region at minimum.
    expect(regions.length, greaterThanOrEqualTo(2));
    for (final region in regions) {
      expect(region.value, expected);
    }
  }

  testWidgets('light: every region carries the one shared style', (tester) async {
    await tester.pumpWidget(frame(brightness: Brightness.light, child: pageWithBar()));
    await tester.pump();
    expectOneStyleEverywhere(tester, Brightness.light);
    expect(systemCalls, isEmpty,
        reason: 'nothing may set the system-bar style imperatively; the '
            'annotated regions are the one channel.');
  });

  testWidgets('dark: every region carries the one shared style', (tester) async {
    await tester.pumpWidget(frame(brightness: Brightness.dark, child: pageWithBar()));
    await tester.pump();
    expectOneStyleEverywhere(tester, Brightness.dark);
    expect(systemCalls, isEmpty);
  });

  testWidgets('rebuilds and a brightness flip never open a second channel',
      (tester) async {
    await tester.pumpWidget(frame(brightness: Brightness.light, child: pageWithBar()));

    // A rebuild storm of the kind that used to re-send the platform defaults:
    // nested setState ticks, a page push under the bar, and the platform
    // brightness flipping under the app's feet.
    for (var i = 0; i < 3; i++) {
      await tester.pumpWidget(frame(brightness: Brightness.light, child: pageWithBar()));
    }
    expectOneStyleEverywhere(tester, Brightness.light);

    // Mid-flip: the theme animates over 200ms. The contract is not which
    // value wins at t=0.1s; it is that no frame carries two values at once.
    await tester.pumpWidget(frame(brightness: Brightness.dark, child: pageWithBar()));
    await tester.pump(const Duration(milliseconds: 100));
    final mid = regionsOf(tester);
    expect(mid.length, greaterThanOrEqualTo(2));
    for (final region in mid) {
      expect(region.value, mid.first.value,
          reason: 'during the theme animation the regions must still agree');
    }

    await tester.pumpAndSettle();
    expectOneStyleEverywhere(tester, Brightness.dark);

    expect(systemCalls, isEmpty,
        reason: 'every rebuild re-ran the app builder. The moment any code '
            'path answers with an imperative SystemChrome call again, the '
            'bars have two writers and real phones strobe again.');
  });

  testWidgets('no AppBar on screen: the root region still owns the style',
      (tester) async {
    await tester.pumpWidget(frame(
      brightness: Brightness.light,
      child: const Scaffold(body: Center(child: Text('Today'))),
    ));
    await tester.pump();
    final regions = regionsOf(tester);
    expect(regions, isNotEmpty);
    for (final region in regions) {
      expect(region.value, ElaraSystemUiOverlayStyle.forBrightness(Brightness.light));
    }
    expect(systemCalls, isEmpty);
  });
}
