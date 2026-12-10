/// Guidance for a partner that is not tied to one phase of the cycle.
///
/// The phase guide answers "what is happening this week". These topics answer
/// the questions the phase guide cannot: contraception, bathing while bleeding,
/// a pregnancy loss, and the first weeks after a birth. They are the things
/// partners actually ask about, and each one carries a source line so the advice
/// is checkable rather than invented.
///
/// Rules this file follows, so the copy stays honest:
///  * No instruction to do anything medical to her body. The partner's actions
///    are household actions: carry, call, wait, ask, drive.
///  * Anything about a drug or a device points at a clinician, not at the app.
///  * The sourcing is named in-line. Where a claim is a survey of women rather
///    than clinical guidance, it says so and is not dressed up as medicine.
library;

class PartnerPoint {
  const PartnerPoint(this.title, this.body);
  final String title;
  final String body;
}

/// One topic: a short orientation, a handful of things to do, and the things
/// that reliably make it worse.
class PartnerTopic {
  const PartnerTopic({
    required this.key,
    required this.tag,
    required this.title,
    required this.summary,
    required this.doThis,
    required this.avoid,
    required this.source,
  });

  final String key;

  /// A short label for the row on Today.
  final String tag;
  final String title;
  final String summary;
  final List<PartnerPoint> doThis;
  final List<PartnerPoint> avoid;

  /// Where this comes from. Shown under the card.
  final String source;
}

/// The four kinds of day, from a survey of 200 women that went round widely as
/// a "manual for men".
///
/// This is one woman's synthesis of 200 replies, not clinical guidance, and it
/// is labelled that way wherever it appears. It earns its place because it is
/// the only thing in the app that describes *her behaviour*, rather than her
/// hormones: it tells a partner what to do with his hands and his mouth in the
/// first thirty seconds, which is usually the part people get wrong.
const String partnerModesSource =
    'From a survey of 200 women, summarised by the researcher who ran it. '
    'Not clinical guidance — one person\u2019s reading of what those women said.';

/// The two rules that apply whatever kind of day it is.
const List<PartnerPoint> partnerGroundRules = [
  PartnerPoint(
    'Never say "drink water"',
    'It came up more than any other answer in the survey: being told to drink '
        'water reads as being managed rather than helped. Offer a drink with '
        'something in it, or nothing at all.',
  ),
  PartnerPoint(
    'Keep the kit ready',
    'A hot water bag, a bar of dark chocolate, a warm drink, and a snack she '
        'actually likes. Keep them in the house all month so nobody has to go '
        'out and find them on the day.',
  ),
];

/// The four modes, in the order the survey describes reaching them: put the kit
/// down, then watch which one she is.
const List<PartnerPoint> partnerModes = [
  PartnerPoint(
    'If she starts talking: hear me',
    'Listen. Do not ask many questions, and do not answer with logic. She is '
        'not asking you to solve the day, she is asking you to be in it.',
  ),
  PartnerPoint(
    'If she leans into you: hold me',
    'Stay there. A leg or back rub, an arm around her, whatever she asks for. '
        'The answer is contact, not conversation.',
  ),
  PartnerPoint(
    'If she finishes the chocolate: feed me',
    'You get one question: what can I order you for dinner. If it arrives and '
        'she does not eat it, do not ask why. She does not owe you a reason.',
  ),
  PartnerPoint(
    'If she does not acknowledge you: leave me',
    'Do not leave the room in a huff, and do not fill the silence. Sit in the '
        'corner and read, quietly — no loud typing, no clatter.',
  ),
  PartnerPoint(
    'The mode can change within the hour',
    'This is the part people get wrong. She can move between these in a single '
        'afternoon, so do not say "an hour ago you wanted a hug". Watch, and '
        'follow. It is not inconsistency, it is pain.',
  ),
  PartnerPoint(
    'If you have got it wrong, do a chore',
    'Do not explain yourself. Wash the dishes, fold the laundry, take the '
        'rubbish out. Doing something is worth more than saying the right thing.',
  ),
];

