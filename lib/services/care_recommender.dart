import '../data/generic_guidance.dart';
import '../data/models/climate_snapshot.dart';
import '../data/models/preference.dart';
import '../data/models/symptom.dart';

enum CareBasis {
  herPreference('She told you this'),

  reportedSymptom('She reported this recently'),

  yourObservation('From your notes'),

  environment('Because of today\u2019s weather'),

  phase('From the estimated phase'),

  general('A general idea');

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

  List<CareSuggestion> recommend({
    required List<Preference> preferences,
    required List<Symptom> recentSymptoms,
    required ClimateSnapshot? climate,
    required DateTime today,
    int limit = 3,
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

    if (suggestions.isEmpty) {
      suggestions.add(_fallback());
    }

    final seen = <String>{};
    final unique = <CareSuggestion>[];
    for (final suggestion in suggestions) {
      if (seen.add(suggestion.title)) unique.add(suggestion);
    }
    return unique.take(limit).toList();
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
              ? 'Offer ${_lower(preference.value)} without being asked'
              : 'Something she likes: ${_lower(preference.value)}',
          body: asking
              ? 'She is having a hard day and this is something she has said '
                    'she likes. Making it available is a gesture; whether she '
                    'wants it now is still hers to decide.'
              : 'A concrete thing you can prepare or pick up. It costs little '
                    'and it shows you were paying attention.',
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.food,
        );
      case PreferenceCategory.comfort:
        return CareSuggestion(
          title: 'Have ${_lower(preference.value)} ready',
          body:
              'Small practical comforts are easier to accept than offers of '
              'help. Put it where she will find it rather than presenting it.',
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.comfort,
        );
      case PreferenceCategory.gesture:
        return CareSuggestion(
          title: _sentenceCase(preference.value),
          body:
              'A thoughtful gesture she has appreciated before and may '
              'welcome again today.',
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
              'She enjoys ${_lower(preference.value)}. A short version that '
              'can be abandoned midway is safer than a big evening.',
          basis: preference.isHerOwn
              ? CareBasis.herPreference
              : CareBasis.yourObservation,
          kind: CareKind.activity,
        );
      case PreferenceCategory.avoid:
        return CareSuggestion(
          title: 'Give ${_lower(preference.value)} a miss today',
          body:
              'She has asked for this to be left alone. Knowing what not to '
              'do is as useful as knowing what to offer.',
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
            'She recorded bleeding today. Restocking without comment tends '
            'to land better than asking whether she needs anything.',
        basis: CareBasis.reportedSymptom,
        kind: CareKind.prepare,
        detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
      );
    }
    if (worst.kind == SymptomKind.moodChange) {
      return CareSuggestion(
        title: 'Take something off her plate',
        body:
            'She noted feeling low or irritable. Doing a chore quietly '
            'removes a decision from her day without asking her to explain '
            'anything.',
        basis: CareBasis.reportedSymptom,
        kind: CareKind.gesture,
        detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
      );
    }
    if (worst.kind == SymptomKind.fatigue) {
      return CareSuggestion(
        title: 'Make rest the easy option',
        body:
            'She reported fatigue. Cancel or postpone something rather than '
            'asking whether she wants to \u2014 the offer still leaves her the '
            'work of deciding.',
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
          ? 'She reported this as severe. Ask directly and be ready to do '
                'nothing if that is the answer. Elara cannot tell what is wrong '
                'and is not a substitute for seeing someone about it.'
          : 'She mentioned it recently. A short question in passing is usually '
                'more welcome than a plan built around it.',
      basis: CareBasis.reportedSymptom,
      kind: CareKind.ask,
      detail: '${worst.kind.label}: ${worst.severityLabel.toLowerCase()}',
    );
  }

  CareSuggestion? _fromClimate(ClimateSnapshot? climate) {
    if (climate == null) return null;
    if (climate.heatIndex >= 38) {
      return CareSuggestion(
        title: 'Keep the day indoors and cool',
        body:
            'The heat index is ${climate.heatIndex.toStringAsFixed(0)}\u00b0C. '
            'Suggesting something at home is practical rather than cautious, '
            'and it saves her from having to say no to going out.',
        basis: CareBasis.environment,
        kind: CareKind.activity,
      );
    }
    if (climate.pm25 >= 100) {
      return CareSuggestion(
        title: 'Close the windows and stay in',
        body:
            'Air quality is poor today at ${climate.pm25.toStringAsFixed(0)} '
            '\u00b5g/m\u00b3. A reason to keep plans indoors that has nothing to '
            'do with her.',
        basis: CareBasis.environment,
        kind: CareKind.activity,
      );
    }
    if (climate.heatIndex >= 33) {
      return CareSuggestion(
        title: 'Have cold water and something light ready',
        body:
            'It is warm enough to be draining. Small preparations are more '
            'useful than asking whether she is too hot.',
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
          'Elara has nothing recorded about what she finds helpful. A '
          'question like "what would make this evening easier" tells you more '
          'than any suggestion here, and you can add the answer to her '
          'preferences so tomorrow is better.',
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
