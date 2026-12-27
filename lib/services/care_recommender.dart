import '../data/generic_guidance.dart';
import '../data/models/climate_snapshot.dart';
import '../data/models/preference.dart';
import '../app_info.dart';
import '../data/models/symptom.dart';
import '../utils/voice.dart';

enum CareBasis {
  // Chosen at compile time rather than looked up: these are const labels, and in
  // a build made for her the record is hers, so there is no third person to
  // credit. The partner build's wording is not merely unused here, it is absent.
  herPreference(AppInfo.herself ? 'You said this' : 'She said this'),

  reportedSymptom(
    AppInfo.herself ? 'You logged this recently' : 'She logged this recently',
  ),

  yourObservation('From your notes'),

  environment('Today\u2019s weather'),

  phase('From the phase estimate'),

  general('Just a general idea');

  const CareBasis(this.label);

  final String label;

  bool get isKnown =>
      this == CareBasis.herPreference || this == CareBasis.reportedSymptom;

  bool get isAssumption =>
      this == CareBasis.phase || this == CareBasis.environment;
}

enum CareKind { food, activity, comfort, gesture, ask, avoid, prepare, rest }

class CareSuggestion {
  const CareSuggestion({
    required this.title,
    required this.body,
    required this.basis,
    required this.kind,
    this.detail,
    this.source,
  });

  final String title;

  final String body;
  final CareBasis basis;
  final CareKind kind;

  final String? detail;

  final String? source;
  @override
  String toString() => 'CareSuggestion(${basis.name}: $title)';
}

class CareRecommender {
  const CareRecommender();

  /// A sentence that carries a value inside it, said in the voice of the build.
  ///
  /// `{x}` is filled after the lookup rather than before it, so a line quoting a
  /// preference or a temperature is rewritten as a whole sentence instead of being
  /// patched word by word.
  static String _line(String template, [String? x]) {
    final said = Voice.say(template);
    return x == null ? said : said.replaceAll('{x}', x);
  }

  /// Her own cards only - a preference, what she logged, the weather.
  ///
  /// This is the list that leads the row and the *only* one that can honestly
  /// say "she said this". It used to be padded up to five from the phase table,
  /// which was right when it was the whole row; now the written set for the
  /// phase or mode is the rest of the row, so padding here would duplicate it
  /// (and did: five padded cards plus five written ones made an eleven-dot
  /// row).
  List<CareSuggestion> personal({
    required List<Preference> preferences,
    required List<Symptom> recentSymptoms,
    required ClimateSnapshot? climate,
    required DateTime today,
    String? phaseKey,
  }) => recommend(
    preferences: preferences,
    recentSymptoms: recentSymptoms,
    climate: climate,
    today: today,
    phaseKey: phaseKey,
    limit: 2,
  );

