import '../app_info.dart';
import '../data/her_voice.dart';

/// The screen chrome in the voice of the release that is running.
///
/// Two applications are built from this tree: `partner`, which is a record one
/// person keeps about another, and `herself`, which is a woman's own record. The
/// difference is not a setting. It is decided when the APK is compiled
/// ([AppInfo.audience]), which is why the strings live here as named fields on
/// one class with two const instances rather than as a lookup with a fallback: a
/// field that nobody wrote is a compile error, and a fallback in this direction
/// means a woman reading about herself in the third person on her own phone.
///
/// `test/content/voice_test.dart` enforces the frame in both directions, and it
/// reads this file instead of the screens - which is also why the strings moved
/// out of `lib/screens`. The screens draw; this says what they say.
class Voice {
  const Voice({
    required this.isHerself,
    required this.periodStartedQuestion,
    required this.careSuggestionsEmpty,
    required this.notePrompt,
    required this.foodIdeasCaption,
    required this.provenanceLegend,
    required this.suggestionNotForecast,
    required this.quietSourceLine,
    required this.contraceptionPausedTitle,
    required this.contraceptionLogStillWorks,
    required this.notesPageSubtitle,
    required this.preferencesSubtitle,
    required this.herListHeadline,
    required this.herListBody,
    required this.herListAddLabel,
    required this.observationsBody,
    required this.editorHerAnswerTitle,
    required this.editorHerAnswerBody,
    required this.editorObservationBody,
    required this.observationFactLine,
    required this.insightsEyebrow,
    required this.insightsFooter,
    required this.dayDetailNothingPlanned,
    required this.remindersSubtitle,
    required this.reminderSuggestionDinner,
    required this.symptomsSubtitle,
    required this.symptomEditorNote,
    required this.medicalDisclaimer,
    required this.weatherAirQuality,
    required this.privacyWeatherRow,
    required this.statedCountTemplate,
    required this.noticedCountTemplate,
    required this.gapNoteTemplate,
    required this.settingsGroupCycle,
    required this.contraceptionModeTitle,
    required this.confirmedBadge,
    required this.confirmedToggleLabel,
    required this.suggestionNotForecastShort,
    required this.mentionedPrefix,
    required this.pregnancyHistoryKept,
    required this.postpartumHistoryKept,
    required this.pausedHistoryKept,
    required this.offlineWorksNote,
    this.guideAudienceNote,
  });

  /// True in the build addressed to the person who has the cycle. Carried as a
  /// field rather than read from [AppInfo] so both voices are constructible in a
  /// test without compiling a second binary.
  final bool isHerself;

  /// The card that asks whether bleeding has begun.
  final String periodStartedQuestion;

  /// Shown where Today's suggestions would be, before anything is recorded.
  final String careSuggestionsEmpty;

  /// Under the note field on the log sheet.
  final String notePrompt;

  /// Under the food chips.
  final String foodIdeasCaption;

  /// The key to solid and dashed cards.
  final String provenanceLegend;

  /// Footer under the advice rows.
  final String suggestionNotForecast;

  /// On a screen that has stopped predicting: where its advice comes from.
  final String quietSourceLine;

  /// Headline of the hormonal-contraception pause.
  final String contraceptionPausedTitle;

  /// What still works while the forecast is paused.
  final String contraceptionLogStillWorks;

  /// Subtitle of the notes and plans page.
  final String notesPageSubtitle;

  /// Subtitle of Preferences, which is where the two-source ranking is visible.
  final String preferencesSubtitle;

  /// The first list in Preferences: the settled answers.
  final String herListHeadline;

  /// How the settled answers got here, and who can see them.
  final String herListBody;

  /// Button that adds to that list.
  final String herListAddLabel;

  /// The second list: notes that rank below the first.
  final String observationsBody;

  /// Title of the editor opened on a settled answer.
  final String editorHerAnswerTitle;

  /// Instruction inside that editor.
  final String editorHerAnswerBody;

  /// Instruction inside the editor for a note.
  final String editorObservationBody;

  /// Why a note cannot become a fact by being typed in.
  final String observationFactLine;

  /// Eyebrow on the environment chart.
  final String insightsEyebrow;

  /// Footer of Insights.
  final String insightsFooter;

  /// Empty state of a day's plan.
  final String dayDetailNothingPlanned;

  /// Subtitle of the reminders screen.
  final String remindersSubtitle;

  /// One of the starter ideas in the reminder editor.
  final String reminderSuggestionDinner;

  /// Subtitle of the symptom log.
  final String symptomsSubtitle;

  /// Under the note field of the symptom editor.
  final String symptomEditorNote;

  /// Footer of a medical topic page.
  final String medicalDisclaimer;

  /// Why air quality is on a cycle app.
  final String weatherAirQuality;

