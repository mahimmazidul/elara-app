import '../app_info.dart';
import '../services/care_recommender.dart';
import '../utils/voice.dart';
import '../data/partner_phases.dart';
import 'models/cycle_mode.dart';

/// The nine hand-written states Elara can be in, and the "Ways to help" and
/// "Ways to avoid" copy for each one.
///
/// Nine, not four: the four cycle phases (menstrual, follicular, ovulatory,
/// luteal) plus hormonal contraception, a pregnancy, a loss, the weeks after a
/// birth, and "rather not say". Predicting is not a tenth generic set: it uses
/// whichever of the four phase sets the engine returns. The rows used to be generic in
/// every mode but predicting, which meant the screen that most needs to say
/// something specific - a loss, a pregnancy - said "ask her what she'd like" in
/// exactly the same words as an ordinary Tuesday.
///
/// One file, so the whole content of both rows can be read and checked in one
/// place rather than assembled from five tables at runtime. Nothing here is
/// generated: every claim is one of the sources recorded with it, and the ones
/// with a number in them carry the number.
class WaysCopy {
  const WaysCopy({
    required this.help,
    required this.avoid,
    required this.source,
    this.foods = const [],
    this.aka,
  });

  /// Three to five cards for the "Ways to help" row, in the order they render.
  final List<WaysItem> help;

  /// Two to four for "Ways to avoid".
  final List<WaysItem> avoid;

  /// The italic line under the hero's dial. The four phases get theirs from
  /// `PartnerPhase.aka`; a state with no `PartnerPhase` - which today means
  /// `late` - would otherwise lose the line and render shorter than every other
  /// day, leaving a gap exactly where the reassurance belongs.
  final String? aka;

  /// The "From the kitchen" rows, for a state that has no entry in
  /// [partnerPhases]. The four phases leave this empty and keep using the phase
  /// guide's meal list; a late period has no guide page, so its food rows live
  /// here with the rest of its copy.
  final List<PartnerFood> foods;

  /// The leaf source shared by the set, for the sheet's footnote.
  final String source;
}

class WaysItem {
  const WaysItem({required this.title, required this.body, this.note});

  /// One line, scannable, the thing to do.
  final String title;

  /// Two or three sentences. Never clipped, so it can be complete.
  final String body;

  /// An optional short line of evidence - a number, a time limit, a citation.
  final String? note;
}

/// The key the rest of the app uses for a state: a phase key
/// (`menstrual`..`luteal`) or a mode key (`contraception`, `pregnancy`,
/// `loss`, `postpartum`, `unsure`).
String waysKeyFor({
  required CycleMode mode,
  PauseReason? reason,
  String? phaseKey,
}) {
  if (mode.predicts) return phaseKey ?? 'menstrual';
  switch (mode) {
    case CycleMode.hormonalContraception:
      return 'contraception';
    case CycleMode.paused:
      switch (reason) {
        case PauseReason.pregnancy:
          return 'pregnancy';
        case PauseReason.loss:
          return 'loss';
        case PauseReason.postpartum:
          return 'postpartum';
        case PauseReason.other:
        case null:
          return 'unsure';
      }
    case CycleMode.predicting:
      return phaseKey ?? 'menstrual';
  }
}

/// Every state the two rows can be asked for, in a fixed order. The tests walk
/// this: if a phase or a mode is added to the app and not to the copy, the row
/// test fails rather than the screen quietly falling back to "rather not say".
const List<String> waysKeys = [
  'menstrual',
  'follicular',
  'ovulatory',
  'luteal',
  'contraception',
  'pregnancy',
  'loss',
  'postpartum',
  'unsure',
  // A state rather than a phase: reached only when the wait has outlasted a
  // luteal phase, or when she has said the period has not come.
  'late',
];

