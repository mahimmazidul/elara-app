import 'package:elara_app/services/notification_service.dart';
import 'package:elara_core/elara_core.dart' as core;
import 'package:flutter_test/flutter_test.dart';

/// The text of the daily briefing, which lands on a lock screen.
///
/// The punctuation is the point: the action title and the food line are two
/// sentences, and without the full stop between them they run together into one
/// diformed sentence. The rule is asserted rather than trusted, because the
/// text is built in the scheduling path, where a widget test cannot reach it.
void main() {
  core.ActionResult action({
    List<core.ActionCard> cards = const [],
    List<String> foods = const [],
  }) => core.ActionResult(
    conversationScore: 5,
    romanceScore: 5,
    foodSuggestions: foods,
    cards: cards,
  );

  group('briefingBody', () {
    test('ends the action title with a full stop before the food line', () {
      final body = NotificationService.briefingBody(
        action(
          cards: const [
            core.ActionCard(
              title: 'Put supplies where she will find them',
              body: '',
            ),
          ],
          foods: const ['Chai'],
        ),
      );

      expect(
        body,
        'Put supplies where she will find them. chai could be a kind idea.',
      );
    });

    test('a food phrase keeps its spelling but loses its leading capital', () {
      // The food sits inside the second sentence, so a title-cased phrase must
      // come down to sentence case: "A varied diet" -> "a varied diet".
      final body = NotificationService.briefingBody(
        action(
          cards: const [
            core.ActionCard(title: 'Make time to connect', body: ''),
          ],
          foods: const ['A varied diet'],
        ),
      );

      expect(body, 'Make time to connect. a varied diet could be a kind idea.');
    });

    test('a title without a food line still ends as a sentence', () {
      final body = NotificationService.briefingBody(
        action(
          cards: const [
            core.ActionCard(title: 'Make rest the easy option', body: ''),
          ],
        ),
      );

      expect(body, 'Make rest the easy option.');
    });

    test('no cards falls back to the check-in line', () {
      final body = NotificationService.briefingBody(action());

      expect(body, 'A quiet check-in might be welcome today.');
    });

    test('a missing action says the phase could not be classified', () {
      expect(
        NotificationService.briefingBody(null),
        'No guidance for today — the phase could not be classified.',
      );
    });

    test('the text never carries a score out of ten', () {
      final body = NotificationService.briefingBody(
        action(
          cards: const [
            core.ActionCard(title: 'Ask one specific question', body: ''),
          ],
          foods: const ['Dates'],
        ),
      );

      expect(body, isNot(contains('/10')));
      expect(body, isNot(contains('score')));
    });
  });
}