  /// The privacy row for the weather lookup.
  final String privacyWeatherRow;

  /// Count label for settled answers, with `{n}` for the number:
  /// `3 from her` in one voice, `3 stated` in the other.
  ///
  /// Held as a template rather than a function field because a const
  /// constructor cannot take a closure - and both instances here are const, so
  /// that the voice is resolved at compile time and cannot be mixed.
  final String statedCountTemplate;

  /// Count label for notes: `2 from you` / `2 noticed`.
  final String noticedCountTemplate;

  /// The recording-gap note, with `{latest}` and `{usual}` for the numbers.
  final String gapNoteTemplate;

  /// `3 from her`, `2 noticed`, and so on.
  String statedCount(int count) =>
      statedCountTemplate.replaceAll('{n}', '$count');

  String noticedCount(int count) =>
      noticedCountTemplate.replaceAll('{n}', '$count');

  /// `The last gap was 61 days, about twice your usual 30. ...`
  String gapNote(int latest, int median) => gapNoteTemplate
      .replaceAll('{latest}', '$latest')
      .replaceAll('{usual}', '$median');

  /// The Settings group that holds cycle mode, length and the estimate.
  final String settingsGroupCycle;

  /// The contraception mode row's title.
  final String contraceptionModeTitle;

  /// A preference whose source is the woman herself.
  final String confirmedBadge;

  /// The toggle that marks a note as confirmed.
  final String confirmedToggleLabel;

  /// The short footer under an advice card.
  final String suggestionNotForecastShort;

  /// `She mentioned ...` / `You mentioned ...` above a symptom line.
  final String mentionedPrefix;

  /// What happens to the record while a pregnancy pause is on.
  final String pregnancyHistoryKept;

  /// The same promise on the postpartum pause.
  final String postpartumHistoryKept;

  /// And on the plain manual pause.
  final String pausedHistoryKept;

  /// Shown when the update check fails, so a person knows nothing is lost.
  final String offlineWorksNote;

  /// A line shown at the top of the partner handbook.
  ///
  /// The handbook is not translated for her: it is instructions addressed to
  /// him, and it stays exactly as written, because its value to her is that she
  /// can put it in front of someone rather than explain herself. What changes is
  /// that her build says whose voice it is in. Null in the release it belongs to.
  final String? guideAudienceNote;

  /// The voice this build speaks.
  ///
  /// A getter, not a const: a conditional on [AppInfo.isHerself] is not a
  /// constant expression even though the value it reads is fixed at compile
  /// time. It still folds - nothing branches at run time except the choice of
  /// which already-built instance to hand back.
  static Voice get current => AppInfo.isHerself ? herself : partner;

  /// Every string in this build's voice, for the sweep in voice_test.
  List<String> get strings => [
    periodStartedQuestion,
    careSuggestionsEmpty,
    notePrompt,
    foodIdeasCaption,
    provenanceLegend,
    suggestionNotForecast,
    quietSourceLine,
    contraceptionPausedTitle,
    contraceptionLogStillWorks,
    notesPageSubtitle,
    preferencesSubtitle,
    herListHeadline,
    herListBody,
    herListAddLabel,
    observationsBody,
    editorHerAnswerTitle,
    editorHerAnswerBody,
    editorObservationBody,
    observationFactLine,
    insightsEyebrow,
    insightsFooter,
    dayDetailNothingPlanned,
    remindersSubtitle,
    reminderSuggestionDinner,
    symptomsSubtitle,
    symptomEditorNote,
    medicalDisclaimer,
    weatherAirQuality,
    privacyWeatherRow,
    statedCount(3),
    noticedCount(2),
    gapNote(61, 30),
    settingsGroupCycle,
    contraceptionModeTitle,
    confirmedBadge,
    confirmedToggleLabel,
    suggestionNotForecastShort,
    '${mentionedPrefix}cramps',
    pregnancyHistoryKept,
    postpartumHistoryKept,
    pausedHistoryKept,
    offlineWorksNote,
    ?guideAudienceNote,
  ];

