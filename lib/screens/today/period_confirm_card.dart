import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/date_keys.dart';
import '../../providers/cycle_provider.dart';
import '../../providers/prediction_provider.dart';
import '../../theme/elara_theme.dart';
import '../../utils/date_format.dart';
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

  @override
  State<PeriodConfirmCard> createState() => _PeriodConfirmCardState();
}

class _PeriodConfirmCardState extends State<PeriodConfirmCard> {
  /// Dismissed for this session with "Not yet". Not persisted: tomorrow it is
  /// still true that she has not said yes, and the hero says "1 day late".
  bool _notYet = false;
  bool _busy = false;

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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_notYet) return const SizedBox.shrink();
    final tokens = context.elara;
    final type = context.type;
    final today = dateOnly(DateTime.now());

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
                  'Has her period started?',
                  style: type.displayHeading(tokens.textPrimary, size: 21),
                ),
              ),
            ],
          ),
          const SizedBox(height: ElaraSpacing.sm),
          Text(
            // Why we are asking, in one line. Not "we need data" - she is not
            // doing the app a favour, she is telling it something it cannot see.
            'Elara can only count days; it cannot see what happened. '
            '${formatDayMonth(today)} is the estimated start. Telling it the '
            'real one is what makes the next estimate better.',
            style: type.caption(tokens.textSecondaryStrong, size: 13.5),
          ),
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
                flex: 3,
                child: ProtoButton(
                  full: true,
                  variant: ProtoButtonVariant.primary,
                  icon: ElaraIcons.drop,
                  onPressed: _busy ? null : _logToday,
                  // One line, whatever the width: the pill is a fixed
                  // height and a wrapped label spills out of it.
                  child: const Text(
                    'Yes, it started',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                  ),
                ),
              ),
              const SizedBox(width: ElaraSpacing.sm),
              Expanded(
                flex: 2,
                child: ProtoButton(
                  full: true,
                  variant: ProtoButtonVariant.secondary,
                  onPressed: _busy
                      ? null
                      : () => setState(() => _notYet = true),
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
