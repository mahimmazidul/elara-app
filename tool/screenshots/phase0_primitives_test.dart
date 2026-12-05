import 'dart:io';
import 'dart:ui' as ui;

import 'package:elara_app/data/date_keys.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/icons.dart';
import 'package:elara_app/widgets/prototype_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const Size _logicalSize = Size(390, 844);
const double _pixelRatio = 3;

final GlobalKey _frameKey = GlobalKey();

String? _findMaterialIcons() {
  final fromEnvironment = Platform.environment['FLUTTER_ROOT'];
  final fromExecutable = Platform.resolvedExecutable.split('/bin/').first;
  final roots = <String>[?fromEnvironment, fromExecutable];
  for (final root in roots) {
    final candidate =
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    if (File(candidate).existsSync()) return candidate;
  }
  return null;
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    loader.addFont(
      File(path).readAsBytes().then((b) => ByteData.view(b.buffer)),
    );
  }
  await loader.load();
}

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 16));
}

Future<void> capture(WidgetTester tester, String name) async {
  final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
    find.byKey(_frameKey),
  );
  debugDisableShadows = false;
  try {
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: _pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('docs/screenshots/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      // ignore: avoid_print
      print('wrote ${file.path} (${(await file.length()) ~/ 1024} KB)');
    });
  } finally {
    debugDisableShadows = true;
  }
}

void main() {
  setUpAll(() async {
    await _loadFont('Hind Siliguri', [
      'assets/fonts/HindSiliguri-Regular.ttf',
      'assets/fonts/HindSiliguri-Medium.ttf',
      'assets/fonts/HindSiliguri-SemiBold.ttf',
      'assets/fonts/HindSiliguri-Bold.ttf',
    ]);
    await _loadFont('Newsreader', [
      'assets/fonts/Newsreader-Regular.ttf',
      'assets/fonts/Newsreader-Medium.ttf',
      'assets/fonts/Newsreader-SemiBold.ttf',
      'assets/fonts/Newsreader-Bold.ttf',
    ]);
    final icons = _findMaterialIcons();
    if (icons == null) {
      throw StateError(
        'MaterialIcons-Regular.otf not found. Set FLUTTER_ROOT to the Flutter '
        'SDK, or run `flutter precache --universal`.',
      );
    }
    await _loadFont('MaterialIcons', [icons]);
  });

  testWidgets('screenshots phase 0 primitives', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.physicalSize = _logicalSize;
    tester.view.devicePixelRatio = 1;

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ElaraTheme.light(phaseKey: 'follicular'),
        home: RepaintBoundary(key: _frameKey, child: _PrimitiveShowcase()),
      ),
    );
    await settle(tester);
    await capture(tester, 'phase-0-primitives');
  });
}

class _PrimitiveShowcase extends StatefulWidget {
  const _PrimitiveShowcase();

  @override
  State<_PrimitiveShowcase> createState() => _PrimitiveShowcaseState();
}

class _PrimitiveShowcaseState extends State<_PrimitiveShowcase> {
  String _segment = 'day';

  @override
  Widget build(BuildContext context) {
    final tokens = context.elara;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            Text(
              'Shared primitives',
              style: context.type.displayHeading(tokens.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'The building blocks every screen is composed from.',
              style: context.type.subtitle(tokens.textSecondary),
            ),
            const SizedBox(height: 32),
            ProtoSegmented<String>(
              value: _segment,
              onChanged: (v) => setState(() => _segment = v),
              options: const [
                (value: 'day', label: 'Day', icon: null),
                (value: 'week', label: 'Week', icon: null),
                (value: 'cycle', label: 'Cycle', icon: null),
              ],
            ),
            const SizedBox(height: 24),
            ProtoField(
              label: 'Phase',
              hint: 'Where the cycle is, with its window of uncertainty.',
              children: const Wrap(
                spacing: 8,
                children: [
                  ProtoChip(label: 'Follicular', selected: true),
                  ProtoChip(label: 'Ovulatory'),
                  ProtoChip(label: 'Luteal'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ProtoField(
              label: 'Next period',
              hint: 'A range, never a single confident date.',
              group: true,
              children: const Wrap(
                spacing: 8,
                children: [
                  ProtoChip(
                    label: 'In 9 days',
                    selected: true,
                    icon: ElaraIcons.calendar,
                  ),
                  ProtoChip(label: 'Pick a date', icon: ElaraIcons.editDate),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ProtoField(
              label: 'When it started',
              hint: 'Tap to choose a recent date.',
              children: ProtoDatePicker(
                direction: 'past',
                value: dateKey(
                  DateTime.now().subtract(const Duration(days: 9)),
                ),
                onChanged: (_) {},
              ),
            ),
            const SizedBox(height: 16),
            ProtoAutoHeight(
              child: ProtoSheet(
                open: true,
                onClose: () {},
                title: 'Care tonight',
                subtitle: 'General guidance for this phase.',
                children: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    ProtoChip(label: 'Company', selected: true),
                    SizedBox(height: 8),
                    ProtoChip(label: 'Quiet'),
                    SizedBox(height: 8),
                    ProtoChip(label: 'Gentle movement', icon: ElaraIcons.care),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