  /// The release that ships today: a record kept by someone who cares about her.
  static const Voice partner = Voice(
    isHerself: false,
    periodStartedQuestion: 'Has her period started?',
    careSuggestionsEmpty:
        'Nothing she has told you yet. Add something in Preferences, or record '
        'a symptom, and these become specific to her.',
    notePrompt: 'Note what she felt, and when.',
    foodIdeasCaption:
        'Everyday food ideas to offer when she feels like having them.',
    provenanceLegend:
        'Solid cards are things she told you or reported. Dashed ones are '
        'estimates.',
    suggestionNotForecast:
        'A suggestion, not a forecast. What she says matters more than what the '
        'calendar says.',
    quietSourceLine:
        'These come from what she\u2019s told you, what she\u2019s reported, and the '
        'weather. Where a phase would normally decide what to say, the app '
        'skips that part here.',
    contraceptionPausedTitle:
        'The forecast is paused while she is on hormonal contraception',
    contraceptionLogStillWorks:
        'Everything else still works. Log the days she bleeds, log how she '
        'feels, keep your notes, keep the reminders.',
    notesPageSubtitle:
        'Symptoms she has recorded and reminders you have written. Both stay on '
        'this phone.',
    preferencesSubtitle:
        'Two lists. What she has told you carries more weight than what you '
        'have noticed, and Today says which it used.',
    herListHeadline: 'What she has said',
    herListBody:
        'She fills this in herself, if she wants to. Each answer can be kept '
        'private. Everything is stored on this phone, and whoever holds it can '
        'open this screen.',
    herListAddLabel: 'Add an answer she gave',
    observationsBody:
        'Your own notes. They are treated as observations, not facts, and they '
        'rank below anything she has said.',
    editorHerAnswerTitle: 'An answer she gave',
    editorHerAnswerBody:
        'Only write what she actually said. You can mark it private if she does '
        'not want it used.',
    editorObservationBody:
        'Phrase it as something you observed. Whether it is true is for her to '
        'say.',
    observationFactLine: 'Only she can make it a fact.',
    insightsEyebrow: 'Around her',
    insightsFooter:
        'Everything here is computed on this phone from the dates she has '
        'recorded.',
    dayDetailNothingPlanned:
        'Nothing planned. Supplies, an errand, an evening she would enjoy. '
        'Anything worth remembering.',
    remindersSubtitle:
        'Small, useful things: supplies before they run out, an errand, an '
        'evening she\u2019d enjoy. Just notes for a day, kept apart from anything '
        'the app estimates.',
    reminderSuggestionDinner: 'Something she likes for dinner',
    symptomsSubtitle:
        'Anything she\u2019s mentioned, written down so it doesn\u2019t get lost. '
        'Recording is optional, and a blank day is normal.',
    symptomEditorNote:
        'Optional. A note of what she reported, kept as what was said \u2014 not '
        'as an assessment. Elara won\u2019t guess at a cause.',
    medicalDisclaimer:
        'This page is general education and is not reviewed against her own '
        'history. If something here worries you, or does not match what she has '
        'told you, ask a clinician rather than relying on the app.',
    weatherAirQuality:
        'Air quality is shown for the same reason. On a high PM2.5 day, the '
        'suggestions keep her indoors.',
    privacyWeatherRow:
        'Sent to Open-Meteo with the district\u2019s coordinates, nothing about '
        'her.',
    statedCountTemplate: '{n} from her',
    noticedCountTemplate: '{n} from you',
    gapNoteTemplate:
        'The last gap was {latest} days, about twice her usual {usual}. A '
        'period may not have been recorded, or her pattern may have changed. '
        'Check the dates before relying on this estimate.',
    settingsGroupCycle: 'Her cycle',
    contraceptionModeTitle: 'She uses hormonal contraception',
    confirmedBadge: 'She confirmed',
    confirmedToggleLabel: 'She has confirmed this',
    suggestionNotForecastShort:
        'A suggestion, not a forecast. Her own words always matter more than '
        'the calendar.',
    mentionedPrefix: 'She mentioned ',
    pregnancyHistoryKept:
        'Her history is still here. Whatever you log now is kept, and '
        'prediction can start again whenever it\u2019s useful.',
    postpartumHistoryKept:
        'Her history is kept. Log bleeding whenever it comes back, and turn '
        'prediction on when it does.',
    pausedHistoryKept: 'Her history is kept, and logging still works.',
    offlineWorksNote:
        'Elara works offline \u2014 every screen still works without a '
        'connection, so nothing she\u2019s recorded changes.',
    guideAudienceNote: null,
  );

