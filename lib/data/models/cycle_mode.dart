import '../../providers/settings_keys.dart';

enum CycleMode {
  predicting,

  hormonalContraception,

  paused;

  bool get predicts => this == CycleMode.predicting;

  String get summary {
    switch (this) {
      case CycleMode.predicting:
        return 'Estimating the next period from recorded history';
      case CycleMode.hormonalContraception:
        return 'Forecast paused: hormonal contraception';
      case CycleMode.paused:
        return 'Forecast paused: history kept as it is';
    }
  }

  String get storageKey {
    switch (this) {
      case CycleMode.predicting:
        return 'predicting';
      case CycleMode.hormonalContraception:
        return 'hormonal_contraception';
      case CycleMode.paused:
        return 'paused';
    }
  }

  static CycleMode fromStorageKey(String? key) {
    switch (key) {
      case 'hormonal_contraception':
        return CycleMode.hormonalContraception;
      case 'paused':
        return CycleMode.paused;
      case 'predicting':
        return CycleMode.predicting;
      default:
        return (key == null || key.isEmpty)
            ? CycleMode.predicting
            : CycleMode.paused;
    }
  }
}

enum PauseReason {
  pregnancy,
  loss,
  postpartum,
  other;

  String get storageKey {
    switch (this) {
      case PauseReason.pregnancy:
        return 'pregnancy';
      case PauseReason.loss:
        return 'loss';
      case PauseReason.postpartum:
        return 'postpartum';
      case PauseReason.other:
        return 'other';
    }
  }

  static PauseReason? fromStorageKey(String? key) {
    switch (key) {
      case 'pregnancy':
        return PauseReason.pregnancy;
      case 'loss':
        return PauseReason.loss;
      case 'postpartum':
        return PauseReason.postpartum;
      case 'other':
        return PauseReason.other;
      default:
        return null;
    }
  }
}

CycleMode cycleModeFromSettings(Map<String, String> settings) =>
    CycleMode.fromStorageKey(settings[SettingsKeys.cycleMode]);
PauseReason? pauseReasonFromSettings(Map<String, String> settings) =>
    PauseReason.fromStorageKey(settings[SettingsKeys.pauseReason]);