/// The fallback when a key is not one of the ten - a mistyped phase, or a phase
/// that is estimated but not known. "Rather not say" is the honest default: it
/// is the set written for a woman whose cycle the app cannot see.
const WaysCopy _unsure = WaysCopy(
  source: 'NHS · WHO',
  help: [
    WaysItem(
      title: 'Ask one specific question',
      body:
          'Not "what do you need" - that hands her the whole list to sort '
          'through. "Hot water bag or a walk?" is answerable in one word.',
      note: 'The most-quoted answer in the 200-women thread',
    ),
    WaysItem(
      title: 'Warmth is the one that works twice',
      body:
          'A warm shower, or a wrapped hot water bag on the belly or lower '
          'back, eases period pain for many women and costs you nothing to '
          'offer. It also gives her a reason to stop for twenty minutes.',
      note: 'NHS · Period pain',
    ),
    WaysItem(
      title: 'Take one thing off the list',
      body:
          'A meal, an errand, the dishes. Doing it beats offering it, because '
          'an offer still leaves her deciding. Choose the one she complains '
          'about most.',
    ),
    WaysItem(
      title: 'Sleep and regular meals carry more than you think',
      body:
          'NHS lists sleep, food and gentle movement among what actually helps '
          'period and premenstrual symptoms. An earlier evening and a meal '
          'that is already made are both forms of treatment.',
      note: 'NHS · PMS',
    ),
  ],
  avoid: [
    WaysItem(
      title: 'Don\'t explain her body to her',
      body:
          '"It\'s just hormones" ends the conversation she was trying to have. '
          'She is not asking you to solve the hormone; she is telling you the '
          'day is heavy.',
    ),
    WaysItem(
      title: 'Don\'t broadcast it',
      body:
          'Mentioning her period to family or friends as an explanation for '
          'her mood takes a decision that is hers. If someone asks, let her '
          'answer.',
    ),
    WaysItem(
      title: 'Don\'t treat the calendar as contraception',
      body:
          'Elara\'s date is an estimate from recorded starts, and it is not a '
          'birth-control method. Condoms are the only method that also stops '
          'HIV and other STIs.',
      note: 'WHO · Family planning',
    ),
  ],
);

