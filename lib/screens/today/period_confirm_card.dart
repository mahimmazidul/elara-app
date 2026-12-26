import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../providers/settings_provider.dart';
import '../../theme/elara_theme.dart';
import '../../utils/date_format.dart';
import '../../utils/voice.dart';
import '../../widgets/icons.dart';
import '../../widgets/primitives.dart';

/// "Did her period start?" - the question the app never used to ask.
///
/// Until this card existed, the only way a period became real was for someone
/// to go to the Calendar and add it by hand. The forecast, meanwhile, kept
/// counting from the last *recorded* start and said "0 days" on the day it
/// expected bleeding. Two consequences:
///
///  * the estimate was never corrected by reality, because the app had no idea
///    whether the bleeding it predicted had happened; and
///  * on the due day the screen told her nothing she could act on, while the
///    thing it actually needed was one answer.
///
/// This is the pattern every cycle tracker uses and the reason they are
/// accurate at all: on the day the forecast lands, ask. "Yes, it started"
/// records today as a start (which is what makes the next estimate better).
/// "Not yet" changes nothing in the database - it only dismisses the card for
/// today, and the hero starts saying "N days late", which is the truth.
///
/// The card shows only when the app is predicting and the estimate is due, so
/// a paused, pregnant or contraception state never sees it.
class PeriodConfirmCard extends StatefulWidget {
  const PeriodConfirmCard({super.key});

  /// Whether the card should be on screen at all.
  ///
  /// Due today, or late, and nothing recorded since the last start. Off by a
  /// day either way is deliberate: asking the day before is noise, and asking
  /// in the past is pointless.
  static bool shouldShow({
    required int daysUntilNextPeriod,
    required bool predicting,
  }) {
    return predicting && daysUntilNextPeriod <= 0;
  }

  /// Whether the owed answer is still owed - which is what decides if the card
  /// is *drawn*, as opposed to whether it would be correct to draw it.
  ///
  /// It was being drawn every day from the due date onward, forever: the only
  /// way it went away was a session-local "Not yet", so it came back the next
  /// time the app opened, and twelve days late she was still being asked the
  /// same question over a red hero that already said "12 days late". A question
  /// you have answered, or one you have watched go unanswered for a week, is no
  /// longer a question - it is a nag.
  ///
  /// The window is the due day and the three days after it. Past that, the hero
  /// saying "N days late" is the whole truth, and setting a start from the
  /// calendar is the deliberate action.
  static const int owedDays = 3;

  /// How long an accepted "Not yet" is trusted before the app asks again.
  ///
  /// The three-day window was the fix for a card that asked every day forever.
  /// Taken literally, that fix also throws the answer away: after day three the
  /// app stops listening to something she actually told it, and a period that is
  /// now three weeks late is being described by a model with no input at all.
  /// Checking back once a week keeps the observation current without becoming a
  /// nag - and it only ever re-asks someone who answered in the first place, which
  /// is the distinction the report was really about.
  static const int reAskAfterDays = 7;

  /// [answeredOn] is the day she last said "Not yet" about *this* estimate, or
  /// null when she never has. [today] is injectable so the rule is testable.
  static bool owed({
    required int daysUntilNextPeriod,
    required bool predicting,
    DateTime? answeredOn,
    DateTime? today,
  }) {
    if (!shouldShow(
      daysUntilNextPeriod: daysUntilNextPeriod,
      predicting: predicting,
    )) {
      return false;
    }
    final day = dateOnly(today ?? DateTime.now());
    // Answered already today: it is not owed twice in one day, and it used to be
    // asked again on every relaunch because the dismissal lived in widget state.
    if (answeredOn != null && !dateOnly(answeredOn).isBefore(day)) return false;
    if (daysUntilNextPeriod >= -owedDays) return true;
    // Past the window: never-answered people are left alone, exactly as before.
    if (answeredOn == null) return false;
    // An answer she gave is kept live by asking again a week later.
    return daysBetween(answeredOn, day) >= reAskAfterDays;
  }

  @override
  State<PeriodConfirmCard> createState() => _PeriodConfirmCardState();
}

class _PeriodConfirmCardState extends State<PeriodConfirmCard> {
  /// Dismissed for this session with "Not yet". The durable record of the same
  /// answer is written by [_sayNotYet]; this only stops the card repainting
  /// before the write lands.
  bool _notYet = false;
  bool _busy = false;

