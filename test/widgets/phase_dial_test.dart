import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/utils/moon_phase.dart';
import 'package:elara_app/widgets/phase_dial.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The dial replaced a filled disc that repeated the phase chip above it.
///
/// What it has to get right is the thing a disc cannot say: where today sits in
/// the cycle, and — just as important — that a missing phase is a state of its
/// own rather than a cycle at zero.
void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget dial, {
    double textScale = 1.0,
    Size size = const Size(390, 844),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(body: Center(child: dial)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));
  }

  testWidgets('reads out the phase, the day and the cycle length',
      (tester) async {
    await pump(
      tester,
      const PhaseDial(
        label: 'Ovulatory',
        phaseKey: 'ovulatory',
        cycleDay: 10,
        cycleLength: 30,
        fill: Color(0xFF8B92E8),
      ),
    );

    expect(find.text('Ovulatory'), findsOneWidget);
    expect(find.text('Day 10 of 30'), findsOneWidget);
  });

  testWidgets('carries one spoken label rather than three fragments',
      (tester) async {
    await pump(
      tester,
      const PhaseDial(
        label: 'Ovulatory',
        phaseKey: 'ovulatory',
        cycleDay: 10,
        cycleLength: 30,
        fill: Color(0xFF8B92E8),
      ),
    );

    expect(
      find.bySemanticsLabel('Ovulatory, day 10 of 30'),
      findsOneWidget,
    );
  });

  testWidgets('an unknown phase says so instead of drawing a sweep',
      (tester) async {
    await pump(
      tester,
      const PhaseDial(
        label: 'Unclassified',
        phaseKey: 'unknown',
        fill: Color(0xFF9AA0A6),
      ),
    );

    expect(find.text('Unclassified'), findsOneWidget);
    expect(find.textContaining('Day'), findsNothing);
    expect(
      find.bySemanticsLabel('Unclassified. No phase for today.'),
      findsOneWidget,
    );
  });

  testWidgets('a long label and 2x text still fit the page', (tester) async {
    await pump(
      tester,
      const PhaseDial(
        label: 'Unclassified',
        phaseKey: 'unknown',
        cycleDay: 12,
        cycleLength: 31,
        fill: Color(0xFF9AA0A6),
      ),
      textScale: 2.0,
      size: const Size(320, 800),
    );

    expect(tester.takeException(), isNull);
    final dial = tester.getSize(find.byType(PhaseDial));
    expect(dial.width, lessThanOrEqualTo(320));
  });

  group('the dial shows the real Moon, not the cycle position', () {
    tearDown(() => PhaseDial.moonOverride = null);

    test('it reads the Moon at the date it is given', () {
      // 2024-09-03 is two days before a new moon, and 2024-09-18 is just past
      // full. The dial must agree with what the lunar strip under it shows.
      final beforeNew = PhaseDial.moonFractionFor(
        'unknown',
        on: DateTime.utc(2024, 9, 3, 12),
      );
      expect(beforeNew, anyOf(lessThan(0.03), greaterThan(0.97)));

      final pastFull = PhaseDial.moonFractionFor(
        'unknown',
        on: DateTime.utc(2024, 9, 18, 12),
      );
      expect(pastFull, closeTo(0.5, 0.05));
    });

    test('the same date gives the same moon whatever the phase key is', () {
      final on = DateTime.utc(2026, 6, 20, 12);
      final keys = ['menstrual', 'follicular', 'ovulatory', 'luteal'];
      final fractions =
          keys.map((k) => PhaseDial.moonFractionFor(k, on: on)).toSet();
      expect(fractions, hasLength(1),
          reason: 'the phase label must not change the moon');
    });

    test('it still matches MoonPhase, which is the single source of truth',
        () {
      for (var d = 0; d < 60; d++) {
        final on = DateTime.utc(2026, 1, 1, 12).add(Duration(days: d));
        expect(
          PhaseDial.moonFractionFor('unknown', on: on),
          MoonPhase.forDate(on).phaseFraction,
        );
      }
    });

    test('the override seam works, so widget tests stay deterministic', () {
      PhaseDial.moonOverride = 0.31;
      expect(PhaseDial.moonFractionFor('unknown'), 0.31);
      PhaseDial.moonOverride = null;
      expect(PhaseDial.moonFractionFor('unknown'), isNot(0.31));
    });
  });
}