const Map<String, WaysCopy> _sets = {
  // ---------------------------------------------------------------- phases
  'menstrual': WaysCopy(
    source: 'NHS · ACOG · CDC',
    help: [
      WaysItem(
        title: 'Warmth first, and bring it to her',
        body:
            'Fill the hot water bag, wrap it in cloth so it does not burn, and '
            'put it where she can reach it. NHS lists warmth on the belly or '
            'lower back among the things that ease period pain.',
        note: 'NHS · Period pain',
      ),
      WaysItem(
        title: 'Take the evening off her hands',
        body:
            'Dinner, dishes, the shopping, the school run - whichever is '
            'usually hers tonight. Cramps peak in the first day or two, and '
            'that is exactly when the list feels impossible.',
      ),
      WaysItem(
        title: 'Iron-rich food, not a lecture about iron',
        body:
            'Dal, spinach, liver, eggs, and something with vitamin C beside it. '
            'Heavy bleeding for several days is the reason, and a meal she did '
            'not have to plan is the help.',
      ),
      WaysItem(
        title: 'Ask what kind of day she wants',
        body:
            'Quiet, company, or a distraction. Women in the 200-women thread '
            'split almost evenly, and the ones who wanted quiet minded being '
            'fussed over as much as the others minded being left alone.',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t say it in front of people',
        body:
            '"Are you on your period?" in company, or as the explanation for an '
            'argument, uses her body to close a point you were losing.',
      ),
      WaysItem(
        title: 'Don\'t push remedies that are not remedies',
        body:
            'No douching, no scented washes or wipes - NHS is explicit that the '
            'vulva needs plain water. A bath is fine; a perfumed product is not.',
        note: 'NHS · Vaginal health',
      ),
    ],
  ),
  'follicular': WaysCopy(
    source: 'NHS · ACOG',
    help: [
      WaysItem(
        title: 'Use the energy while it is there',
        body:
            'The week after bleeding is usually the steadiest one: energy back, '
            'sleep easier, pain gone. Anything that needs her to be well - a '
            'long walk, a trip, a big conversation - is cheaper now than in ten '
            'days.',
      ),
      WaysItem(
        title: 'Book the boring things now',
        body:
            'The appointment, the paperwork, the budget talk. If it needs '
            'patience, it belongs in this week rather than the week before her '
            'period.',
      ),
      WaysItem(
        title: 'Iron and protein still matter',
        body:
            'The days after bleeding are when the body is rebuilding what it '
            'lost. Eggs, dal, meat, greens - ordinary food, not supplements you '
            'chose for her.',
        note: 'NHS · Iron deficiency anaemia',
      ),
      WaysItem(
        title: 'Don\'t treat good days as free days',
        body:
            'A week when she feels well is not a week when she owes you the '
            'backlog. Match her pace instead of spending the surplus for her.',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t read the calm as a green light',
        body:
            'Feeling better is not consent to a heavier week. Ask before you '
            'fill it.',
      ),
      WaysItem(
        title: 'Don\'t skip the contraception conversation',
        body:
            'These are the days an unplanned pregnancy becomes most likely. If '
            'you are relying on the calendar, you are relying on an estimate.',
        note: 'WHO · Family planning',
      ),
    ],
  ),
  'ovulatory': WaysCopy(
    source: 'ACOG · WHO',
    help: [
      WaysItem(
        title: 'Treat the window as a guess',
        body:
            'Elara\'s ovulation date is inferred, not measured. It can move '
            'with illness, sleep and stress, and it is not a fertility test in '
            'either direction.',
      ),
      WaysItem(
        title: 'Some women feel it, so ask',
        body:
            'Mittelschmerz - a one-sided twinge mid-cycle - is real and common. '
            'If she mentions it, a painkiller and a quieter evening is the '
            'answer, not a diagnosis.',
        note: 'ACOG',
      ),
      WaysItem(
        title: 'Libido changes; follow her lead',
        body:
            'Many women notice more interest in sex around ovulation and less '
            'in the days after. Both are ordinary; neither is an invitation '
            'you get to assume.',
      ),
      WaysItem(
        title: 'If you are trying, keep it low-key',
        body:
            'Timed sex on a schedule becomes work fast. ACOG\'s advice is that '
            'the fertile window is wide enough for an ordinary week - every '
            'day or two is plenty without a spreadsheet.',
        note: 'ACOG · Trying to conceive',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t use it as a diagnosis',
        body:
            'A positive timing guess does not mean she is fertile, and missing '
            'the window does not mean she is not. Only tests answer that.',
      ),
      WaysItem(
        title: 'Don\'t drop the condom because of a date',
        body:
            'The fertile window is the worst moment to switch to an estimated '
            'method. Condoms are also the only method that prevents HIV and '
            'other STIs.',
        note: 'WHO',
      ),
    ],
  ),
  'luteal': WaysCopy(
    source: 'NHS · ACOG',
    help: [
      WaysItem(
        title: 'Expect the dip and name it once',
        body:
            'The week before a period is when mood, sleep and patience drop for '
            'many women. Saying "this is the hard week, I know" once is support; '
            'repeating it is an excuse.',
        note: 'NHS · PMS',
      ),
      WaysItem(
        title: 'Sleep is the lever that actually moves',
        body:
            'NHS puts sleep near the top of what helps premenstrual symptoms. '
            'Getting the evening finished earlier does more than any remedy '
            'bought at a pharmacy.',
      ),
      WaysItem(
        title: 'Fewer decisions, not more options',
        body:
            'In the last days before bleeding, deciding is the expensive part. '
            'Two choices, or one already made, lands better than "whatever you '
            'want".',
      ),
      WaysItem(
        title: 'Sugar, caffeine and alcohol are worth easing',
        body:
            'NHS suggests cutting back on these, plus not smoking, for '
            'premenstrual symptoms. That is her call to make - you can make it '
            'easier, not make it for her.',
        note: 'NHS · PMS',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t keep a tally of her bad weeks',
        body:
            'Bringing up last month as evidence turns a hard week into a '
            'character flaw. The pattern is hormonal; the argument is not the '
            'place to prove it.',
      ),
      WaysItem(
        title: 'Don\'t give her symptoms a name of your own',
        body:
            'Severe symptoms that disrupt work or a relationship are worth a '
            'doctor, not a nickname. NHS says PMDD exists and is treatable; '
            'getting there is her call, and your job is to support the '
            'appointment rather than to lead it.',
        note: 'NHS · PMS',
      ),
    ],
  ),

  // ----------------------------------------------------------------- states
  // "Period late" is not a phase and not a mode, so nothing in the cycle model
  // writes this copy. It is the one state where the useful advice is mostly
  // about a question the app cannot answer, which is why the rows lead with the
  // test rather than with comfort, and why the skip list is about things that
  // would be harmless if pregnancy were off the table.
  //
  // The food rows live here rather than in `partnerPhases` on purpose: adding a
  // fifth entry to that list would hand the partner guide a fifth tab.
  'late': WaysCopy(
    source: 'Mayo Clinic · CDC · NHS',
    // The luteal phase is the fixed half of the cycle - ASRM puts it at 12-14
    // days, range 11-17 - so when a period does not arrive the days that got
    // added are almost always the early half: ovulation came late. That is the
    // honest reassurance, and it is also why this state leads with contraception
    // rather than with comfort: a late ovulation means the fertile window moved,
    // it did not necessarily close.
    aka: 'Usually this is a cycle that ovulated late, not one that stopped.',
    help: [
      WaysItem(
        title: 'Take the test with the first urine of the day',
        body:
            'Mayo is specific about both halves: the most accurate result comes '
            'from a test taken after the first day of a missed period, and it '
            'comes from the first urine of the morning, when hCG is most '
            'concentrated. A test taken at nine at night after several glasses '
            'of water can read negative on a real early pregnancy.',
        note: 'Mayo Clinic · Home pregnancy tests',
      ),
      WaysItem(
        title: 'Plan the second test now',
        body:
            'hCG roughly doubles every two to three days early on, so a negative '
            'today is a reading of today. Mayo says to test again in a few days '
            'to a week if the period still has not arrived, and to involve a '
            'provider if it stays negative and no period comes.',
        note: 'Mayo Clinic · Home pregnancy tests',
      ),
      WaysItem(
        title: 'Start 400 mcg of folic acid today',
        body:
            'CDC recommends 400 micrograms every day for all women of '
            'reproductive age, not only for those who have decided to '
            'conceive, because the neural tube closes three to four weeks after '
            'conception - before most women know. A late period is the clearest '
            'moment that advice has ever mattered.',
        note: 'CDC · Folic acid recommendations',
      ),
      WaysItem(
        title: 'One late cycle is not a diagnosis',
        body:
            'NHS says late and missed periods happen to nearly everyone, and '
            'points to a review after three in a row, or sooner alongside other '
            'changes like weight loss or facial hair. Stress, illness and a '
            'cycle that simply ovulated late are ordinary explanations.',
        note: 'NHS · Missed or late periods',
      ),
    ],
    avoid: [
      WaysItem(
        title: "Don't try to bring the period on with an herb",
        body:
            'Pennyroyal oil is the folk remedy women reach for here and the one '
            'with the worst record: the cases in the literature are liver '
            'failure, seizures and deaths, the dose that induces a period is '
            'not reliably below the dose that causes poisoning, and there is no '
            'antidote. The same caution covers "period tea" blends and '
            'high-dose vitamin C.',
        note: 'Poison Control · NEJM case review',
      ),
      WaysItem(
        title: "Don't drink as though the test were already answered",
        body:
            'CDC states there is no known safe amount of alcohol in pregnancy, '
            'no safe time to drink, and no safer type - wine included. The '
            'reason it belongs on a late period screen rather than only on a '
            'pregnancy screen is timing: the exposure that concerns them '
            'happens before most people know.',
        note: 'CDC · Alcohol and pregnancy',
      ),
      WaysItem(
        title: "Don't cut calories or start a hard block this week",
        body:
            'Mayo lists eating too few calories among the causes of periods '
            'stopping: it suppresses the hypothalamus, which is what runs the '
            'cycle. If this cycle ovulated late, a steep deficit now is how the '
            'next one ends up late as well.',
        note: 'Mayo Clinic · Amenorrhea',
      ),
    ],
    foods: [
      PartnerFood(
        'Lentils, spinach, fortified cereal',
        'CDC asks for folate from food alongside the supplement, not instead of '
            'it. This is the meal version of the same advice.',
      ),
      PartnerFood(
        'Eggs cooked through, milk pasteurised',
        'NHS pregnancy food advice sets aside raw or undercooked eggs, '
            'unpasteurised milk and mould-ripened soft cheese unless cooked until '
            'steaming hot.',
      ),
      PartnerFood(
        'Leave the deli counter out tonight',
        'Cold cured meat, smoked cured fish and pâté are the ready-to-eat foods '
            'NHS names for listeria. Cheap to skip while the question is open.',
      ),
    ],
  ),

  // ---------------------------------------------------------------- modes
  'contraception': WaysCopy(
    source: 'WHO · CDC',
    help: [
      WaysItem(
        title: 'The bleeding is not a cycle',
        body:
            'On the pill, the implant, an injection or a hormonal IUD, the '
            'bleed is a withdrawal bleed caused by the hormones, not the end of '
            'an ovulation cycle. That is why Elara stops forecasting here.',
        note: 'WHO · Family planning',
      ),
      WaysItem(
        title: 'Know the typical-use numbers, not the perfect ones',
        body:
            'The pill is about 99% effective with perfect use and about 93% as '
            'people actually take it; condoms are about 98% and 87%. The gap is '
            'the whole reason a second method is worth discussing.',
        note: 'WHO · Contraceptive effectiveness',
      ),
      WaysItem(
        title: 'Condoms are the only method that also blocks HIV',
        body:
            'No hormonal method prevents HIV or other STIs. If that matters for '
            'either of you, the condom is not optional and not a comment on '
            'her.',
        note: 'WHO',
      ),
      WaysItem(
        title: 'Missed pills have a clock on them',
        body:
            'A missed combined pill needs backup for seven days if it was more '
            'than 24 hours late, and emergency contraception sooner is better '
            'than later. Both are worth knowing before the night it happens.',
        note: 'CDC · US MEC',
      ),
      WaysItem(
        title: 'Emergency pills are not the plan',
        body:
            'They work mainly by delaying ovulation, are less effective the '
            'longer you wait, and are not a regular method. A copper IUD fitted '
            'within five days is the most effective option if she wants one.',
        note: 'WHO · ACOG',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t treat her method as shared responsibility by default',
        body:
            'She is the one taking the hormone. Asking whether she is happy on '
            'it - and what you are doing about your half - is the conversation, '
            'not a reminder to take her pill.',
      ),
      WaysItem(
        title: 'Don\'t assume it causes infertility',
        body:
            'WHO is clear that modern hormonal methods do not cause '
            'infertility. Fertility returns to its usual pattern after '
            'stopping, though cycles can take a few months to settle.',
        note: 'WHO',
      ),
      WaysItem(
        title: 'Don\'t let the app imply you are covered',
        body:
            'A forecast that is switched off is not a contraceptive. Elara '
            'saying "not predicting" must never be read as "safe".',
      ),
    ],
  ),
  'pregnancy': WaysCopy(
    source: 'NHS · ACOG',
    help: [
      WaysItem(
        title: 'The first trimester is the tired one',
        body:
            'Exhaustion and nausea in the first weeks are ordinary, not a sign '
            'anything is wrong. Taking the evening and the cooking is the most '
            'useful thing you can do for a while.',
        note: 'NHS · Common symptoms of pregnancy',
      ),
      WaysItem(
        title: 'Food rules you can actually remember',
        body:
            'No raw or undercooked meat, no unpasteurised dairy, no liver, no '
            'alcohol, and limit caffeine to about 200mg a day. Everything else '
            'she used to eat is probably still fine.',
        note: 'NHS · Foods to avoid in pregnancy',
      ),
      WaysItem(
        title: 'Small meals, often, and something before getting up',
        body:
            'For sickness, NHS suggests eating little and often and having a '
            'plain snack before rising. Keep water where she sits - drinking '
            'less does not help, and dehydration makes it worse.',
        note: 'NHS · Vomiting and morning sickness',
      ),
      WaysItem(
        title: 'The appointments are not optional and not hers alone',
        body:
            'Antenatal visits are how the risky things get caught early. Going '
            'with her is the difference between support and applause.',
      ),
      WaysItem(
        title: 'Know the red flags',
        body:
            'Bleeding, severe one-sided pain, a fever, reduced movements, or '
            'severe headache with swelling need a call to a clinician the same '
            'day. Knowing them means she does not have to talk you into it.',
        note: 'NHS · When to get help in pregnancy',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t tell her the sickness is normal, as if that closes it',
        body:
            'It is common, and it can also be severe enough to need treatment. '
            'If she cannot keep water down, that is a call, not a phase.',
        note: 'NHS · Hyperemesis gravidarum',
      ),
      WaysItem(
        title: 'Don\'t announce it before she does',
        body:
            'Telling family, or posting, takes the timing of the news out of her '
            'hands. Ask who she has told before you tell anyone.',
      ),
      WaysItem(
        title: 'Don\'t treat her body as public property',
        body:
            'Comments on her size, appetite or movement, from you or your '
            'relatives, are the thing women in the thread named most often as '
            'the reason pregnancy felt heavy.',
      ),
    ],
  ),
  'loss': WaysCopy(
    source: "Tommy's · NHS · ACOG",
    help: [
      WaysItem(
        title: 'Say "I\'m so sorry" and then stop',
        body:
            'Tommy\'s and ACOG both warn against opening with "at least". '
            '"I\'m so sorry - this mattered to us" is a whole sentence, and it '
            'is enough for today.',
        note: "Tommy's · Supporting someone after loss",
      ),
      WaysItem(
        title: 'The loss is real at any number of weeks',
        body:
            'Early loss is still a bereavement. Most happen because the '
            'pregnancy could not develop, not because of anything she did, '
            'lifted, ate or felt.',
        note: 'NHS · Miscarriage',
      ),
      WaysItem(
        title: 'Physical recovery has its own timeline',
        body:
            'Bleeding can last one to two weeks and a first period often '
            'returns within four to six weeks, sometimes longer. That is not '
            'late; it is not a cycle yet.',
        note: 'NHS · Miscarriage',
      ),
      WaysItem(
        title: 'Take the admin off her',
        body:
            'The follow-up call, the appointment, the certificates, the things '
            'that need cancelling. Grief is tiring enough without a to-do list.',
      ),
      WaysItem(
        title: 'Ask about the anniversary',
        body:
            'The due date and the date of the loss land hard, often for years. '
            'Remembering them without being reminded is the whole point of '
            'being there.',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Never "at least"',
        body:
            '"At least it was early", "at least you can try again", "at least '
            'you have one already". Every one of them ranks her loss lower than '
            'she is holding it.',
        note: "Tommy's",
      ),
      WaysItem(
        title: 'Don\'t find a reason',
        body:
            'No blame, no "was it the flight", no "maybe it was for the best". '
            'There is usually no cause, and looking for one sounds like '
            'investigating her.',
      ),
      WaysItem(
        title: 'Don\'t put a deadline on her grief',
        body:
            'Weeks, months, longer. There is no correct pace, and telling her '
            'she is "still" upset is a second loss - of permission.',
      ),
      WaysItem(
        title: 'Don\'t make it about your loss of the future',
        body:
            'You are allowed to grieve. She is the one who was pregnant, and '
            'the room for your feelings is beside hers, not instead of it.',
      ),
    ],
  ),
  'postpartum': WaysCopy(
    source: 'NHS · Tommy\'s',
    help: [
      WaysItem(
        title: 'Take a night feed once feeding is established',
        body:
            'NHS says a partner can give a bottle of expressed milk, or formula, '
            'so she gets one unbroken stretch of sleep. One real block of sleep '
            'does more than several offers of help.',
        note: 'NHS · Your body after the birth',
      ),
      WaysItem(
        title: 'Put food and water where she feeds',
        body:
            'One-handed food, a full bottle of water, a phone charger - within '
            'reach of the chair. Hungry and thirsty is the most common way a '
            'feeding day goes wrong.',
      ),
      WaysItem(
        title: 'Hold the line on visitors',
        body:
            'Early on, visitors are work: tidying, hosting, being looked at. '
            '"Not this week" said by you, to your family, is worth more than '
            'her saying it five times.',
      ),
      WaysItem(
        title: 'Watch for the illness, not the bad day',
        body:
            'Baby blues fade within about two weeks. Feeling down or hopeless '
            'most of the day, for weeks, or being unable to sleep even when the '
            'baby sleeps, is postnatal depression and is treatable.',
        note: 'NHS · Postnatal depression',
      ),
      WaysItem(
        title: 'Bleeding after birth is normal for weeks',
        body:
            'Lochia can last four to six weeks and gets lighter over time. '
            'Soaking a pad in an hour, large clots, or a fever is a call to a '
            'clinician, not a wait-and-see.',
        note: 'NHS · Bleeding after birth',
      ),
    ],
    avoid: [
      WaysItem(
        title: 'Don\'t ask when she is going back to normal',
        body:
            'There is no going back. Six weeks is when the checks happen, not '
            'when the recovery ends, and the body keeps changing well past it.',
      ),
      WaysItem(
        title: 'Don\'t comment on feeding',
        body:
            'Breast, bottle, mixed, expressed - all of it is work, and all of '
            'it is her decision and often not the one she wanted. Ask nothing, '
            'bring water.',
      ),
      WaysItem(
        title: 'Don\'t compare her to anyone',
        body:
            '"My sister was back on walks in a week" is a measurement she did '
            'not ask to be graded against. Her recovery has its own clock.',
      ),
      WaysItem(
        title: 'Don\'t wait to be told it is too much',
        body:
            'She will say she is fine long after she is not. Looking at what '
            'actually got done this week is more honest than asking.',
      ),
    ],
  ),
  'unsure': _unsure,
};