final List<PartnerTopic> partnerTopics = [
  PartnerTopic(
    key: 'contraception',
    tag: 'Contraception',
    title: 'If you are not trying for a baby',
    summary:
        'The calendar is not contraception, and neither is a partner who means '
        'well. This is the part where being useful means owning half of it.',
    doThis: const [
      PartnerPoint(
        'Use two things, not one',
        'A condom plus her own method is the standard advice. Two methods mean '
            'one failure is not a pregnancy scare.',
      ),
      PartnerPoint(
        'Know that only the condom does both jobs',
        'It is the only method that also protects against HIV and other '
            'infections. Every other method protects against pregnancy alone.',
      ),
      PartnerPoint(
        'Keep them where you can reach them',
        'In your bag, in the drawer, bought before the evening. A condom that '
            'has to be found at midnight is a condom that does not get used.',
      ),
      PartnerPoint(
        'Learn what "typical use" means',
        'A condom is about 98% effective with perfect use and about 87% with '
            'ordinary use. That gap is not an argument against condoms; it is '
            'the argument for using one every time, correctly.',
      ),
      PartnerPoint(
        'Know the morning-after route before you need it',
        'Emergency pills work better the sooner they are taken, roughly up to '
            'three days, and a copper IUD can be fitted later than that. If a '
            'condom splits, say so that night and go together.',
      ),
      PartnerPoint(
        'Go to the appointment with her',
        'Picking up a prescription, a fitting, a check-up. Being in the waiting '
            'room is a concrete thing you can do, and it is not nothing.',
      ),
    ],
    avoid: const [
      PartnerPoint(
        'Do not treat her method as the whole plan',
        'If she is on the pill and you are not using a condom, the entire '
            'protection is hers to remember, hers to carry, and hers to pay for.',
      ),
      PartnerPoint(
        'Do not guess at side effects',
        'Mood changes, bleeding between periods, sore breasts and headaches are '
            'common and worth a clinician, not a shrug.',
      ),
      PartnerPoint(
        'Do not push the decision in the moment',
        'If you disagree about protection, that is a conversation to finish '
            'before, not an argument to win at the time.',
      ),
    ],
    source:
        'WHO family-planning guidance and CDC/US guidance on condoms and '
        'emergency contraception. Any method for her body is a decision for her '
        'and a clinician.',
  ),
  PartnerTopic(
    key: 'bath',
    tag: 'Bath and washing',
    title: 'She can have a bath. It helps.',
    summary:
        'A warm bath is one of the few things that reliably eases cramps, and '
        'the old advice to avoid bathing while bleeding is wrong.',
    doThis: const [
      PartnerPoint(
        'Run a bath, warm rather than scalding',
        'Heat relaxes the muscles that are cramping. NHS guidance lists a warm '
            'bath or shower as a way to ease period pain; fifteen to twenty '
            'minutes is plenty.',
      ),
      PartnerPoint(
        'Bring a towel and something to drink',
        'Warm water and a low period both encourage light-headedness. A glass of '
            'water within reach means she does not have to get up dripping.',
      ),
      PartnerPoint(
        'Change the bedding while she is in there',
        'It is the one job that is impossible to do once she is lying down, and '
            'the one nobody asks for.',
      ),
      PartnerPoint(
        'Keep the fresh product where she can see it',
        'Pad, tampon, cup or period underwear, placed out before she gets out. '
            'A tampon worn in the bath should be changed afterwards anyway.',
      ),
      PartnerPoint(
        'Plain water, mild soap, outside only',
        'The vagina cleans itself. Gently washing the outside with plain water is '
            'enough, and gentler than anything perfumed.',
      ),
    ],
    avoid: const [
      PartnerPoint(
        'Do not suggest douching or "washing inside"',
        'It disturbs the balance that keeps infections away and is advised '
            'against by ACOG and the NHS.',
      ),
      PartnerPoint(
        'Do not buy scented bath bombs or sprays for this',
        'Fragrance, bubbles and essential oils are the usual cause of irritation '
            'and are worse when she is already sore.',
      ),
      PartnerPoint(
        'Do not scrub or use a loofah there',
        'Gentle, then pat dry. This is not a surface that needs exfoliating.',
      ),
    ],
    source:
        'NHS guidance on period pain and ACOG guidance on vulvar care. Heavy '
        'bleeding, pain that stops her doing normal things, or a new unusual '
        'smell is a reason to see a clinician.',
  ),
  PartnerTopic(
    key: 'loss',
    tag: 'Pregnancy loss',
    title: 'After a miscarriage or loss',
    summary:
        'The first sentence matters more than anything else you will say this '
        'year. Say the plain one, then take something off her plate.',
    doThis: const [
      PartnerPoint(
        'Say "I am so sorry. This mattered to us."',
        'Tommy\u2019s and Miscarriage UK both put it this way: name the loss, '
            'then stop. "I do not know what to say" is a complete sentence and '
            'lands far better than a reason.',
      ),
      PartnerPoint(
        'Do the practical things without being asked',
        'Food, drink, rest, the school run, the messages. Tommy\u2019s suggests '
            '"I am getting you food, what do you want" instead of "let me know '
            'if you need anything".',
      ),
      PartnerPoint(
        'Ask a question small enough to answer',
        'Would you like me to listen, sit with you, or take something off your '
            'list. Then accept "nothing" as an answer.',
      ),
      PartnerPoint(
        'Check in on the hard dates',
        'The due date, the anniversary, Mother\u2019s Day, a pregnancy '
            'announcement. Warn her about announcements in advance when you can, '
            'and send one line on the day.',
      ),
      PartnerPoint(
        'Give your own grief somewhere to go',
        'Tommy\u2019s warns that leaning only on each other puts a relationship '
            'under real pressure. A friend, a group, a counsellor. Being the '
            'supporter is not the same as not grieving.',
      ),
    ],
    avoid: const [
      PartnerPoint(
        'Do not start a sentence with "at least"',
        'The single clearest rule in the bereavement guidance. "At least it was '
            'early" and "at least you can try again" both make the loss smaller '
            'than she feels it.',
      ),
      PartnerPoint(
        'Do not explain it',
        '"Everything happens for a reason", "it was not meant to be", "it was '
            'probably for the best". None of these are yours to decide.',
      ),
      PartnerPoint(
        'Do not go quiet and call it being strong',
        'Miscarriage UK describes the "pillar of strength" trap: hiding your '
            'feelings so well that you look like you do not care. Say which one '
            'is happening.',
      ),
      PartnerPoint(
        'Do not tell people before she agrees',
        'Who is told, and how much, is a joint decision. It is fine to ask one '
            'trusted person to pass the news on so neither of you has to.',
      ),
    ],
    source:
        'Tommy\u2019s, Miscarriage UK and ACOG guidance on supporting a partner '
        'after pregnancy loss. Persistent low mood, nightmares or being unable to '
        'function for weeks is a reason to see a clinician.',
  ),
  PartnerTopic(
    key: 'newborn',
    tag: 'First weeks',
    title: 'The first weeks after a birth',
    summary:
        'She is recovering from a birth and feeding a baby through the night. '
        'Your job is sleep, food, and the door.',
    doThis: const [
      PartnerPoint(
        'Take the night shift you can take',
        'NHS guidance is direct about this: a partner can do nappies and dressing '
            'in the morning so she can go back to sleep, and once feeding is '
            'established a bottle of expressed milk lets you take a night feed.',
      ),
      PartnerPoint(
        'Feed her like an athlete',
        'Snacks and water within arm\u2019s reach of wherever she feeds. '
            'Breastfeeding makes people very hungry and very thirsty, and she '
            'cannot get up with a baby on her.',
      ),
      PartnerPoint(
        'Guard the door',
        'Limit visitors in the first days and weeks, and keep the ones who come '
            'to help rather than be hosted. This is a job you can do entirely on '
            'her behalf.',
      ),
      PartnerPoint(
        'Learn the feeding basics yourself',
        'Where the lactation help is, who to call, what a good latch looks like. '
            'Not so you can coach her — so she is not the only one holding it.',
      ),
      PartnerPoint(
        'Watch for postnatal depression out loud',
        'Feeling down or hopeless, not enjoying anything, unable to sleep even '
            'when the baby sleeps. NHS guidance says talk to a GP or health '
            'visitor early, and that is easier if you say it first.',
      ),
    ],
    avoid: const [
      PartnerPoint(
        'Do not suggest she give up feeding in a hard moment',
        'It is usually a bad night talking. Listen, then ask what would help '
            'tonight.',
      ),
      PartnerPoint(
        'Do not ask her what needs doing',
        'Look around and do it. A woman three weeks after a birth should not be '
            'project-managing the house.',
      ),
      PartnerPoint(
        'Do not treat visitors as her problem',
        'If they need feeding, hosting or entertaining, that is yours to handle '
            'or postpone.',
      ),
    ],
    source:
        'NHS guidance on sleep, tiredness and postnatal depression after a baby, '
        'and standard partner guidance on breastfeeding support.',
  ),
];

