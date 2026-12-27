import 'package:elara_app/screens/today/care_suggestions.dart';
import 'package:elara_app/services/care_recommender.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:elara_app/widgets/primitives.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The solid/dashed card language of the care suggestions.
///
/// The frame carries the message: a suggestion grounded in something she said
/// is a solid card, an estimate is a dashed one. That distinction is the whole
/// point of the care system, so it is asserted here rather than left to the
/// eye, in both directions - a grounded card must not be drawn dashed, and an
/// estimate must not be drawn solid.
void main() {
  CareSuggestion suggestion({
    required CareBasis basis,
    String title = 'Offer to make something she likes',
    String body = 'A warm meal, made without being asked, lands differently.',
  }) => CareSuggestion(
    title: title,
    body: body,
    basis: basis,
    kind: CareKind.gesture,
  );

  Future<void> pump(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a suggestion she said is a solid card, not a dashed one', (
    tester,
  ) async {
    await pump(
      tester,
      CareCard(suggestion: suggestion(basis: CareBasis.herPreference)),
    );

    expect(tester.takeException(), isNull);
    // Solid: the filled glass panel, and not the dashed wrapper.
    expect(find.byType(ElaraGlass), findsOneWidget);
    expect(find.byType(DashedCard), findsNothing);

    expect(find.text('Offer to make something she likes'), findsOneWidget);
    expect(
      find.text('A warm meal, made without being asked, lands differently.'),
      findsOneWidget,
    );
  });

  testWidgets('an estimate is a dashed card, not a solid one', (tester) async {
    await pump(
      tester,
      CareCard(suggestion: suggestion(basis: CareBasis.phase)),
    );

    expect(tester.takeException(), isNull);
    // Dashed: the dashed wrapper, and not the filled glass panel.
    expect(find.byType(ElaraGlass), findsNothing);
    expect(find.byType(DashedCard), findsOneWidget);
  });

  testWidgets('both states label where the suggestion came from', (
    tester,
  ) async {
    await pump(
      tester,
      Column(
        children: [
          CareCard(suggestion: suggestion(basis: CareBasis.herPreference)),
          const SizedBox(height: 8),
          CareCard(suggestion: suggestion(basis: CareBasis.phase)),
        ],
      ),
    );

    // The chip is the basis's own label, which is compile-time voice: in her
    // build the record is hers, so it credits her with saying it.
    expect(find.text(CareBasis.herPreference.label), findsOneWidget);
    expect(find.text('From the phase estimate'), findsOneWidget);
  });
}
