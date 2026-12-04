import 'package:flutter/foundation.dart';
import '../data/models/consent_record.dart';
import '../data/database_helper.dart';

enum ConsentState {
  unknown,

  notAsked,

  granted,

  revoked,

  legacyAcknowledgementDue,
}

class ConsentProvider extends ChangeNotifier {
  ConsentProvider({DatabaseHelper? database})
    : _database = database ?? DatabaseHelper.instance;
  final DatabaseHelper _database;
  ConsentState _state = ConsentState.unknown;
  ConsentRecord? _latest;
  bool _busy = false;
  String? _lastError;
  ConsentState get state => _state;
  ConsentRecord? get latest => _latest;
  bool get isBusy => _busy;
  String? get lastError => _lastError;

  bool get hasConsent => _state == ConsentState.granted;

  bool get hasFailed => _state == ConsentState.unknown && _lastError != null;

  bool get needsGate =>
      _state != ConsentState.granted && _state != ConsentState.unknown;

  Future<void> load() async {
    try {
      final latest = await _database.getLatestConsentRecord();
      _latest = latest;
      if (latest == null) {
        final cycleCount = await _database.countCycles();
        _state = cycleCount > 0
            ? ConsentState.legacyAcknowledgementDue
            : ConsentState.notAsked;
      } else {
        _state = switch (latest.action) {
          ConsentAction.granted => ConsentState.granted,
          ConsentAction.revoked => ConsentState.revoked,

          ConsentAction.acknowledgedLegacy => ConsentState.granted,
        };
      }
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not read the consent record: $error';
      _state = ConsentState.unknown;
    }
    notifyListeners();
  }

  Future<bool> grant({required ConsentMethod method}) async {
    if (_busy) return false;
    return _write(ConsentAction.granted, method);
  }

  Future<bool> acknowledgeLegacy({required ConsentMethod method}) async {
    if (_busy) return false;
    return _write(ConsentAction.acknowledgedLegacy, method);
  }

  Future<bool> _write(ConsentAction action, ConsentMethod method) async {
    _busy = true;
    notifyListeners();
    try {
      final record = await _database.addConsentRecord(
        ConsentRecord(
          action: action,
          method: method,
          recordedAt: DateTime.now(),
        ),
      );
      _latest = record;
      _state = action == ConsentAction.revoked
          ? ConsentState.revoked
          : ConsentState.granted;
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = 'Could not record that: $error';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> revoke() async {
    if (_busy) return false;
    _busy = true;
    notifyListeners();
    try {
      await _database.resetAllData();
      final record = await _database.addConsentRecord(
        ConsentRecord(
          action: ConsentAction.revoked,
          method: ConsentMethod.settings,
          recordedAt: DateTime.now(),
        ),
      );
      _latest = record;
      _state = ConsentState.revoked;
      _lastError = null;
      return true;
    } catch (error) {
      _lastError = 'Could not withdraw consent: $error';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> reload() => load();
}