/// The app calls this phase [ovulatory]. Accept the older [ovulation] spelling
/// at the content boundary too, so an existing caller cannot silently fall back
/// to the generic set.
String _canonicalWaysKey(String key) => key == 'ovulation' ? 'ovulatory' : key;


/// The published advice is written to a partner, because that is who the sources
/// were gathered for and who the pages were commissioned for. In a build made
/// with `ELARA_AUDIENCE=herself` the same cards are read out to the person the
/// cycle belongs to: same claims, same citations, same number of lines, second
/// person. Nothing is dropped on the way - a card that exists in one build exists
/// in the other.
///
/// The rewrite happens at the read boundary rather than in the widgets so a
/// screen cannot forget it, and the result is cached because the audience is
/// settled when the APK is compiled, so one pass per set is all it ever needs.
final Map<WaysCopy, WaysCopy> _voicedSets = {};

WaysCopy _voiced(WaysCopy copy) {
  if (!AppInfo.herself) return copy;
  return _voicedSets.putIfAbsent(
    copy,
    () => WaysCopy(
      help: [for (final item in copy.help) _voicedItem(item)],
      avoid: [for (final item in copy.avoid) _voicedItem(item)],
      source: Voice.say(copy.source),
      aka: copy.aka == null ? null : Voice.say(copy.aka!),
      foods: [
        for (final food in copy.foods)
          PartnerFood(Voice.say(food.name), Voice.say(food.why)),
      ],
    ),
  );
}

