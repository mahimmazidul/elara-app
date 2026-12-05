import 'package:elara_app/data/models/climate_snapshot.dart';
import 'package:elara_app/models/elara_result.dart';
import 'package:elara_app/screens/today/proto_hero.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/cycle_dial.dart';
import 'package:elara_core/elara_core.dart' as core;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

ElaraResult _fixture() {
  final predicted = DateTime(2026, 12, 11);
  final prediction = core.PredictionResult(
    predictedDate: predicted,
    cycleLength: 28,
    confidence: 0.8,
    windowDays: 2,
    contributingEngines: [
      core.EngineOutput(
        engineName: 'mean',
        predictedDate: predicted,
        predictedLength: 28,
        confidence: 0.8,
        windowDays: 2,
      ),
    ],
  );
  final phase = core.PhaseResult(
    phase: core.CyclePhase.lutealLate,
    phaseDay: 8,
    cycleDay: 22,
    ovulationDay: 14,
    fertileWindow: core.DateRange(
      DateTime(2026, 11, 26),
      DateTime(2026, 11, 30),
    ),
    isFertile: false,
    lutealSubphase: core.LutealSubphase.late,
    daysUntilPeriod: 7,
    daysUntilOvulation: -8,
  );
  final environment = ClimateSnapshot(
    date: DateTime(2026, 12, 4),
    temperature: 27,
    humidity: 80,
    heatIndex: 31,
    sunshineHours: 6,
    pm25: 46,
    aqiCategory: 'moderate',
  );
  return ElaraResult(
    prediction: prediction,
    environment: environment,
    generatedAt: DateTime(2026, 12, 4),
    phase: phase,
  );
}

void main() {
  testWidgets('CycleDial renders the today state and explores on drag', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ElaraTheme.light(phaseKey: 'luteal'),
        home: Scaffold(
          body: Center(child: CycleDial(result: _fixture())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your cycle'), findsOneWidget);
    expect(find.text('Day 22 of 28'), findsOneWidget);
    expect(find.text('Period in about'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('Drag the ring to explore'), findsOneWidget);

    final ring = find.bySemanticsLabel('Explore cycle day');
    final centre = tester.getCenter(ring);
    await tester.tapAt(centre + const Offset(70, 0));
    await tester.pumpAndSettle();

    expect(find.text('Exploring cycle day'), findsOneWidget);
  });

  testWidgets('ProtoHero renders the explorable dial on the hero panel', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ElaraTheme.light(phaseKey: 'luteal'),
        home: Scaffold(
          body: Center(
            child: ProtoHero(
              result: _fixture(),
              phaseKey: 'luteal',
              phaseLabel: 'Luteal',
              historyNotes: const [],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Your cycle'), findsOneWidget);
    expect(find.text('Day 22 of 28'), findsOneWidget);
    expect(find.text('Period in about'), findsOneWidget);
    expect(find.text('Next period estimate'), findsOneWidget);
  });
}
