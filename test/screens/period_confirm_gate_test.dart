import 'package:elara_app/screens/today/period_confirm_card.dart';
import 'package:flutter_test/flutter_test.dart';

/// When the app is allowed to ask "has her period started?".
///
/// Reported from the phone, twelve days late: "in luteral asking for period?"
/// The card was on screen every single day from the due date onward, because
/// `shouldShow` was `daysUntilNextPeriod <= 0` with no lower bound and the only
/// dismissal was session-local. It came back on the next launch, every launch,
/// over a hero that already said "12 days late". A question you have answered -
/// or one that has gone unanswered for a week - is not a question.
void main() {
  test('asks on the due day and the three days after', () {
    for (final days in [0, -1, -2, -3]) {
      expect(
        PeriodConfirmCard.owed(daysUntilNextPeriod: days, predicting: true),
        isTrue,
        reason: 'the answer is still owed $days days from the estimate',
      );
    }
  });

  test('stops asking after three days late', () {
    for (final days in [-4, -7, -12, -30]) {
      expect(
        PeriodConfirmCard.owed(daysUntilNextPeriod: days, predicting: true),
        isFalse,
        reason:
            'still asking $days days late - the hero already says how late it '
            'is, and the card had become a nag',
      );
    }
  });

  test('never asks before the estimate lands', () {
    for (final days in [1, 5, 20]) {
      expect(
        PeriodConfirmCard.owed(daysUntilNextPeriod: days, predicting: true),
        isFalse,
      );
    }
  });

  test('never asks while the app is not predicting', () {
    // Paused, pregnant, on hormonal contraception: there is no forecast for the
    // question to be about.
    for (final days in [0, -1, -10]) {
      expect(
        PeriodConfirmCard.owed(daysUntilNextPeriod: days, predicting: false),
        isFalse,
      );
    }
  });

  test('does not ask twice in the day she answered', () {
    // The dismissal was session-local, so force-quitting and reopening the app
    // re-asked a question answered five minutes ago.
    final today = DateTime(2026, 12, 25);
    for (final days in [0, -1, -2, -3]) {
      expect(
        PeriodConfirmCard.owed(
          daysUntilNextPeriod: days,
          predicting: true,
          answeredOn: today,
          today: today,
        ),
        isFalse,
        reason: 'she said "not yet" today; asking again today is a bug',
      );
    }
  });

  test('checks back a week after an answer, and only after an answer', () {
    // The report that capped asking at three days was about a card that asked
    // every day forever. The fix also discarded the answer she had given: past
    // day three the app kept describing her body from the model alone, with a
    // "not yet" it had already collected sitting in nothing at all.
    final answered = DateTime(2026, 12, 18);
    final weekLater = DateTime(2026, 12, 25);

    // Never answered, well past the window: left alone, exactly as before.
    for (final days in [-4, -7, -12, -30]) {
      expect(
        PeriodConfirmCard.owed(
          daysUntilNextPeriod: days,
          predicting: true,
          answeredOn: null,
          today: weekLater,
        ),
        isFalse,
        reason: 'someone who ignored the card is not chased by it',
      );
    }

    // Answered six days ago: still too soon, and the nag stays fixed.
    expect(
      PeriodConfirmCard.owed(
        daysUntilNextPeriod: -10,
        predicting: true,
        answeredOn: DateTime(2026, 12, 19),
        today: weekLater,
      ),
      isFalse,
      reason: 'a daily re-ask is what the report was about',
    );

    // Answered a week ago, twelve days late: the observation is stale, so ask.
    expect(
      PeriodConfirmCard.owed(
        daysUntilNextPeriod: -12,
        predicting: true,
        answeredOn: answered,
        today: weekLater,
      ),
      isTrue,
      reason:
          'a kept answer has to be refreshed or it silently becomes a guess',
    );
  });
}