WaysItem _voicedItem(WaysItem item) => WaysItem(
  title: Voice.say(item.title),
  body: Voice.say(item.body),
  note: item.note == null ? null : Voice.say(item.note!),
);

/// Look up the set for a key, defaulting to "rather not say" - the honest
/// answer when the app does not know her state.
WaysCopy waysCopyFor(String key) =>
    _voiced(_sets[_canonicalWaysKey(key)] ?? _unsure);

/// The "Ways to help" cards as the row's own type, so the widget that renders
/// them does not need to know whether the copy came from a phase or a mode.
/// The note (a number, a time limit) rides along as [CareSuggestion.source],
/// which every card already knows how to show. The basis is honest: none of
/// these cards came from her preferences or from the weather, they are the
/// published content for this phase or mode, so every one of them says where
/// it came from rather than pretending to be something she told you.
/// Every one of them says where it came from rather than pretending to be
/// something she told you. The chip text is the item's own source line where it
/// has one, so the card's footer is a citation and not a mood.
List<CareSuggestion> waysHelpSuggestions(String key) => [
  for (final item in waysCopyFor(key).help)
    CareSuggestion(
      title: item.title,
      body: item.body,
      basis: _isPhaseKey(key) ? CareBasis.phase : CareBasis.general,
      kind: CareKind.comfort,
      // Two different lines, doing two different jobs.
      //
      // `detail` is the chip at the top of the card: where this card *came
      // from* in a sentence - written for this phase, or for this mode. It used
      // to be the citation as well, which printed "Tommy's · Supporting someone
      // after loss" at both the top and the bottom of the same card.
      detail: _waysDetailFor(key),
      // `source` is the citation in the footer, the item's own source where it
      // has one and the set's otherwise.
      source: item.note ?? waysCopyFor(key).source,
    ),
];

