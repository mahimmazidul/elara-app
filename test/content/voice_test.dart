import 'dart:io';

import 'package:elara_app/app_info.dart';
import 'package:elara_app/data/generic_guidance.dart';
import 'package:elara_app/data/her_voice.dart';
import 'package:elara_app/data/models/preference.dart';
import 'package:elara_app/data/partner_phases.dart';
import 'package:elara_app/data/partner_topics.dart';
import 'package:elara_app/data/ways_copy.dart';
import 'package:elara_app/services/care_recommender.dart';
import 'package:elara_app/utils/voice.dart';
import 'package:flutter_test/flutter_test.dart';

/// Who is being spoken to, in each of the two releases.
///
/// Elara ships twice from one tree. `partner` is a record one person keeps about
/// another: the reader is the husband, the cycle is hers, and every sentence is
/// written that way - "what she has told you", "3 from her", "Have the grey
/// blanket ready". `herself` is the same woman's own record, where the reader and
/// the body belong to the same person, so "your period" is not a mistake - it is
/// the only correct phrasing, and "her period" is the mistake.
///
/// The ordinary phrasing for a period tracker is second person throughout, so
/// the partner build drifts toward "your cycle" one helpful sentence at a time.
/// And a herself build that kept the old wording would tell a woman about her own
/// body in the third person, which is the failure this whole exercise exists to
/// prevent. So the frame is a lint in both directions, not a style preference.
///
/// The strings live in `lib/utils/voice.dart` rather than inline in the screens,
/// which is what makes a per-voice rule possible at all: `flutter test` compiles
/// one voice into the test binary, but both instances are const and reachable
/// from it, so each can be checked without building twice.
void main() {
  /// Nouns and verbs that belong to her body and her cycle. Preceded by a
  /// second-person possessive, each is a sentence addressed to the wrong person
  /// **in the partner build**.
  const bodyNouns = [
    'period',
    'cycle',
    'symptoms',
    'bleeding',
    'flow',
    'ovulation',
    'ovulatory',
    'fertile window',
    'cramps',
    'mood',
    'body',
    'hormones',
    'last period',
    'next period',
  ];

  /// Constructions where "you" is the subject of something only she does. Also a
  /// partner-build violation.
  const herVerbs = [
    'you are on hormonal',
    'when you are on hormonal',
    'when you bleed',
    'while you bleed',
    'you are bleeding',
    'if you are pregnant',
    'when you ovulate',
    'when you log a period',
  ];

  /// Words that point at a third party. A violation **in the herself build**.
  final thirdPerson = RegExp(
    r'\b(she|her|hers|him|his|he|wife|woman|girlfriend|partner)\b',
    caseSensitive: false,
  );

  RegExp bodyOf(String noun) =>
      RegExp('\\b(your|you)\\s+$noun\\b', caseSensitive: false);

  List<String> check(String where, String text, {required bool partnerFrame}) {
    final out = <String>[];
    final lower = text.toLowerCase();
    if (partnerFrame) {
      for (final verb in herVerbs) {
        if (lower.contains(verb)) {
          out.add('$where: "$verb" in ${text.trim()}');
        }
      }
      for (final noun in bodyNouns) {
        if (bodyOf(noun).hasMatch(text)) {
          out.add('$where: "your $noun" in ${text.trim()}');
        }
      }
    } else {
      final m = thirdPerson.firstMatch(text);
      if (m != null) {
        out.add('$where: "${m.group(0)}" in ${text.trim()}');
      }
    }
    return out;
  }

  /// The screens that are allowed to keep third-person copy, and why.
  ///
  /// This is a ratchet, not a pardon: each entry carries the count that exists
  /// today, and a new hardcoded sentence in one of these files fails the build.
  /// Deleting a value from this map is the intended direction.
  const screensKeepingPartnerVoice = <String, (int, String)>{
    // The handbook is instructions addressed to him. Her release does not get a
    // rewritten handbook, it gets the same one with a line at the door saying
    // whose voice it is in - the banner in Voice.guideAudienceNote. Rewriting it
    // would throw away the thing it is good at.
    'lib/screens/care/partner_guide_screen.dart': (
      5,
      'the handbook, kept in his voice on purpose',
    ),
    'lib/screens/care/partner_topics_screen.dart': (
      3,
      'same: topics written for him to act on',
    ),
    // The gate asks a person to attest that the woman they record knows about
    // it - a claim only a second person can make. Her build no longer asks it:
    // the attestation is selected out at compile time by `AppInfo.herself`, so
    // those seven sentences are in the partner APK and absent from hers. The
    // count is the partner build's, and her first run has its own copy, checked
    // by `consent_gate_test` under both defines.
    'lib/screens/consent/consent_screen.dart': (
      7,
      'the attestation exists only in the partner build, by branch',
    ),
    'lib/screens/settings/privacy_data_section.dart': (
      3,
      'the record of that attestation',
    ),
    // Elara of Aetolia, a woman in Greek myth. Third person is the point.
    'lib/screens/settings/about_section.dart': (
      2,
      'the myth the app is named after',
    ),
  };

  test('the partner build never calls her body yours', () {
    final violations = <String>[
      for (final s in Voice.partner.strings)
        ...check('voice.dart', s, partnerFrame: true),
    ];

    for (final file in Directory(
      'lib/screens',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        violations.addAll(
          check('${file.path}:${i + 1}', line, partnerFrame: true),
        );
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          'These address the reader as the person whose cycle it is. In the '
          'partner build the reader is the husband and the cycle is hers: write '
          '"her period", "what she felt", "while she is on hormonal '
          'contraception" - or move the sentence into Voice so both releases '
          'can say their own version.\n${violations.join('\n')}',
    );
  });

  test('the herself build never talks about the woman in the third person', () {
    // The mirror image, and the reason the neutral option was rejected: her app
    // has to be as personal as his, not an app with nobody in it. Every string
    // of hers is checked except the handbook banner, which is the one sentence
    // that is allowed to name a second person - it exists to say "this part is
    // written to him".
    final violations = <String>[];
    for (var i = 0; i < Voice.herself.strings.length; i++) {
      if (Voice.herself.guideAudienceNote == Voice.herself.strings[i]) continue;
      violations.addAll(
        check(
          'voice.dart[herself]',
          Voice.herself.strings[i],
          partnerFrame: false,
        ),
      );
    }

    expect(
      violations,
      isEmpty,
      reason:
          'This build is addressed to the person who has the cycle. A '
          '"she" here is a woman reading about her own body in the third '
          'person.\n${violations.join('\n')}',
    );
  });

  test('the handbook keeps his voice, and her build says whose it is', () {
    // Not translated. If the banner ever goes null in her build, the handbook
    // silently becomes instructions addressed to a stranger.
    expect(Voice.partner.guideAudienceNote, isNull);
    final note = Voice.herself.guideAudienceNote;
    expect(note, isNotNull);
    expect(note, contains('him'));
    expect(
      Voice.partner.strings.where((s) => s.contains('written to him')),
      isEmpty,
    );
  });

  test('the screens hold no voice the ratchet has not agreed to', () {
    // The guard against the next contributor, and the next tired midnight edit:
    // a third-person sentence written inline in a screen cannot reach her build.
    final seen = <String, int>{};
    final violations = <String>[];
    final literal = RegExp(r"'((?:[^'\\]|\\.)*)'");

    for (final file in Directory(
      'lib/screens',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/');
      var hits = 0;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        for (final m in literal.allMatches(line)) {
          final s = m.group(1)!;
          if (s.length < 4 || s.length > 220) continue;
          if (thirdPerson.hasMatch(s)) hits++;
        }
      }
      seen[path] = hits;
      final allowed = screensKeepingPartnerVoice[path];
      if (hits > 0 && allowed == null) {
        violations.add(
          '$path: $hits third-person sentence(s) hardcoded in a screen. '
          'Voice.current has a field for this, or a new one belongs there.',
        );
      } else if (allowed != null && hits > allowed.$1) {
        violations.add(
          '$path: grew from ${allowed.$1} to $hits hardcoded third-person '
          'sentences (${allowed.$2}).',
        );
      }
    }

    expect(
      violations,
      isEmpty,
      reason:
          '${violations.join('\n')}\n\nCounts as seen: '
          '${entries(seen)}',
    );
  });

  test('both voices are whole', () {
    // A field that exists in one voice and not the other is how a fallback gets
    // born. The const constructor makes that a compile error; this catches the
    // quieter version - a string emptied out to satisfy the sweep above.
    // Her build carries exactly one string the partner build has no counterpart
    // for: the line that tells her the handbook is written to him. Anything else
    // that diverges in count is a field somebody filled on one side only.
    expect(
      Voice.herself.strings.length,
      Voice.partner.strings.length + 1,
      reason: 'partner: ${Voice.partner.strings.length}, '
          'herself: ${Voice.herself.strings.length}',
    );
    for (final v in [Voice.partner, Voice.herself]) {
      final who = v.isHerself ? 'herself' : 'partner';
      for (final s in v.strings) {
        expect(s.trim().isEmpty, isFalse, reason: '$who has an empty string');
        expect(s, isNot(contains('{n}')), reason: '$who: unfilled template');
        expect(
          s,
          isNot(contains('{latest}')),
          reason: '$who: unfilled template',
        );
        expect(
          s,
          isNot(contains('{usual}')),
          reason: '$who: unfilled template',
        );
      }
    }
  });

  /// The content the app publishes as advice. Every sentence in these files
  /// reaches a screen, so every one of them needs a version for each reader.
  const contentFiles = [
    'lib/data/ways_copy.dart',
    'lib/data/partner_phases.dart',
    'lib/data/partner_topics.dart',
    'lib/data/generic_guidance.dart',
    'lib/services/care_recommender.dart',
    'lib/data/models/preference.dart',
    'lib/screens/consent/consent_screen.dart',
  ];

  /// Third person, narrowly: the words that make a woman the subject of a
  /// sentence about her own body. "Women" and "a partner" are not that - the
  /// evidence base is a survey of women, and her build still cites it.
  final aboutSomeoneElse = RegExp(
    r'\b(she|her|hers|him|his)\b',
    caseSensitive: false,
  );

  /// Lines chosen in the source instead of through the table, because they are
  /// const literals: the chips name who a fact came from, and the attestation is
  /// a sentence that must not exist at all in her APK rather than a sentence
  /// addressed differently. `AppInfo.herself` picks them at compile time.
  const chosenInTheSource = {
    'She said this',
    'She logged this recently',
    'She told you',
    'This is someone else\u2019s health information.',
    'She knows, and this is fine',
    'Someone else entered these dates, so Elara won\u2019t assume they were agreed to.',
    'This is a shared decision. Elara works best when she knows it\u2019s there '
        'and you\u2019re happy for her to use it.',
    'Elara keeps a menstrual cycle record so a partner can care for her '
        'better. That\u2019s someone else\u2019s health information, so it asks '
        'before it starts.',
    'This records that you said you\u2019ve talked with her. Elara can\u2019t '
        'verify that, and doesn\u2019t treat it as her consent.',
  };

  test('every line of advice has a version for each reader', () {
    // The table is keyed by the partner build's exact rendered string, so this is
    // a coverage check rather than a review: a sentence written to a partner that
    // nobody rewrote cannot hide, because it fails here instead of turning up on a
    // screenshot three weeks later.
    final unwritten = <String>[];

    for (final path in contentFiles) {
      final file = File(path);
      if (!file.existsSync()) {
        unwritten.add('$path: gone; the content census pointed at it');
        continue;
      }
      for (final text in literalsIn(file.readAsStringSync())) {
        if (text.length < 10 || !aboutSomeoneElse.hasMatch(text)) continue;
        if (chosenInTheSource.contains(text)) continue;
        if (!herselfLines.containsKey(text)) {
          unwritten.add(
            '$path: ${text.length > 70 ? '${text.substring(0, 70)}\u2026' : text}',
          );
        }
      }
    }

    expect(
      unwritten,
      isEmpty,
      reason:
          'These are addressed to a partner and have no entry in '
          'lib/data/her_voice.dart, so a build made for her would read them in '
          'the third person:\n${unwritten.join('\n')}',
    );
  });

  test('the rewritten lines keep the shape of the originals', () {
    // A shorter sentence is a sentence with something missing. Most of these are
    // near-identical in length; the tolerance is for "she" -> "you" contractions
    // and for the few lines where the partner build needed a name for the act of
    // telling someone.
    for (final entry in herselfLines.entries) {
      expect(entry.value.trim().isEmpty, isFalse, reason: entry.key);
      expect(
        entry.value.length,
        greaterThan(entry.key.length * 2 ~/ 3),
        reason: '${entry.key}\n -> ${entry.value}',
      );
      expect(
        '{x}'.allMatches(entry.value).length,
        '{x}'.allMatches(entry.key).length,
        reason: 'placeholder lost: ${entry.key}',
      );
    }
  });

  test('the rewritten lines are typeset like the originals', () {
    // Twelve lines drifted this way while they were being written: an em dash
    // left as a hyphen, a curly apostrophe left as a straight one. Nothing breaks
    // when that happens, which is the problem - the two builds simply look like
    // they were set by different people.
    //
    // The rule is per line, not global, and it is only about *mixing*. The app's
    // own copy is not uniform: the topic headings read "Don't explain her body to
    // her" with a straight quote while other lines use "She’s" with a curly one,
    // and that is the published typography this build has to match. A rewrite is
    // also free to lose the mark entirely - "She’s asked to leave this alone"
    // becomes "You asked to leave this alone" and needs no apostrophe at all.
    bool dashes(String s) => s.contains('—');
    bool hyphen(String s) => s.contains(' - ');
    bool curly(String s) => s.contains('’');
    bool straight(String s) => s.contains("'");
    final mixed = <String>[];
    for (final entry in herselfLines.entries) {
      final k = entry.key, v = entry.value;
      if ((dashes(k) && hyphen(v)) || (hyphen(k) && dashes(v))) {
        mixed.add('dash: $v');
      }
      if ((curly(k) && straight(v) && !curly(v)) || (straight(k) && curly(v))) {
        mixed.add('apostrophe: $v');
      }
    }
    expect(mixed, isEmpty, reason: mixed.take(4).join('\n'));
  });

  test('what the app renders is addressed to the reader it has', () {
    // A preference she stated and a day with nothing logged: the pair that makes
    // the recommender produce every kind of card it can from published content.
    final stated = Preference(
      category: PreferenceCategory.food,
      value: 'khichuri',
      source: PreferenceSource.herAnswer,
      status: PreferenceStatus.confirmed,
      shared: true,
      updatedAt: DateTime(2026, 12, 1),
    );
    final todaySuggestions = const CareRecommender().recommend(
      preferences: [stated],
      recentSymptoms: [],
      climate: null,
      today: DateTime(2026, 12, 21),
      limit: 8,
    );

    // The behavioural half: not whether the table is complete, but whether what
    // comes out of the read boundary is in the right voice for this build.
    final lines = <String>[
      for (final key in waysKeys) ...[
        for (final card in waysHelpSuggestions(key)) ...[
          card.title,
          card.body,
          if (card.detail != null) card.detail!,
          if (card.source != null) card.source!,
        ],
        for (final item in waysAvoidItems(key)) ...[
          item.title,
          item.body,
        ],
        for (final food in waysCopyFor(key).foods) ...[
          food.name,
          food.why,
        ],
        if (waysCopyFor(key).aka != null) waysCopyFor(key).aka!,
        waysCopyFor(key).source,
      ],
      for (final phase in partnerPhases) ...[
        phase.name,
        phase.timing,
        phase.aka,
        phase.whatHappens,
        ...phase.doThis,
        ...phase.skip,
        for (final food in phase.foods) ...[food.name, food.why],
        for (final avoid in partnerAvoidFor(phase.phaseKey)) ...[
          avoid.title,
          avoid.body,
        ],
      ],
      for (final topic in partnerTopics) ...[
        topic.tag,
        topic.title,
        topic.summary,
        topic.source,
        for (final point in topic.doThis) ...[point.title, point.body],
        for (final point in topic.avoid) ...[point.title, point.body],
      ],
      for (final point in [...partnerGroundRules, ...partnerModes]) ...[
        point.title,
        point.body,
      ],
      for (final phase in [...waysKeys, null])
        for (final item in GenericGuidanceTable.forPhase(phase)) ...[
          item.title,
          item.body,
          item.source,
          item.citation,
        ],
      for (final basis in CareBasis.values) basis.label,
      for (final source in PreferenceSource.values) source.label,
      for (final suggestion in todaySuggestions) ...[
        suggestion.title,
        suggestion.body,
        if (suggestion.detail != null) suggestion.detail!,
      ],
    ];

    final aboutHer = <String>[
      for (final line in lines)
        if (aboutSomeoneElse.hasMatch(line)) line,
    ];

    if (AppInfo.herself) {
      expect(
        aboutHer,
        isEmpty,
        reason:
            'A build made for the person who has the cycle is reading advice '
            'addressed to somebody else:\n${aboutHer.take(6).join('\n')}',
      );
      // The mirror of that, in the only direction this binary can prove it: the
      // same surfaces still carry the partner build's frame when the partner
      // build is the one running, so a rewrite can never have flattened the two
      // releases into one neutral voice.
      expect(lines.length, greaterThan(400));
      final blanks = [
        for (final line in lines)
          if (line.trim().isEmpty) line,
      ];
      // Exactly one blank is by design. `partnerAvoidFor` splits a skip line at the
      // first full stop, and the luteal "bringing up PMS during a disagreement"
      // entry is a single sentence, so its body is empty in the partner build too.
      // A second blank would mean a card whose text was dropped rather than
      // rewritten.
      expect(
        blanks.length,
        1,
        reason: '${blanks.length} blank lines out of ${lines.length}',
      );
    } else {
      expect(
        aboutHer.length,
        greaterThan(100),
        reason:
            'The partner release lost its voice: only ${aboutHer.length} of '
            '${lines.length} lines still say who the advice is about.',
      );
    }
  });

  test('the voice is compiled in, not chosen at run time', () {
    // The test binary is built without --dart-define, so it is the partner
    // release; CI runs this same file with ELARA_AUDIENCE=herself, where the
    // mirror assertion is the one that would fail if the two were swapped.
    expect(AppInfo.audiences, contains(AppInfo.audience));
    expect(Voice.current.isHerself, AppInfo.isHerself);
    expect(
      Voice.current.periodStartedQuestion,
      AppInfo.isHerself
          ? 'Has your period started?'
          : 'Has her period started?',
    );
    expect(Voice.herself.periodStartedQuestion, 'Has your period started?');
    expect(Voice.partner.periodStartedQuestion, 'Has her period started?');
  });
}

String entries(Map<String, int> seen) {
  final parts = [
    for (final e in seen.entries)
      if (e.value > 0) '${e.key}: ${e.value}',
  ];
  return parts.isEmpty ? 'none' : parts.join(', ');
}

/// What the Dart compiler does to a string literal: `\u2019` is the character
/// it names, `\'` is a quote. The table is keyed by run-time strings, so the
/// Every string literal in Dart source, as the compiler reads it: adjacent
/// literals joined, escapes resolved, comments ignored. A literal containing
/// `${` is dropped, because its value does not exist until run time - the
/// templates in `care_recommender` are written with a literal `{x}` for exactly
/// this reason.
List<String> literalsIn(String src) {
  final out = <String>[];
  final acc = StringBuffer();
  final length = src.length;

  void flush() {
    if (acc.isNotEmpty) out.add(acc.toString());
    acc.clear();
  }

  var i = 0;
  while (i < length) {
    final c = src[i];
    if (c == '/' && i + 1 < length && src[i + 1] == '/') {
      while (i < length && src[i] != '\n') {
        i++;
      }
      continue;
    }
    if (c == '/' && i + 1 < length && src[i + 1] == '*') {
      i += 2;
      while (i + 1 < length && !(src[i] == '*' && src[i + 1] == '/')) {
        i++;
      }
      i += 2;
      continue;
    }
    if (c != "'" && c != '"') {
      i++;
      continue;
    }

    final quote = c;
    final piece = StringBuffer();
    var interpolated = false;
    var closed = false;
    i++;
    while (i < length) {
      if (src[i] == r'\') {
        final next = i + 1 < length ? src[i + 1] : '';
        if (next == 'u' && i + 5 < length) {
          final braced = src[i + 2] == '{';
          final from = braced ? i + 3 : i + 2;
          final end = braced ? src.indexOf('}', from) : from + 4;
          if (end > from) {
            piece.writeCharCode(
              int.parse(src.substring(from, end), radix: 16),
            );
            i = braced ? end + 1 : end;
            continue;
          }
        }
        piece.write(const {'n': '\n', 't': '\t', 'r': '\r'}[next] ?? next);
        i += 2;
        continue;
      }
      if (src[i] == r'$' && i + 1 < length && src[i + 1] == '{') {
        interpolated = true;
      }
      if (src[i] == quote) {
        closed = true;
        i++;
        break;
      }
      if (src[i] == '\n') break; // unterminated: not a literal
      piece.write(src[i]);
      i++;
    }
    if (!closed) {
      acc.clear();
      continue;
    }
    if (interpolated) {
      acc.clear();
      continue;
    }
    acc.write(piece);

    // Adjacent with only whitespace or line comments in between means the same
    // string, continued. A comma or a colon means a different one.
    var j = i;
    while (j < length) {
      if (src[j] == ' ' ||
          src[j] == '\t' ||
          src[j] == '\n' ||
          src[j] == '\r') {
        j++;
        continue;
      }
      if (src[j] == '/' && j + 1 < length && src[j + 1] == '/') {
        while (j < length && src[j] != '\n') {
          j++;
        }
        continue;
      }
      break;
    }
    if (j < length && src[j] == quote) {
      i = j;
      continue;
    }
    flush();
  }
  return out;
}

/// The table spells non-ASCII as `\u2019`; the source scan has already resolved
/// that to the character, so the keys have to be read the same way.
String decodeEscapes(String raw) {
  final out = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (raw[i] != r'\' || i + 1 >= raw.length) {
      out.write(raw[i]);
      continue;
    }
    final next = raw[++i];
    if (next == 'u' && i + 4 < raw.length) {
      out.writeCharCode(int.parse(raw.substring(i + 1, i + 5), radix: 16));
      i += 4;
      continue;
    }
    out.write({'n': '\n', 't': '\t'}[next] ?? next);
  }
  return out.toString();
}
