import '../date_keys.dart';

class CareReminder {
  const CareReminder({
    this.id,
    required this.date,
    required this.title,
    this.note,
    this.done = false,
    required this.createdAt,
  });
  final int? id;

  final DateTime date;

  final String title;

  final String? note;

  final bool done;
  final DateTime createdAt;
  factory CareReminder.fromMap(Map<String, Object?> map) {
    return CareReminder(
      id: map['id'] as int?,
      date: parseDateKey(map['date']! as String),
      title: map['title']! as String,
      note: map['note'] as String?,
      done: (map['done'] as num?)?.toInt() == 1,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
  Map<String, Object?> toMap() => {
    'date': dateKey(date),
    'title': title,
    'note': note,
    'done': done ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
  };
  CareReminder copyWith({
    int? id,
    DateTime? date,
    String? title,
    String? note,
    bool? done,
    bool clearNote = false,
  }) {
    return CareReminder(
      id: id ?? this.id,
      date: date ?? this.date,
      title: title ?? this.title,
      note: clearNote ? null : (note ?? this.note),
      done: done ?? this.done,
      createdAt: createdAt,
    );
  }

  @override
  String toString() => 'CareReminder($title on $date, done: $done)';
}
