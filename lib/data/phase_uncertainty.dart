/// What each phase's estimate actually rests on, for the "How sure is this?"
/// sheet.
///
/// This is deliberately *not* the phase guide. The guide is advice ("rest more,
/// go gently"); this is the evidence for the day the app is naming - one
/// paragraph per phase about how firm that particular label is and what would
/// make it firmer. Keeping the two separate matters: a guide that drifts into
/// provenance, or a provenance note that drifts into advice, stops being
/// useful at the job it was written for.
class PhaseUncertainty {
  const PhaseUncertainty({
    required this.headline,
    required this.detail,
    required this.sharpen,
  });

  /// One line on how confident this phase can be, in plain words.
  final String headline;

  /// What the label rests on, specific to this phase.
  final String detail;

  /// What would narrow it - the one thing worth recording.
  final String sharpen;

  /// Returns null for a phase key Elara does not know, so the sheet can fall
  /// back to the generic explanation rather than inventing a claim.
  static PhaseUncertainty? forPhase(String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return const PhaseUncertainty(
          headline: 'Usually the most certain of the four.',
          detail:
              'A period start is something you recorded, so the first days '
              'after one are read from a date rather than a prediction. '
              'Certainty fades toward the end of the bleeding days, because '
              'the app is guessing where the period stops as much as where '
              'the next one begins.',
          sharpen:
              'Recording the last day of bleeding as well as the first is what '
              'stops the tail of this phase stretching.',
        );
      case 'follicular':
        return const PhaseUncertainty(
          headline: 'Fairly certain, and it widens as it goes.',
          detail:
              'The start is anchored to a real recorded date. The end is not: '
              'it depends on when ovulation happens, and that is the estimate '
              'most likely to move. A steady cycle length keeps this phase '
              'firm, and an irregular history makes it the first thing to '
              'stretch.',
          sharpen:
              'Tracking discharge changes or an LH test result gives this '
              'phase a real endpoint instead of an inferred one.',
        );
      case 'ovulatory':
        return const PhaseUncertainty(
          headline: 'The least certain of the four. Treat it as a guess.',
          detail:
              'A calendar estimates ovulation by counting backwards from the '
              'next period, not by detecting it. No recorded date tells Elara '
              'that ovulation happened, so this window is inference resting on '
              'inference. It is also the phase most sensitive to one missed '
              'entry, because a late period moves it by a whole week.',
          sharpen:
              'Basal temperature, an LH test, or discharge changes are the only '
              'things that actually place this day. Without one of them, the '
              'window is honest but wide.',
        );
      case 'luteal':
        return const PhaseUncertainty(
          headline: 'Usually steadier than the phases before it.',
          detail:
              'This phase runs from ovulation to the next period, and its '
              'length is the most consistent part of a cycle - so once the '
              'window has started, there is less to get wrong. The doubt sits '
              'at the start of it, inherited from the ovulation estimate, '
              'rather than in the days themselves.',
          sharpen:
              'A regular history of period starts is what makes this phase '
              'predictable, so the record matters more here than any single '
              'symptom.',
        );
      default:
        return null;
    }
  }
}