  /// The release addressed to the woman the cycle belongs to.
  ///
  /// Two of these do more than swap a pronoun. The Preferences lists are the
  /// engine's provenance ranking made visible, and in a single person's hands
  /// the two sources are still different things - an answer she has settled
  /// ("no ibuprofen") is not the same kind of claim as a hunch from this week,
  /// and that is what keeps the ranking honest rather than collapsing it. The
  /// handbook is the other one: it is deliberately left in his voice, because it
  /// was written for him to read, and pretending otherwise would throw away the
  /// most useful thing in the app.
  static const Voice herself = Voice(
    isHerself: true,
    periodStartedQuestion: 'Has your period started?',
    careSuggestionsEmpty:
        'Nothing you have recorded yet. Add something in Preferences, or record '
        'a symptom, and these become specific to you.',
    notePrompt: 'Note what you felt, and when.',
    foodIdeasCaption: 'Everyday food ideas, for when you feel like eating.',
    provenanceLegend:
        'Solid cards are things you said or logged. Dashed ones are estimates.',
    suggestionNotForecast:
        'A suggestion, not a forecast. What you say matters more than what the '
        'calendar says.',
    quietSourceLine:
        'These come from what you\u2019ve told Elara, what you\u2019ve logged, and '
        'the weather. Where a phase would normally decide what to say, the app '
        'skips that part here.',
    contraceptionPausedTitle:
        'The forecast is paused while you are on hormonal contraception',
    contraceptionLogStillWorks:
        'Everything else still works. Log the days you bleed, log how you '
        'feel, keep your notes, keep the reminders.',
    notesPageSubtitle:
        'Symptoms you have recorded and reminders you have written. Both stay '
        'on this phone.',
    preferencesSubtitle:
        'Two lists. What you have stated outright carries more weight than what '
        'you have noticed lately, and Today says which it used.',
    herListHeadline: 'What you have stated',
    herListBody:
        'You write these yourself, in your own words. Each answer can be kept '
        'private. Everything is stored on this phone, and whoever holds it can '
        'open this screen.',
    herListAddLabel: 'Add an answer you gave',
    observationsBody:
        'Your own notes. They are treated as observations, not settled answers, '
        'and they rank below anything you have stated outright.',
    editorHerAnswerTitle: 'An answer you gave',
    editorHerAnswerBody:
        'Write it the way you actually put it. You can mark it private so Today '
        'does not use it.',
    editorObservationBody:
        'Phrase it as something you noticed. Whether it holds is yours to '
        'settle.',
    observationFactLine: 'A hunch until you settle it.',
    insightsEyebrow: 'Around you',
    insightsFooter:
        'Everything here is computed on this phone from the dates you '
        'recorded.',
    dayDetailNothingPlanned:
        'Nothing planned. Supplies, an errand, an evening you would enjoy. '
        'Anything worth remembering.',
    remindersSubtitle:
        'Small, useful things: supplies before they run out, an errand, an '
        'evening you\u2019d enjoy. Just notes for a day, kept apart from anything '
        'the app estimates.',
    reminderSuggestionDinner: 'Something you\u2019d like for dinner',
    symptomsSubtitle:
        'Anything you\u2019ve noticed, written down so it doesn\u2019t get lost. '
        'Recording is optional, and a blank day is normal.',
    symptomEditorNote:
        'Optional. A note of what you felt, kept as what you said \u2014 not as an '
        'assessment. Elara won\u2019t guess at a cause.',
    medicalDisclaimer:
        'This page is general education and is not reviewed against your own '
        'history. If something here worries you, or does not match what you '
        'have logged, ask a clinician rather than relying on the app.',
    weatherAirQuality:
        'Air quality is shown for the same reason. On a high PM2.5 day, the '
        'suggestions point indoors.',
    privacyWeatherRow:
        'Sent to Open-Meteo with the district\u2019s coordinates, nothing about '
        'you.',
    statedCountTemplate: '{n} stated',
    noticedCountTemplate: '{n} noticed',
    gapNoteTemplate:
        'The last gap was {latest} days, about twice your usual {usual}. A '
        'period may not have been recorded, or your pattern may have changed. '
        'Check the dates before relying on this estimate.',
    settingsGroupCycle: 'Your cycle',
    contraceptionModeTitle: 'You use hormonal contraception',
    confirmedBadge: 'You confirmed',
    confirmedToggleLabel: 'Confirmed by you',
    suggestionNotForecastShort:
        'A suggestion, not a forecast. Your own words matter more than the '
        'calendar.',
    mentionedPrefix: 'You mentioned ',
    pregnancyHistoryKept:
        'Your history is still here. Whatever you log now is kept, and '
        'prediction can start again whenever it\u2019s useful.',
    postpartumHistoryKept:
        'Your history is kept. Log bleeding whenever it comes back, and turn '
        'prediction on when it does.',
    pausedHistoryKept: 'Your history is kept, and logging still works.',
    offlineWorksNote:
        'Elara works offline \u2014 every screen still works without a '
        'connection, so nothing you\u2019ve recorded changes.',
    guideAudienceNote:
        'This one is written to him, not to you. Read it together, or hand him '
        'the phone \u2014 it is the part of Elara that is hardest to explain out '
        'loud.',
  );

  /// One line of published advice, in the voice of the build that is running.
  ///
  /// [herselfLines] holds the rewrites, keyed by the partner build's exact
  /// rendered string, and the content classes route every line they hand a screen
  /// through here. A line with no entry comes back unchanged: that is a
  /// convenience while editing a sentence, never something that can ship, because
  /// `test/content/voice_test.dart` renders every card in both flavors and fails
  /// on any line that still says "her".
  static String say(String text) =>
      AppInfo.herself ? (herselfLines[text] ?? text) : text;
}
