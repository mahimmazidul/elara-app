import '../../app_info.dart';

enum PreferenceCategory {
  food('Food and drink'),

  activity('Activities'),

  comfort('Comfort'),

  gesture('Gestures'),

  avoid('Better avoided'),

  dateIdea('Dates'),

  note('Notes');

  const PreferenceCategory(this.label);

  final String label;
  static PreferenceCategory fromName(String name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => PreferenceCategory.note,
  );
}

enum PreferenceSource {
  partnerObservation('You noticed this'),

  // Compile time, like the other chips: in her build this column is her own
  // answer and the other one is what she noticed, so the sentence about a third
  // person is not a string her app carries.
  herAnswer(AppInfo.herself ? 'You stated this' : 'She told you');

  const PreferenceSource(this.label);
  final String label;
  static PreferenceSource fromName(String name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => PreferenceSource.partnerObservation,
  );
}

enum PreferenceStatus {
  unconfirmed('Unconfirmed'),

  confirmed('Confirmed');

  const PreferenceStatus(this.label);
  final String label;
  static PreferenceStatus fromName(String name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => PreferenceStatus.unconfirmed,
  );
}

class Preference {
  const Preference({
    this.id,
    required this.category,
    required this.value,
    required this.source,
    required this.status,
    required this.shared,
    required this.updatedAt,
  });
  final int? id;
  final PreferenceCategory category;

  final String value;
  final PreferenceSource source;
  final PreferenceStatus status;

  final bool shared;
  final DateTime updatedAt;

  bool get canDriveSuggestions =>
      source == PreferenceSource.herAnswer ? shared : true;

  bool get isHerOwn => source == PreferenceSource.herAnswer;
  factory Preference.fromMap(Map<String, Object?> map) {
    return Preference(
      id: map['id'] as int?,
      category: PreferenceCategory.fromName(map['category']! as String),
      value: map['value']! as String,
      source: PreferenceSource.fromName(map['source']! as String),
      status: PreferenceStatus.fromName(map['status']! as String),
      shared: (map['shared'] as num? ?? 0) != 0,
      updatedAt: DateTime.parse(map['updated_at']! as String),
    );
  }
  Map<String, Object?> toMap() => {
    'category': category.name,
    'value': value,
    'source': source.name,
    'status': status.name,
    'shared': shared ? 1 : 0,
    'updated_at': updatedAt.toIso8601String(),
  };
  Preference copyWith({
    int? id,
    PreferenceCategory? category,
    String? value,
    PreferenceSource? source,
    PreferenceStatus? status,
    bool? shared,
    DateTime? updatedAt,
  }) {
    return Preference(
      id: id ?? this.id,
      category: category ?? this.category,
      value: value ?? this.value,
      source: source ?? this.source,
      status: status ?? this.status,
      shared: shared ?? this.shared,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'Preference(${category.name}, ${source.name}, ${status.name}: $value)';
}