  List<CareSuggestion> recommend({
    required List<Preference> preferences,
    required List<Symptom> recentSymptoms,
    required ClimateSnapshot? climate,
    required DateTime today,
    String? phaseKey,
    // 5, not 3. Three was leaving the row with two cards on most days, which
    // is why it read as "single item" and why "all of them" felt missing. The
    // row shows a few and "See all" opens the rest.
    int limit = 5,
  }) {
    final suggestions = <CareSuggestion>[];
    final usable = preferences.where((p) => p.canDriveSuggestions).toList()
      ..sort((a, b) {
        if (a.isHerOwn != b.isHerOwn) return a.isHerOwn ? -1 : 1;
        final aConfirmed = a.status == PreferenceStatus.confirmed;
        final bConfirmed = b.status == PreferenceStatus.confirmed;
        if (aConfirmed != bConfirmed) return aConfirmed ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    final activeSymptoms = _activeSymptoms(recentSymptoms, today);

    final herPreference = usable.where((p) => p.isHerOwn).firstOrNull;
    if (herPreference != null) {
      suggestions.add(_fromPreference(herPreference, activeSymptoms));
    }

    if (activeSymptoms.isNotEmpty) {
      suggestions.add(_fromSymptom(activeSymptoms));
    }

    if (herPreference == null) {
      final observed = usable.where((p) => !p.isHerOwn).firstOrNull;
      if (observed != null) {
        suggestions.add(_fromPreference(observed, activeSymptoms));
      }
    }

    final environmental = _fromClimate(climate);
    if (environmental != null) suggestions.add(environmental);

    final snack = _phaseSnack(phaseKey);
    if (snack != null) suggestions.add(snack);

    if (suggestions.isEmpty) {
      suggestions.add(_fallback());
    }

    final seen = <String>{};
    final unique = <CareSuggestion>[];
    for (final suggestion in suggestions) {
      if (seen.add(suggestion.title)) unique.add(suggestion);
    }

    // Pad from the phase table so the row is never one lonely card.
    //
    // Everything above is driven by what she has told the app. On a fresh
    // install - or any day with no recent symptoms and no preferences - that
    // produces one or two items, and the row then reads as "there is one
    // suggestion" rather than "here is today's short list". The plan called for
    // four or five cards with "See all" for the rest, and the cap of 5 could
    // never be reached because nothing was filling the space.
    //
    // The padding is honest about itself: these come back with
    // `CareBasis.general`, which is the dashed "estimate, not something she
    // told you" treatment, so a padded card never looks like a preference.
    if (unique.length < limit) {
      for (final item in generalForList(phaseKey)) {
        if (unique.length >= limit) break;
        if (seen.add(item.title)) unique.add(item);
      }
    }

    final picked = unique.take(limit).toList();
    if (!AppInfo.herself) return picked;
    // One funnel for every card Today can show, so a new suggestion is written to
    // a partner and rewritten for her in the same breath, without either file
    // having to remember.
    return [
      for (final item in picked)
        CareSuggestion(
          title: Voice.say(item.title),
          body: Voice.say(item.body),
          basis: item.basis,
          kind: item.kind,
          detail: item.detail == null ? null : Voice.say(item.detail!),
          source: item.source == null ? null : Voice.say(item.source!),
        ),
    ];
  }

  /// The whole phase table for [phaseKey], in order.
  ///
  /// `generalFor` applies the row's own default of two, which is correct for
  /// its own call site but is exactly the limit the padding must not inherit.
  List<CareSuggestion> generalForList(String? phaseKey) {
    return GenericGuidanceTable.forPhase(phaseKey)
        .map(
          (item) => CareSuggestion(
            title: item.title,
            body: item.body,
            basis: CareBasis.general,
            kind: CareKind.prepare,
            source: item.citation.startsWith(item.source)
                ? item.citation
                : '${item.source} \u00b7 ${item.citation}',
          ),
        )
        .toList(growable: false);
  }

  List<CareSuggestion> generalFor(String? phaseKey, {int limit = 2}) {
    return GenericGuidanceTable.forPhase(phaseKey)
        .take(limit)
        .map(
          (item) => CareSuggestion(
            title: item.title,
            body: item.body,
            basis: CareBasis.general,
            kind: CareKind.prepare,

            source: item.citation.startsWith(item.source)
                ? item.citation
                : '${item.source} \u00b7 ${item.citation}',
          ),
        )
        .toList(growable: false);
  }

  List<Symptom> _activeSymptoms(List<Symptom> symptoms, DateTime today) {
    final cutoff = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 2));
    final active =
        symptoms
            .where((s) => !s.date.isBefore(cutoff))
            .where((s) => !s.date.isAfter(today))
            .toList()
          ..sort((a, b) => b.severity.compareTo(a.severity));
    return active;
  }

