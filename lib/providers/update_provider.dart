import 'package:flutter/foundation.dart';
import '../app_info.dart';
import '../services/update_service.dart';

enum UpdateStatus { idle, checking, current, available, failed }

class UpdateProvider extends ChangeNotifier {
  UpdateProvider({
    UpdateService? service,
    String? installedVersion,
    DateTime Function()? clock,

    void Function(DateTime checkedAt)? onChecked,
  }) : _service = service ?? UpdateService(),
       installedVersion = installedVersion ?? AppInfo.version,
       _clock = clock ?? DateTime.now,
       _onChecked = onChecked;
  final UpdateService _service;
  final DateTime Function() _clock;
  final void Function(DateTime checkedAt)? _onChecked;

  final String installedVersion;
  UpdateStatus _status = UpdateStatus.idle;
  ReleaseInfo? _release;
  String? _message;
  bool _isOffline = false;
  bool _answeredFromStaleCache = false;
  DateTime? _lastCheckedAt;
  UpdateStatus get status => _status;
  ReleaseInfo? get release => _release;
  String? get message => _message;

  bool get isOffline => _isOffline;

  /// Whether the last answer was served from an earlier check's cache because
  /// the network could not be asked. The answer is still true as far as
  /// anyone knows — it just is not freshly known, and the UI says so.
  bool get answeredFromStaleCache => _answeredFromStaleCache;
  DateTime? get lastCheckedAt => _lastCheckedAt;

  String get displayVersion {
    final plus = installedVersion.indexOf('+');
    return plus == -1 ? installedVersion : installedVersion.substring(0, plus);
  }

  String? get buildNumber {
    final plus = installedVersion.indexOf('+');
    if (plus == -1 || plus == installedVersion.length - 1) return null;
    return installedVersion.substring(plus + 1);
  }

  bool get isChecked =>
      _status == UpdateStatus.current || _status == UpdateStatus.available;
  Future<void> check() async {
    if (_status == UpdateStatus.checking) return;
    _status = UpdateStatus.checking;
    _message = null;
    _isOffline = false;
    _answeredFromStaleCache = false;
    notifyListeners();
    final result = await _service.check(installedVersion: installedVersion);
    _lastCheckedAt = _clock();
    switch (result) {
      case UpdateAvailable(
          :final release,
          :final isNewerThanInstalled,
          :final isStale,
        ):
        _release = release;
        _status = isNewerThanInstalled
            ? UpdateStatus.available
            : UpdateStatus.current;
        _message = null;
        _answeredFromStaleCache = isStale;
      case UpdateCurrent(:final latestVersion, :final isStale):
        _release = null;
        _status = UpdateStatus.current;
        _message = latestVersion.toString();
        _answeredFromStaleCache = isStale;
      case UpdateFailed(:final reason, :final isOffline):
        _release = null;
        _status = UpdateStatus.failed;
        _message = reason;
        _isOffline = isOffline;
    }

    _onChecked?.call(_lastCheckedAt!);
    notifyListeners();
  }

  String get summary {
    switch (_status) {
      case UpdateStatus.idle:
        return 'Not checked yet';
      case UpdateStatus.checking:
        return 'Checking…';
      case UpdateStatus.current:
        return _answeredFromStaleCache
            ? 'Up to date, checked earlier'
            : 'Up to date';
      case UpdateStatus.available:
        final version = _release?.version.toString();
        final tail = _answeredFromStaleCache ? ', checked earlier' : '';
        return version == null
            ? 'A newer release is out$tail'
            : 'Version $version is out$tail';
      case UpdateStatus.failed:
        return _isOffline ? 'Could not check — offline' : 'Check failed';
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }
}