const Set<String> _phaseKeys = {
  'menstrual',
  'follicular',
  'ovulatory',
  'luteal',
};

bool _isPhaseKey(String key) => _phaseKeys.contains(_canonicalWaysKey(key));

/// The hero's italic line for a state that has no `PartnerPhase`, or null.
///
/// Read only as a fallback after `partnerPhaseFor` comes back empty, so the four
/// phases keep their existing lines untouched. `waysCopyFor` cannot be used
/// directly here: its unknown-key behaviour falls back to the "rather not say"
/// set, and inventing a hero line for a state nobody wrote copy for is worse than
/// printing none.
String? waysAkaFor(String key) => switch (_canonicalWaysKey(key)) {
  'late' => waysCopyFor('late').aka,
  _ => null,
};

/// The chip at the top of a help card. `late` is neither of the two things the
/// app usually means: it is not a phase the engine classified, and it is not a
/// mode she chose. Saying "written for this mode" on it would be a small lie -
/// nothing in the settings screen is called "late" - so it gets its own line.
String _waysDetailFor(String key) => switch (_canonicalWaysKey(key)) {
  'late' => 'Written for a late period',
  _ => _isPhaseKey(key) ? 'Written for this phase' : 'Written for this mode',
};

/// The avoid row's own type, built from the same list.
List<PartnerAvoid> waysAvoidItems(String key) => [
  for (final item in waysCopyFor(key).avoid)
    PartnerAvoid(title: item.title, body: item.body),
];
