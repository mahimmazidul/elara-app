import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../app_info.dart';

class SemanticVersion implements Comparable<SemanticVersion> {
  const SemanticVersion(
    this.major,
    this.minor,
    this.patch, {
    this.preRelease = const [],
    this.build = '',
  });
  final int major;
  final int minor;
  final int patch;

  final List<String> preRelease;

  final String build;
  bool get isPreRelease => preRelease.isNotEmpty;
  static final RegExp _pattern = RegExp(
    r'^[vV]?(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.\-]+))?(?:\+([0-9A-Za-z.\-]+))?$',
  );

  static SemanticVersion? tryParse(String input) {
    final match = _pattern.firstMatch(input.trim());
    if (match == null) return null;
    return SemanticVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      preRelease: match.group(4) == null
          ? const []
          : match.group(4)!.split('.'),
      build: match.group(5) ?? '',
    );
  }

  @override
  int compareTo(SemanticVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    if (preRelease.isEmpty && other.preRelease.isEmpty) return 0;
    if (preRelease.isEmpty) return 1;
    if (other.preRelease.isEmpty) return -1;
    final length = preRelease.length < other.preRelease.length
        ? preRelease.length
        : other.preRelease.length;
    for (var i = 0; i < length; i++) {
      final a = preRelease[i];
      final b = other.preRelease[i];
      final aNumber = int.tryParse(a);
      final bNumber = int.tryParse(b);
      int result;
      if (aNumber != null && bNumber != null) {
        result = aNumber.compareTo(bNumber);
      } else if (aNumber != null) {
        result = -1;
      } else if (bNumber != null) {
        result = 1;
      } else {
        result = a.compareTo(b);
      }
      if (result != 0) return result;
    }
    return preRelease.length.compareTo(other.preRelease.length);
  }

  bool operator >(SemanticVersion other) => compareTo(other) > 0;
  bool operator <(SemanticVersion other) => compareTo(other) < 0;
  bool operator >=(SemanticVersion other) => compareTo(other) >= 0;
  bool operator <=(SemanticVersion other) => compareTo(other) <= 0;
  @override
  bool operator ==(Object other) =>
      other is SemanticVersion && compareTo(other) == 0;
  @override
  int get hashCode => Object.hash(major, minor, patch, preRelease.join('.'));
  @override
  String toString() {
    final base = '$major.$minor.$patch';
    final pre = preRelease.isEmpty ? '' : '-${preRelease.join('.')}';
    final meta = build.isEmpty ? '' : '+$build';
    return '$base$pre$meta';
  }
}

class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
  });
  final String name;
  final String downloadUrl;
  final int sizeBytes;

  String get sizeLabel {
    if (sizeBytes <= 0) return '';
    final mb = sizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  bool get isApk => name.toLowerCase().endsWith('.apk');
}

class ReleaseInfo {
  const ReleaseInfo({
    required this.tag,
    required this.version,
    required this.name,
    required this.notes,
    required this.htmlUrl,
    required this.assets,
    required this.isPreRelease,
    required this.publishedAt,
  });
  final String tag;
  final SemanticVersion version;
  final String name;

  final String notes;

  final String htmlUrl;
  final List<ReleaseAsset> assets;
  final bool isPreRelease;
  final DateTime? publishedAt;

  ReleaseAsset? get arm64Apk => _apkFor('arm64');
  ReleaseAsset? get armApk => _apkFor('arm');
  ReleaseAsset? get universalApk => _apkFor('universal');
  ReleaseAsset? _apkFor(String abi) {
    for (final asset in assets) {
      final name = asset.name.toLowerCase();
      if (!asset.isApk) continue;
      if (abi == 'arm' && name.contains('arm64')) continue;
      // Without this the two releases would trade APKs: same repository, same
      // release feed, same ABI, and Android would install the other one
      // alongside rather than over, because it is a different package.
      if (!apkAssetIsForAudience(name)) continue;
      if (name.contains(abi)) return asset;
    }
    return null;
  }
}

/// Whether a release artifact belongs to this build, judged from its file name.
///
/// Both applications are published from one repository into one release feed,
/// and their APKs are indistinguishable by size or ABI, so the name is the only
/// evidence available. `release.yml` writes every artifact as
/// `elara-<audience>-<version>-<abi>.apk`, except that the partner's keeps the
/// shape every tag before the split already used
/// (`elara-v3.5.24-arm64-v8a.apk`) - so old installs and old releases keep
/// working, and the second dash-field is the audience whenever it is one.
///
/// An unrecognized second field means the partner's. That makes a misspelled
/// audience match nothing rather than match everything, which is the safe
/// direction: a build that cannot find its own artifact reports "no update"
/// instead of installing a different application over the top of the user's.
bool apkAssetIsForAudience(String assetName, {String? audience}) {
  final parts = assetName.toLowerCase().split('-');
  final owner = parts.length > 1 && AppInfo.audiences.contains(parts[1])
      ? parts[1]
      : 'partner';
  return owner == (audience ?? AppInfo.audience);
}

sealed class UpdateResult {
  const UpdateResult();
}