  CareSuggestion _fromPreference(
    Preference preference,
    List<Symptom> symptoms,
  ) {
    final asking = symptoms.isNotEmpty;
    switch (preference.category) {
      case PreferenceCategory.food:
        return CareSuggestion(
          title: asking
              ? _line(
                    'Offer {x} without being asked',
                    _lower(preference.value),
                  )
              : _line(
                    'Something she likes: {x}',
                    _lower(preference.value),
                  ),
          body: asking
              ? 'She\u2019s having a rough day, and this is something she\u2019s said '
                    'she likes. Just have it ready \u2014 whether she wants it '
                    'right now is her call.'
              : _line(
                    'Something you can pick up or make. Small, and it shows you '
                    'were listening.',
                  ),
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.food,
        );
      case PreferenceCategory.comfort:
        return CareSuggestion(
          title: _line('Have {x} ready', _lower(preference.value)),
          body:
              'Small comforts are easier to take than an offer of help. Set it '
              'where she\u2019ll find it rather than handing it over.',
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.comfort,
        );
      case PreferenceCategory.gesture:
        return CareSuggestion(
          title: _sentenceCase(preference.value),
          body:
              'Something she\u2019s liked before. It might be welcome again '
              'today.',
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.gesture,
        );
      case PreferenceCategory.activity:
      case PreferenceCategory.dateIdea:
        return CareSuggestion(
          title: 'Plan something close to home',
          body:
              _line(
                  'She likes {x}. Keep it short \u2014 something you can drop '
                  'midway beats a big evening out.',
                  _lower(preference.value),
                ),
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.activity,
        );
      case PreferenceCategory.avoid:
        return CareSuggestion(
          title: _line('Give {x} a miss today', _lower(preference.value)),
          body:
              'She\u2019s asked to leave this alone. Knowing what to skip can '
              'matter as much as what to offer.',
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.avoid,
        );
      case PreferenceCategory.note:
        return CareSuggestion(
          title: 'Worth remembering',
          body: preference.value,
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.ask,
        );
    }
  }

  CareSuggestion _fromSymptom(List<Symptom> symptoms) {
    final worst = symptoms.first;
    final name = worst.kind.label.toLowerCase();
    final severe = worst.severity >= 3;
    if (worst.kind == SymptomKind.bleeding) {
      return CareSuggestion(
        title: 'Put supplies where she will find them',
        body:
            'She logged bleeding today. Restock quietly \u2014 asking what she '
            'needs just puts the decision back on her.',
        basis: CareBasis.reportedSymptom,
        kind: CareKind.prepare,
        detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
      );
    }
    if (worst.kind == SymptomKind.moodChange) {
      return CareSuggestion(
        title: 'Take something off her plate',
        body:
            'She\u2019s feeling low or irritable. Do a chore quietly and take a '
            'decision off her day \u2014 no need for her to explain anything.',
        basis: CareBasis.reportedSymptom,
        kind: CareKind.gesture,
        detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
      );
    }
    if (worst.kind == SymptomKind.fatigue) {
      return CareSuggestion(
        title: 'Make rest the easy option',
        body:
            'She\u2019s tired. Cancel or push something back instead of asking \u2014 '
            'an offer still leaves her to make the call.',
        basis: CareBasis.reportedSymptom,
        kind: CareKind.rest,
        detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
      );
    }
    return CareSuggestion(
      title: severe
          ? 'Ask what would actually help with the $name'
          : 'A quiet check-in about the $name',
      body: severe
          ? 'She marked this as severe. Ask straight, and be okay with '
                '\u201cnothing\u201d as the answer. Elara can\u2019t tell what\u2019s '
                'wrong \u2014 this isn\u2019t a replacement for seeing someone.'
          : 'She mentioned it recently. A quick question in passing usually '
                'lands better than a plan built around it.',
      basis: CareBasis.reportedSymptom,
      kind: CareKind.ask,
      detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
    );
  }