/// Look one topic up by key.
PartnerTopic? partnerTopicFor(String key) {
  for (final topic in partnerTopics) {
    if (topic.key == key) return topic;
  }
  return null;
}

/// Which topics are worth showing on a given day.
///
/// The request: "don't keep it here, or show it like menstruations, cycle mode
/// changes the ways to help, ways to avoid changes too with their respective
/// info, don't just put everything at once there."
///
/// So the topics follow the same rule the care suggestions already follow - what
/// is relevant now leads, the rest is one tap behind "See all". Nothing is
/// removed from the app; it stops being a wall.
class PartnerTopicSelection {
  const PartnerTopicSelection({required this.lead, required this.rest});

  /// The topic that belongs on the page today.
  final PartnerTopic lead;

  /// Everything else, in their usual order.
  final List<PartnerTopic> rest;

  bool get hasMore => rest.isNotEmpty;
}

/// Picks the lead topic for a day.
///
/// [cycleMode] is the app's own mode, so the contraception card leads exactly
/// when contraception is what the app is already modelling. [daysSinceBirth] and
/// [weeksSinceLoss] are the two windows where a topic is not a preference but
/// the thing that is happening, so they outrank it.
///
/// The fallback is deliberately dull: with nothing known, bathing leads, because
/// it is the one topic that applies to everyone every month. Each topic keeps
/// its own phase-independent wording; only *which* one leads changes.
PartnerTopicSelection selectPartnerTopics({
  required String cycleMode,
  int? daysSinceBirth,
  int? weeksSinceLoss,
  bool hasChildren = false,
}) {
  PartnerTopic byKey(String key) => partnerTopicFor(key)!;

  String leadKey;
  if (weeksSinceLoss != null && weeksSinceLoss <= 8) {
    // A loss is the loudest thing in the room for the first weeks.
    leadKey = 'loss';
  } else if (daysSinceBirth != null && daysSinceBirth <= 56) {
    leadKey = 'newborn';
  } else if (cycleMode == 'hormonalContraception') {
    leadKey = 'contraception';
  } else if (hasChildren) {
    // With a child in the house, the newborn card is general enough to be
    // useful and specific enough to be worth reading; contraception still
    // matters, so it is second.
    leadKey = 'newborn';
  } else {
    leadKey = 'bath';
  }

  final lead = byKey(leadKey);
  return PartnerTopicSelection(
    lead: lead,
    rest: [
      for (final topic in partnerTopics)
        if (topic.key != leadKey) topic,
    ],
  );
}
