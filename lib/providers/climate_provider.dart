import 'package:flutter/foundation.dart';
import '../data/models/climate_snapshot.dart';
import '../services/climate_service.dart';

class ClimateProvider extends ChangeNotifier {
  ClimateProvider({ClimateService? climateService})
    : _service = climateService ?? ClimateService();
  final ClimateService _service;
  ClimateSnapshot? _snapshot;
  bool _isLoading = false;
  String? _lastError;
  ClimateSnapshot? get snapshot => _snapshot;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  bool get isFallback => _snapshot?.isFallback ?? false;

  Future<ClimateSnapshot?> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _snapshot = await _service.getTodayClimate();
      _lastError = null;
    } catch (error) {
      _lastError = 'Could not read the weather: $error';
      _snapshot ??= ClimateSnapshot.seasonalFallback(DateTime.now());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return _snapshot;
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
