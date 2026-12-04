import '../date_keys.dart';

enum SymptomKind {
  cramps('Cramps'),
  headache('Headache'),
  fatigue('Fatigue'),
  bloating('Bloating'),
  nausea('Nausea'),
  breastTenderness('Breast tenderness'),
  moodChange('Low mood or irritability'),
  bleeding('Bleeding');

  const SymptomKind(this.label);
  final String label;

  bool get isFlow => this == SymptomKind.bleeding;

  String get scaleLow => isFlow ? 'Light' : 'Mild';
  String get scaleHigh => isFlow ? 'Heavy' : 'Severe';
  String get scaleMid => isFlow ? 'Moderate' : 'Moderate';
  static SymptomKind fromName(String name) => values.firstWhere(
    (value) => value.name == name,
    orElse: () => SymptomKind.cramps,
  );
}

class Symptom {
  const Symptom({
    this.id,
    required this.date,
    required this.kind,
    required this.severity,
    this.note,
    required this.createdAt,
  });
  final int? id;

  final DateTime date;
  final SymptomKind kind;

  final int severity;
  final String? note;
  final DateTime createdAt;
  String get severityLabel {
    switch (severity) {
      case 1:
        return kind.scaleLow;
      case 3:
        return kind.scaleHigh;
      default:
        return kind.scaleMid;
    }
  }

  factory Symptom.fromMap(Map<String, Object?> map) {
    return Symptom(
      id: map['id'] as int?,

      date: parseDateKey(map['date']! as String),
      kind: SymptomKind.fromName(map['kind']! as String),
      severity: (map['severity'] as num?)?.toInt() ?? 2,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
  Map<String, Object?> toMap() => {
    'date': dateKey(date),
    'kind': kind.name,
    'severity': severity,
    'note': note,
    'created_at': createdAt.toIso8601String(),
  };
  Symptom copyWith({
    int? id,
    DateTime? date,
    SymptomKind? kind,
    int? severity,
    String? note,
    bool clearNote = false,
  }) {
    return Symptom(
      id: id ?? this.id,
      date: date ?? this.date,
      kind: kind ?? this.kind,
      severity: severity ?? this.severity,
      note: clearNote ? null : (note ?? this.note),
      createdAt: createdAt,
    );
  }

  @override
  String toString() => 'Symptom(${kind.name} sev$severity on $date)';
}