  CareSuggestion? _phaseSnack(String? phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return const CareSuggestion(
          title: 'A square of dark chocolate and something citrus',
          body:
              'Dark chocolate eases cramps with its magnesium, and citrus '
              'helps your body take in the iron you are losing. A small '
              'plate beats a trip to the kitchen for comfort food that '
              'spikes and crashes.',
          basis: CareBasis.phase,
          kind: CareKind.food,
          source: 'Cleveland Clinic, BBC Good Food',
        );
      case 'follicular':
        return const CareSuggestion(
          title: 'A handful of nuts and a few squares of dark chocolate',
          body:
              'Energy usually steadies now. Nuts give slow fuel and dark '
              'chocolate tops up magnesium, so a small bowl keeps you going '
              'without the later slump a sugary snack would bring.',
          basis: CareBasis.phase,
          kind: CareKind.food,
          source: 'BBC Good Food',
        );
      case 'ovulatory':
        return const CareSuggestion(
          title: 'Dark chocolate with fruit on the side',
          body:
              'Estrogen peaks and the body works harder to clear it. Dark '
              'chocolate and fresh fruit keep energy level without leaning '
              'on the sweets that tend to backfire at this stage.',
          basis: CareBasis.phase,
          kind: CareKind.food,
          source: 'NHS',
        );
      case 'luteal':
        return const CareSuggestion(
          title: 'Dark chocolate, a small mishti, or nuts',
          body:
              'Cravings climb as progesterone rises. A few squares of dark '
              'chocolate or a small mishti settles the craving with '
              'magnesium and comfort, and nuts fill the gap without the '
              'rollercoaster of milk chocolate and biscuits.',
          basis: CareBasis.phase,
          kind: CareKind.food,
          source: 'Cleveland Clinic',
        );
      default:
        return null;
    }
  }

  CareSuggestion? _fromClimate(ClimateSnapshot? climate) {
    if (climate == null) return null;
    if (climate.heatIndex >= 38) {
      return CareSuggestion(
        title: 'Keep the day indoors and cool',
        body:
            _line(
              'It\u2019s {x}\u00b0C out. A day at home is practical, not just '
              'cautious \u2014 and it spares her having to say no to going '
              'out.',
              climate.heatIndex.toStringAsFixed(0),
            ),
        basis: CareBasis.environment,
        kind: CareKind.activity,
      );
    }
    if (climate.pm25 >= 100) {
      return CareSuggestion(
        title: 'Close the windows and stay in',
        body:
            _line(
              'Air quality is poor today ({x} \u00b5g/m\u00b3). A real reason to '
              'stay in that isn\u2019t about her at all.',
              climate.pm25.toStringAsFixed(0),
            ),
        basis: CareBasis.environment,
        kind: CareKind.activity,
      );
    }
    if (climate.heatIndex >= 33) {
      return CareSuggestion(
        title: 'Have cold water and something light ready',
        body:
            'It\u2019s warm enough to be draining. Have cold water and something '
            'light to hand \u2014 better than asking if she\u2019s too hot.',
        basis: CareBasis.environment,
        kind: CareKind.comfort,
      );
    }
    return null;
  }

  CareSuggestion _fallback() {
    return const CareSuggestion(
      title: 'Ask one specific question',
      body:
          'There\u2019s nothing on record about what helps her. A question like '
          '\u201cwhat would make this evening easier\u201d will tell you more than '
          'any suggestion here \u2014 and you can save the answer to her '
          'preferences for tomorrow.',
      basis: CareBasis.general,
      kind: CareKind.ask,
    );
  }

  static String _lower(String value) {
    if (value.isEmpty) return value;
    final first = value.substring(0, 1);

    if (first != first.toLowerCase()) {
      final rest = value.substring(1);
      final looksLikeProperNoun =
          rest.isNotEmpty && rest[0] == rest[0].toUpperCase();
      if (looksLikeProperNoun) return value;
    }
    return value[0].toLowerCase() + value.substring(1);
  }

  static String _sentenceCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
