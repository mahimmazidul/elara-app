import 'package:flutter/widgets.dart';
import '../models/elara_result.dart';
import '../services/prediction_service.dart';

class PredictionProvider extends ChangeNotifier with WidgetsBindingObserver {
  PredictionProvider({PredictionService? predictionService})
    : _service = predictionService ?? PredictionService() {
    WidgetsBinding.instance.addObserver(this);
  }
  final PredictionService _service;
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
      _lastUpdated = DateTime.now();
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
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