class UpdateAvailable extends UpdateResult {
  const UpdateAvailable(
    this.release, {
    required this.isNewerThanInstalled,
    this.isStale = false,
  });
  final ReleaseInfo release;
  final bool isNewerThanInstalled;

  /// True when this answer came from the cache because the network could not
  /// be asked — an earlier check's truth, not this one's.
  final bool isStale;
}

class UpdateCurrent extends UpdateResult {
  const UpdateCurrent(this.latestVersion, {this.isStale = false});
  final SemanticVersion latestVersion;
  final bool isStale;
}

class UpdateFailed extends UpdateResult {
  const UpdateFailed(this.reason, {this.isOffline = false});
  final String reason;
  final bool isOffline;
}

/// A release payload kept between checks, with the validator that lets the next
/// request be conditional.
class _CachedRelease {
  const _CachedRelease({
    required this.body,
    required this.etag,
    required this.fetchedAt,
  });
  final String body;
  final String? etag;
  final DateTime fetchedAt;

  bool isFresh(Duration maxAge, DateTime now) =>
      now.difference(fetchedAt) < maxAge;

  Map<String, Object?> toJson() => {
    'body': body,
    'etag': etag,
    'fetchedAt': fetchedAt.toIso8601String(),
  };

  static _CachedRelease? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final body = decoded['body'];
      final fetchedAt = DateTime.tryParse('${decoded['fetchedAt']}');
      if (body is! String || fetchedAt == null) return null;
      final etag = decoded['etag'];
      return _CachedRelease(
        body: body,
        etag: etag is String ? etag : null,
        fetchedAt: fetchedAt,
      );
    } catch (_) {
      return null;
    }
  }
}

class UpdateService {
  UpdateService({
    http.Client? httpClient,
    Duration? timeout,
    this.cacheFor = const Duration(hours: 6),
  }) : _http = httpClient ?? http.Client(),
       _ownsClient = httpClient == null,
       _timeout = timeout ?? const Duration(seconds: 12);
  final http.Client _http;
  final bool _ownsClient;
  final Duration _timeout;

  /// How long a fetched release is reused without asking GitHub again.
  ///
  /// An unauthenticated GitHub request is limited to 60 per hour per IP, and a
  /// check on every Settings visit (or every app start) burns through that on a
  /// shared connection. The limit is not the app's to raise: a User-Agent header
  /// does not lift it - only authenticating does, which a distributed client
  /// cannot do safely. So the fix is to stop making the requests: the answer
  /// here changes at most when a release is published.
  final Duration cacheFor;

  /// The last successful payload, plus its ETag. Held in memory and on disk:
  /// in memory it survives tab switching within a session, on disk it survives
  /// restarts, which is what actually keeps the request count down.
  static const String _cacheFileName = 'update_check_cache.json';
  _CachedRelease? _memory;
  bool _memoryLoaded = false;
  static const String latestReleaseUrl =
      'https://api.github.com/repos/mahimmazidul/elara-app/releases/latest';
  static const String releasesPageUrl =
      'https://github.com/mahimmazidul/elara-app/releases';

  Future<UpdateResult> check({required String installedVersion}) async {
    final installed = SemanticVersion.tryParse(installedVersion);
    if (installed == null) {
      return const UpdateFailed(
        'Elara could not read its own version number, so it cannot compare it '
        'with the latest release.',
      );
    }
    // Hoisted out of the try so the failure handlers below can reach it: an
    // outage with an earlier answer on disk gets that answer, not a failure.
    _CachedRelease? cached;
    try {
      cached = await _loadCache();
      final now = DateTime.now();
      // Fresh enough: answer from disk, make no request at all. This is the
      // case that keeps the app under the rate limit in normal use.
      if (cached != null && cached.isFresh(cacheFor, now)) {
        return _interpret(cached.body, installed);
      }

      // Stale but present: ask conditionally. A 304 does not count against the
      // hourly limit and carries no body, so a check on a device that already
      // has an answer costs nothing.
      final response = await _http
          .get(
            Uri.parse(latestReleaseUrl),
            headers: {
              'Accept': 'application/vnd.github+json',
              // GitHub requires a User-Agent; dart:io's default
              // ("Dart/3.x (dart:io)") is accepted but tells them nothing about
              // the client. Naming the app makes server-side diagnosis possible
              // and is what their API documentation asks for. It does NOT raise
              // the limit - only authenticating does.
              'User-Agent': 'Elara-App/${AppInfo.version}',
              if (cached?.etag != null) 'If-None-Match': cached!.etag!,
            },
          )
          .timeout(_timeout);

      if (response.statusCode == 304 && cached != null) {
        // Unchanged since the cached copy. Refresh the timestamp so the next
        // window starts from now, and answer from the body we already have.
        await _saveCache(
          _CachedRelease(body: cached.body, etag: cached.etag, fetchedAt: now),
        );
        return _interpret(cached.body, installed);
      }
      if (response.statusCode == 404) {
        return const UpdateFailed(
          'No published release was found. This can happen before the first '
          'release is published.',
        );
      }
      if (response.statusCode == 403 || response.statusCode == 429) {
        return _staleOr(cached, installed, () {
          return const UpdateFailed(
            'GitHub is rate-limiting update checks right now. Try again later.',
          );
        });
      }
      if (response.statusCode != 200) {
        return UpdateFailed(
          'GitHub answered with status ${response.statusCode}.',
        );
      }
      // A 200 is the only response worth keeping. Persist before parsing so a
      // malformed payload is retried next time rather than cached forever.
      await _saveCache(
        _CachedRelease(
          body: response.body,
          etag: response.headers['etag'],
          fetchedAt: now,
        ),
      );
      return _interpret(response.body, installed);
    } on TimeoutException {
      return _staleOr(cached, installed, () {
        return const UpdateFailed(
          'The update check timed out. Elara works the same offline.',
          isOffline: true,
        );
      });
    } on FormatException {
      return const UpdateFailed('The update response could not be parsed.');
    } catch (error) {
      return _staleOr(cached, installed, () {
        return UpdateFailed(
          'Could not reach GitHub: $error. Elara works the same offline.',
          isOffline: true,
        );
      });
    }
  }

