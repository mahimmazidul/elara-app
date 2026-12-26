import 'dart:io';

import 'package:elara_app/app_info.dart';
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
    // The attestation can only be made by someone other than the person whose
    // data it is. Her build should not reach it at all, which is the next step
    // (docs/READER_MODES_PLAN.md, stage 0), not a wording change.
    'lib/screens/consent/consent_screen.dart': (
      7,
      'the partner attestation, pending its own first run',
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
