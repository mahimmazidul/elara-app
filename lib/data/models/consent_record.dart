import '../date_keys.dart';

enum ConsentAction { granted, revoked, acknowledgedLegacy }

enum ConsentMethod { setup, upgrade, settings }

class ConsentRecord {
  const ConsentRecord({
    this.id,
    required this.action,
    required this.method,
    required this.recordedAt,
  });
  final int? id;
  final ConsentAction action;
  final ConsentMethod method;
  final DateTime recordedAt;
  factory ConsentRecord.fromMap(Map<String, Object?> map) {
    return ConsentRecord(
      id: map['id'] as int?,
      action: ConsentAction.values.byName(map['action']! as String),
      method: ConsentMethod.values.byName(map['method']! as String),
      recordedAt: DateTime.parse(map['recorded_at']! as String),
    );
  }
  Map<String, Object?> toMap() => {
    'action': action.name,
    'method': method.name,
    'recorded_at': timestampKey(recordedAt),
  };
  @override
  String toString() => 'ConsentRecord(${action.name}, ${method.name})';
}