  /// Parses a release payload and decides what it means for [installed].
  ///
  /// Split out of [check] because the same payload now reaches this point from
  /// four places — a fresh cache, a 304, a 200, and a stale cache served when
  /// the network cannot be asked — and all must reach the same verdict. The
  /// last group arrives with [isStale] set: the verdict is honest, but it is
  /// labelled as an earlier answer rather than a fresh check.
  UpdateResult _interpret(
    String body,
    SemanticVersion installed, {
    bool isStale = false,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException {
      return const UpdateFailed('The update response could not be parsed.');
    }
    if (decoded is! Map<String, dynamic>) {
      return const UpdateFailed('The update response was not readable.');
    }
    final tag = decoded['tag_name'];
    if (tag is! String) {
      return const UpdateFailed('The latest release has no version tag.');
    }
    final latest = SemanticVersion.tryParse(tag);
    if (latest == null) {
      return UpdateFailed(
        'The latest release tag "$tag" is not a version number Elara can '
        'compare.',
      );
    }
    final isPreRelease = decoded['prerelease'] == true;
    final release = ReleaseInfo(
      tag: tag,
      version: latest,
      name: (decoded['name'] as String?)?.trim().isNotEmpty == true
          ? decoded['name'] as String
          : tag,
      notes: (decoded['body'] as String?)?.trim() ?? '',
      htmlUrl: (decoded['html_url'] as String?) ?? releasesPageUrl,
      isPreRelease: isPreRelease,
      publishedAt: DateTime.tryParse(
        (decoded['published_at'] as String?) ?? '',
      ),
      assets: _parseAssets(decoded['assets']),
    );

    if (isPreRelease) return UpdateCurrent(latest, isStale: isStale);
    if (latest > installed) {
      return UpdateAvailable(
        release,
        isNewerThanInstalled: true,
        isStale: isStale,
      );
    }
    return UpdateCurrent(latest, isStale: isStale);
  }

  /// When the network will not answer but an earlier answer is on disk, that
  /// answer is the best truth available — marked stale so nobody mistakes it
  /// for a fresh check. It used to be thrown away: an outage turned a
  /// perfectly good last-known release into "Check failed", and the cache
  /// only ever helped while the network was up.
  UpdateResult _staleOr(
    _CachedRelease? cached,
    SemanticVersion installed,
    UpdateResult Function() ifEmpty,
  ) {
    if (cached == null) return ifEmpty();
    return _interpret(cached.body, installed, isStale: true);
  }

  // --- Cache -------------------------------------------------------------

  Future<_CachedRelease?> _loadCache() async {
    if (_memoryLoaded) return _memory;
    _memoryLoaded = true;
    try {
      final file = await _cacheFile();
      if (file == null || !await file.exists()) return null;
      _memory = _CachedRelease.tryParse(await file.readAsString());
      return _memory;
    } catch (_) {
      // A missing or unreadable cache is not an error worth surfacing: it only
      // means this check costs one request.
      return null;
    }
  }

  Future<void> _saveCache(_CachedRelease entry) async {
    _memory = entry;
    _memoryLoaded = true;
    try {
      final file = await _cacheFile();
      await file?.writeAsString(jsonEncode(entry.toJson()));
    } catch (_) {
      // Storage is a cache, not a requirement. If it fails the next check just
      // makes a request.
    }
  }

  Future<File?> _cacheFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/$_cacheFileName');
  }

  static List<ReleaseAsset> _parseAssets(Object? raw) {
    if (raw is! List) return const [];
    final assets = <ReleaseAsset>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final name = entry['name'];
      final url = entry['browser_download_url'];
      if (name is! String || url is! String) continue;
      if (!url.startsWith('https://github.com/')) continue;
      assets.add(
        ReleaseAsset(
          name: name,
          downloadUrl: url,
          sizeBytes: (entry['size'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return assets;
  }

  void dispose() {
    if (_ownsClient) _http.close();
  }
}
