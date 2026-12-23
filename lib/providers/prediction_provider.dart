import 'package:flutter/widgets.dart';
import '../data/date_keys.dart';
import '../models/elara_result.dart';
import '../services/prediction_service.dart';

class PredictionProvider extends ChangeNotifier with WidgetsBindingObserver {
  PredictionProvider({
    PredictionService? predictionService,
    DateTime Function()? clock,
  }) : _service = predictionService ?? PredictionService(),
       _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
    _visibleDay = dateOnly(_clock());
  }
  final PredictionService _service;
  final DateTime Function() _clock;
  late DateTime _visibleDay;
  ElaraResult? _result;
  bool _isLoading = false;
  String? _lastError;
  DateTime? _lastUpdated;
  Future<ElaraResult?>? _inFlight;

  int _seenCycleRevision = -1;
  int _seenSettingsRevision = -1;

  bool _disposed = false;
  ElaraResult? get result => _result;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;
  DateTime? get lastUpdated => _lastUpdated;
  bool get hasResult => _result != null;

  bool get needsHistory => !_isLoading && _result == null && _lastError == null;

  Future<ElaraResult?> refresh({bool force = false}) async {
    final pending = _inFlight;
    if (pending != null && !force) return pending;
    final future = _run();
    _inFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlight, future)) _inFlight = null;
    }
  }

  Future<ElaraResult?> _run() async {
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _service.predict();
      _result = result;
      _lastUpdated = _clock();
      _lastError = null;
      return result;
    } catch (error) {
      _lastError = 'Could not update the prediction: $error';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> syncDependencies({
    required int cycleRevision,
    required int settingsRevision,
  }) async {
    final changed =
        cycleRevision != _seenCycleRevision ||
        settingsRevision != _seenSettingsRevision;
    _seenCycleRevision = cycleRevision;
    _seenSettingsRevision = settingsRevision;
    if (!changed || _isLoading) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_disposed) return;
      refresh();
    });
  }

  /// Recomputes when the local calendar day changes, not merely when the app
  /// is resumed. The immediate notification also repaints a date-only header
  /// if the prediction service has no history or cannot produce a result.
  /// Public so the running-clock behavior can be tested without waiting for a
  /// real midnight.
  void checkCalendarDay() {
    if (_disposed) return;
    final today = dateOnly(_clock());
    if (today == _visibleDay) return;
    _visibleDay = today;
    refresh(force: true);
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkCalendarDay();
      refresh();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _service.dispose();
    super.dispose();
  }
}
