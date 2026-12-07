import 'package:elara_app/data/medical_content.dart';
import 'package:elara_app/screens/medical/medical_screen.dart';
import 'package:elara_app/screens/medical/medical_topic_screen.dart';
import 'package:elara_app/theme/elara_theme.dart';
import 'package:material_ui/material_ui.dart';

import 'test_scroll_behavior.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget tests for the §11 redesigned Health information screens.
///
/// These are static-content screens (no providers), so the tests render them
/// directly under the Elara theme and assert the prototype-language structure
/// renders without crashing.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ElaraTheme.light(),
        scrollBehavior: const NoOverscrollScrollBehavior(),
        home: Scaffold(
          body: SafeArea(
            child: SizedBox(
              height: 800,
              width: double.infinity,
              child: screen,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('Medical screen', () {
    testWidgets('renders the disclaimer and topic list without crashing', (
      tester,
    ) async {
      await pump(tester, const MedicalScreen());

      expect(tester.takeException(), isNull);
      // ProtoSectionHeader headline.
      expect(find.text('Health information'), findsOneWidget);
      // The ProtoGroup label (ElaraOverline uppercases it).
      expect(find.text('TOPICS'), findsOneWidget);
      // Every topic title renders as a row.
      for (final topic in medicalTopics) {
        expect(find.text(topic.title), findsOneWidget);
      }
      // The sources-checked footer sits at the bottom of the list. ListView
      // lazy-builds only visible children, so scroll well past the fold to
      // force the deep content to build before searching.
      for (var i = 0; i < 4; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pumpAndSettle();
      }
      expect(
        find.textContaining('Sources checked $medicalSourcesChecked'),
        findsOneWidget,
      );
    });
  });

  group('Medical topic screen', () {
    testWidgets('renders a topic with sections and sources', (
      tester,
    ) async {
      final topic = medicalTopics.first;
      await pump(tester, MedicalTopicScreen(topic: topic));

      expect(tester.takeException(), isNull);
      // ProtoSectionHeader title + subtitle.
      expect(find.text(topic.title), findsOneWidget);
      expect(find.text(topic.summary), findsOneWidget);
      // The when-to-seek block sits below the body, so scroll down to force
      // ListView to build it before searching.
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('When to see a clinician'), findsOneWidget);
      // The sources group label (ElaraOverline uppercases it).
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text('SOURCES'), findsOneWidget);
      // Every source label renders.
      for (final source in topic.sources) {
        expect(find.text(source.label), findsOneWidget);
      }
    });

    testWidgets('renders an urgent note when the topic has one', (
      tester,
    ) async {
      final topic = medicalTopics.firstWhere((t) => t.urgentNote != null);
      await pump(tester, MedicalTopicScreen(topic: topic));

      expect(tester.takeException(), isNull);
      expect(find.text(topic.urgentNote!), findsOneWidget);
    });
  });
}