  /// "Not yet" used to change nothing at all - the answer went out of the app
  /// with the widget. It is now an observation: she has stated that on this date
  /// there was no bleeding, against this estimate. That is the only thing that
  /// can distinguish "late but unasked" from "late and confirmed", and the app
  /// has been guessing which one it is.
  Future<void> _sayNotYet() async {
    final settings = context.read<SettingsProvider>();
    final result = context.read<PredictionProvider>().result;
    setState(() => _busy = true);
    if (result != null) {
      await settings.markPeriodAbsent(
        on: dateOnly(DateTime.now()),
        about: result.nextPeriodDate,
      );
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notYet = true;
    });
  }

  Future<void> _logToday() async {
    final cycles = context.read<CycleProvider>();
    final prediction = context.read<PredictionProvider>();
    setState(() => _busy = true);
    final today = dateOnly(DateTime.now());
    final saved = await cycles.addCycle(startDate: today);
    // A forecast is only as good as the history behind it, so a new start is
    // exactly the moment to recompute rather than wait for the next app open.
    if (saved != null) await prediction.refresh();
    if (!mounted) return;
    setState(() => _busy = false);
    final message = saved != null
        ? 'Recorded. The estimate will use this date from now on.'
        : (cycles.lastError ?? 'Could not record that.');
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  /// The day she last said "Not yet" about the estimate currently on screen, or
  /// null. Null covers both "never answered" and "answered a different cycle",
  /// which is the expiry rule in `SettingsProvider.periodAbsentAsOf`.
  DateTime? _attested(BuildContext context) {
    final result = context.read<PredictionProvider>().result;
    if (result == null) return null;
    final on = context.read<SettingsProvider>().periodAbsentAsOf(
      result.nextPeriodDate,
    );
    if (on == null) return null;
    return dateOnly(on).isBefore(dateOnly(DateTime.now())) ? on : null;
  }

  @override
  Widget build(BuildContext context) {
    if (_notYet) return const SizedBox.shrink();
    final tokens = context.elara;
    final type = context.type;
    final today = dateOnly(DateTime.now());
    // `read`, not `watch`: Today already watches this provider above the card, so
    // the card is rebuilt whenever the result changes, and a second dependency
    // here only widens the subtree that repaints mid-scroll - the reason
    // today_screen narrows its own reads to avoid.
    final result = context.read<PredictionProvider>().result;
    final estimate = result == null ? today : dateOnly(result.nextPeriodDate);
    final late = estimate.isBefore(today);

    return ProtoCard(
      // The same raised card as the rest of the page: this is the most
      // important thing on the screen today, so it should not look like a
      // notice pinned to the edge of it.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.phaseFill('menstrual').withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  ElaraIcons.drop,
                  size: 20,
                  color: tokens.phaseText('menstrual'),
                ),
              ),
              const SizedBox(width: ElaraSpacing.md),
              Expanded(
                child: Text(
                  Voice.current.periodStartedQuestion,
                  style: type.displayHeading(tokens.textPrimary, size: 21),
                ),
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.sm),
          Text(
            // Why we are asking, in one line. Not "we need data" - she is not
            // doing the app a favour, she is telling it something it cannot see.
            //
            // The date is the estimate, and it used to be `today`. On the due day
            // those are the same date, which is how it went unnoticed; one day
            // later the card was claiming 25 December was the estimate while the
            // hero twenty pixels above it said 24 December and "1 day late". The
            // screenshot caught it, not the tests.
            'Elara can only count days; it cannot see what happened. '
            '${late ? 'It expected one on ${formatDayMonth(estimate)}.' : '${formatDayMonth(today)} is the estimated start.'} Telling '
            'it the real one is what makes the next estimate better.',
            style: type.caption(tokens.textSecondaryStrong, size: 13.5),
          ),
          // When this card is back a week after she answered, it opens by
          // acknowledging that answer instead of pretending the question is new.
          if (_attested(context) != null) ...[
            const SizedBox(height: ElaraSpacing.sm),
            Text(
              'You said on ${formatDayMonth(_attested(context)!)} it had not '
              'started. Elara can only count days, so it is asking again.',
              style: type.caption(tokens.textSecondaryStrong, size: 13.5),
            ),
          ],
          const SizedBox(height: ElaraSpacing.lg),
          // The row of equal halves was the bug behind "Yes, it / started" on
          // a 393dp phone: "Yes, it started" plus its droplet glyph could not
          // fit in half a card, so the label wrapped onto two lines inside a
          // button fixed at 52dp and the text spilled out of the pill.
          //
          // A positive action gets the width its words need and the negation
          // gets what is left - which is the right hierarchy anyway. "Yes, it
          // started" is the answer the card exists to collect; "Not yet" is
          // the deferral and reads fine in a third.
          Row(
            children: [
              Expanded(
                flex: 5,
                child: ProtoButton(
                  full: true,
                  variant: ProtoButtonVariant.primary,
                  icon: ElaraIcons.drop,
                  onPressed: _busy ? null : _logToday,
                  // Scaled to fit, never clipped and never wrapped.
                  //
                  // Two attempts got this wrong before. `softWrap: false` with
                  // `overflow: visible` ran the label past the pill's rounded
                  // edge ("Yes, it starte"); widening the flex to 5:4 then hit
                  // the other failure - the text wrapped, `maxLines: 1` kept the
                  // first line, and the button read "Yes, it", losing the word
                  // the whole card is about. Neither shows in a source review.
                  //
                  // `FittedBox` gives the label unbounded width, so it lays out
                  // on one line at its natural size and is then scaled down to
                  // whatever the pill can hold. The words are always all there.
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Yes, it started',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: ElaraSpacing.sm),
              Expanded(
                flex: 4,
                child: ProtoButton(
                  full: true,
                  variant: ProtoButtonVariant.secondary,
                  onPressed: _busy ? null : _sayNotYet,
                  child: const Text(
                    'Not yet',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
