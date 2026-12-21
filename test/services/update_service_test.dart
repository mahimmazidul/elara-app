import 'dart:convert';
import 'dart:io';

import 'package:elara_app/providers/update_provider.dart';
import 'package:elara_app/services/update_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// `path_provider` in a test binary has no plugin behind it, so it would throw
/// and the update cache would quietly fall back to "no cache" - which is
/// exactly the behaviour these tests need to observe. Pointing the channel at a
/// temporary directory makes the real file IO run, so the cache is exercised
/// rather than skipped.
void _stubPathProvider(Directory dir) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => dir.path,
      );
}

/// Version comparison and the update check.
///
/// The comparison is the part that decides whether someone is told there is a
/// newer build, so it is tested against the cases a string compare gets wrong:
/// `1.10.0` against `1.9.0`, and a pre-release against its release.
void main() {
  // The cache tests mock `path_provider`'s method channel, which needs the test
  // binding to exist before any channel call is intercepted.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('semantic versions', () {
    SemanticVersion v(String raw) {
      final parsed = SemanticVersion.tryParse(raw);
      expect(parsed, isNotNull, reason: 'could not parse $raw');
      return parsed!;
    }

    test('compares numerically, not as strings', () {
      expect(v('1.10.0') > v('1.9.0'), isTrue);
      expect(v('2.0.0') > v('1.99.99'), isTrue);
      expect(v('1.2.10') > v('1.2.9'), isTrue);
      expect(v('1.2.3') == v('1.2.3'), isTrue);
    });

    test('accepts a leading v and a build number', () {
      expect(v('v1.2.3') == v('1.2.3'), isTrue);
      expect(v('1.2.3+6') == v('1.2.3'), isTrue);
      expect(v('1.2.3+6').build, '6');
    });

    test('a pre-release sorts below its release', () {
      expect(v('1.3.0-beta.1') < v('1.3.0'), isTrue);
      expect(v('1.3.0-beta.2') > v('1.3.0-beta.1'), isTrue);
      expect(v('1.3.0-beta.1') > v('1.2.9'), isTrue);
      // Numeric identifiers sort below alphanumeric ones, per SemVer.
      expect(v('1.3.0-1') < v('1.3.0-alpha'), isTrue);
    });

    test('rejects what is not a version', () {
      for (final bad in ['', 'latest', '1.2', 'v1', 'release-1.2.3']) {
        expect(SemanticVersion.tryParse(bad), isNull, reason: bad);
      }
    });

    test('isPreRelease reflects a suffix', () {
      expect(v('1.2.0').isPreRelease, isFalse);
      expect(v('1.2.0-rc.1').isPreRelease, isTrue);
    });
  });

  group('check()', () {
    Map<String, dynamic> payload({
      String tag = 'v1.3.0',
      bool prerelease = false,
      String body = 'Notes for 1.3.0',
      List<Map<String, Object>> assets = const [],
    }) => {
      'tag_name': tag,
      'name': 'Elara $tag',
      'body': body,
      'html_url': 'https://github.com/mahimmazidul/elara-app/releases/tag/$tag',
      'prerelease': prerelease,
      'published_at': '2026-11-01T10:00:00Z',
      'assets': assets,
    };

    UpdateService withResponse(
      String body, {
      int status = 200,
      Duration delay = Duration.zero,
    }) => UpdateService(
      httpClient: MockClient((_) async {
        if (delay > Duration.zero) await Future<void>.delayed(delay);
        return http.Response(body, status);
      }),
    );

    test('reports a newer release', () async {
      final service = withResponse(jsonEncode(payload()));
      final result = await service.check(installedVersion: '1.2.0+6');

      expect(result, isA<UpdateAvailable>());
      final available = result as UpdateAvailable;
      expect(available.release.version.toString(), '1.3.0');
      expect(available.release.notes, 'Notes for 1.3.0');
      expect(available.isNewerThanInstalled, isTrue);
    });

    test('reports the installed build as current', () async {
      final service = withResponse(jsonEncode(payload(tag: 'v1.2.0')));
      final result = await service.check(installedVersion: '1.2.0+6');

      expect(result, isA<UpdateCurrent>());
    });

    test('an older published release is not offered as an update', () async {
      final service = withResponse(jsonEncode(payload(tag: 'v1.1.0')));
      final result = await service.check(installedVersion: '1.2.0+6');

      expect(result, isA<UpdateCurrent>());
    });

    test('a pre-release is never offered to a stable build', () async {
      final service = withResponse(
        jsonEncode(payload(tag: 'v1.4.0-rc.1', prerelease: true)),
      );
      final result = await service.check(installedVersion: '1.2.0+6');

      expect(result, isA<UpdateCurrent>());
    });

    test('parses APK assets and keeps only github.com links', () async {
      final service = withResponse(
        jsonEncode(
          payload(
            assets: [
              {
                'name': 'elara-1.3.0-arm64-v8a.apk',
                'browser_download_url':
                    'https://github.com/mahimmazidul/elara-app/releases/download/v1.3.0/elara-1.3.0-arm64-v8a.apk',
                'size': 23700000,
              },
              {
                'name': 'elara-1.3.0-universal.apk',
                'browser_download_url':
                    'https://github.com/mahimmazidul/elara-app/releases/download/v1.3.0/elara-1.3.0-universal.apk',
                'size': 0,
              },
              {
                'name': 'elara-1.3.0-arm64-v8a.apk',
                'browser_download_url': 'http://elsewhere.example/file.apk',
                'size': 10,
              },
            ],
          ),
        ),
      );

      final result =
          await service.check(installedVersion: '1.2.0') as UpdateAvailable;
      final apks = result.release.assets.where((a) => a.isApk).toList();

      expect(apks, hasLength(2));
      expect(result.release.arm64Apk?.name, 'elara-1.3.0-arm64-v8a.apk');
      expect(result.release.universalApk?.name, 'elara-1.3.0-universal.apk');
      // arm must not pick up the arm64 build and call it 32-bit.
      expect(result.release.armApk, isNull);
      expect(apks.first.sizeLabel, '22.6 MB');
    });

    test('a network failure is a failure, not "up to date"', () async {
      final service = UpdateService(
        httpClient: MockClient((_) async => throw const SocketishError()),
      );
      final result = await service.check(installedVersion: '1.2.0');

      expect(result, isA<UpdateFailed>());
      expect((result as UpdateFailed).isOffline, isTrue);
    });

    test('a timeout is reported as offline', () async {
      final service = withResponse(
        jsonEncode(payload()),
        delay: const Duration(milliseconds: 200),
      );
      final result = await UpdateService(
        httpClient: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
          return http.Response(jsonEncode(payload()), 200);
        }),
        timeout: const Duration(milliseconds: 20),
      ).check(installedVersion: '1.2.0');

      expect(result, isA<UpdateFailed>());
      expect((result as UpdateFailed).isOffline, isTrue);
      service.dispose();
    });

    test(
      'rate limiting says so rather than pretending to be current',
      () async {
        final service = withResponse('{}', status: 403);
        final result = await service.check(installedVersion: '1.2.0');

        expect(result, isA<UpdateFailed>());
        expect((result as UpdateFailed).reason, contains('rate-limiting'));
      },
    );

    test('a missing release is explained', () async {
      final service = withResponse('{}', status: 404);
      final result = await service.check(installedVersion: '1.2.0');

      expect(result, isA<UpdateFailed>());
      expect((result as UpdateFailed).reason, contains('No published release'));
    });

    test('malformed JSON and a bad tag are both failures', () async {
      expect(
        await withResponse('not json').check(installedVersion: '1.2.0'),
        isA<UpdateFailed>(),
      );
      expect(
        await withResponse(
          jsonEncode(payload(tag: 'nightly')),
        ).check(installedVersion: '1.2.0'),
        isA<UpdateFailed>(),
      );
    });

    test('an unreadable installed version does not guess', () async {
      final service = withResponse(jsonEncode(payload()));
      final result = await service.check(installedVersion: 'dev');

      expect(result, isA<UpdateFailed>());
    });

    test('the request carries no identity and no query', () async {
      late http.Request captured;
      final service = UpdateService(
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(jsonEncode(payload()), 200);
        }),
      );
      await service.check(installedVersion: '1.2.0');

      expect(captured.method, 'GET');
      expect(captured.url.toString(), UpdateService.latestReleaseUrl);
      expect(captured.url.query, isEmpty);
      expect(captured.url.pathSegments.last, 'latest');
      // Accept and a User-Agent that names the app and nothing about her: no
      // device identifier, no install id, no token. GitHub's API documentation
      // asks for a UA, and it is the app's name rather than the phone's.
      expect(captured.headers.keys, ['Accept', 'User-Agent']);
      expect(captured.headers['User-Agent'], startsWith('Elara-App/'));
      expect(captured.headers['User-Agent'], isNot(contains('Android')));
      expect(captured.body, isEmpty);
    });
  });

  group('UpdateProvider', () {
    test('starts idle and not checked', () {
      final provider = UpdateProvider(
        service: UpdateService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
        ),
        installedVersion: '1.2.0+6',
      );

      expect(provider.status, UpdateStatus.idle);
      expect(provider.summary, 'Not checked yet');
      provider.dispose();
    });

    test('splits version and build number from the app metadata', () {
      final provider = UpdateProvider(
        service: UpdateService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
        ),
        installedVersion: '1.2.0+6',
      );

      expect(provider.displayVersion, '1.2.0');
      expect(provider.buildNumber, '6');
      provider.dispose();
    });

    test(
      'a failure keeps the previous "current" answer out of the summary',
      () async {
        final provider = UpdateProvider(
          service: UpdateService(
            httpClient: MockClient((_) async => throw Exception('offline')),
          ),
          installedVersion: '1.2.0+6',
          clock: () => DateTime(2026, 11, 8, 9, 30),
        );

        await provider.check();

        expect(provider.status, UpdateStatus.failed);
        expect(provider.isOffline, isTrue);
        expect(provider.summary, 'Could not check — offline');
        expect(provider.lastCheckedAt, DateTime(2026, 11, 8, 9, 30));
        provider.dispose();
      },
    );

    test('an available release is exposed with its notes', () async {
      final provider = UpdateProvider(
        service: UpdateService(
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'tag_name': 'v1.3.0',
                'name': 'Elara 1.3.0',
                'body': 'What changed',
                'html_url': 'https://github.com/x/y/releases/tag/v1.3.0',
                'prerelease': false,
                'published_at': '2026-11-01T00:00:00Z',
                'assets': [],
              }),
              200,
            ),
          ),
        ),
        installedVersion: '1.2.0+6',
      );

      await provider.check();

      expect(provider.status, UpdateStatus.available);
      expect(provider.summary, 'Version 1.3.0 is out');
      expect(provider.release?.notes, 'What changed');
      provider.dispose();
    });

    test('records the check time through onChecked', () async {
      final checkedAt = DateTime(2026, 11, 8, 9, 30);
      DateTime? recorded;
      final provider = UpdateProvider(
        service: UpdateService(
          httpClient: MockClient((_) async => http.Response('{}', 500)),
        ),
        installedVersion: '1.2.0+6',
        clock: () => checkedAt,
        onChecked: (t) => recorded = t,
      );

      await provider.check();

      // The moment is handed to the caller whether the check succeeded or
      // failed, so the automatic check can be throttled in either case.
      expect(recorded, checkedAt);
      expect(provider.lastCheckedAt, checkedAt);
      provider.dispose();
    });
  });

  group('update check cache', () {
    late Directory tmp;
    late int requests;

    setUp(() async {
      tmp = await Directory.systemTemp.createTemp('elara_update_cache');
      _stubPathProvider(tmp);
      requests = 0;
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          );
      if (tmp.existsSync()) await tmp.delete(recursive: true);
    });

    String payload() => jsonEncode({
      'tag_name': 'v1.3.0',
      'name': '1.3.0',
      'body': 'Notes',
      'html_url':
          'https://github.com/mahimmazidul/elara-app/releases/tag/v1.3.0',
      'prerelease': false,
      'published_at': '2026-12-01T00:00:00Z',
      'assets': <Object>[],
    });

    test('a second check within the window makes no request', () async {
      final service = UpdateService(
        httpClient: MockClient((_) async {
          requests++;
          return http.Response(payload(), 200, headers: {'etag': '"abc"'});
        }),
      );

      await service.check(installedVersion: '1.2.0+6');
      await service.check(installedVersion: '1.2.0+6');

      expect(requests, 1, reason: 'the cached answer should be reused');
    });

    test('sends a User-Agent and a conditional request once stale', () async {
      final sent = <http.BaseRequest>[];
      final service = UpdateService(
        cacheFor: Duration.zero,
        httpClient: MockClient((request) async {
          sent.add(request);
          return http.Response(payload(), 200, headers: {'etag': '"abc"'});
        }),
      );

      await service.check(installedVersion: '1.2.0+6');
      await service.check(installedVersion: '1.2.0+6');

      expect(sent, hasLength(2));
      expect(sent.first.headers['User-Agent'], contains('Elara-App/'));
      expect(sent.first.headers.containsKey('If-None-Match'), isFalse);
      expect(sent.last.headers['If-None-Match'], '"abc"');
    });

    test('an outage serves the last known answer, marked stale', () async {
      // The cache used to help only while the network was up: a check that
      // could not reach GitHub threw away a perfectly good last-known
      // release and reported "Check failed". The answer below is an earlier
      // one, and it says so — but it is the best truth available.
      var down = false;
      final service = UpdateService(
        cacheFor: Duration.zero,
        httpClient: MockClient((_) async {
          if (down) throw const SocketishError();
          return http.Response(payload(), 200);
        }),
      );

      final first = await service.check(installedVersion: '1.0.0');
      expect((first as UpdateAvailable).isStale, isFalse);

      down = true;
      final second = await service.check(installedVersion: '1.0.0');
      expect(second, isA<UpdateAvailable>());
      final stale = second as UpdateAvailable;
      expect(stale.isStale, isTrue);
      expect(stale.release.version.toString(), '1.3.0');
    });

    test('rate limiting falls back to the last known answer, marked stale',
        () async {
      var limited = false;
      final service = UpdateService(
        cacheFor: Duration.zero,
        httpClient: MockClient((_) async {
          if (limited) return http.Response('{}', 403);
          return http.Response(payload(), 200);
        }),
      );

      await service.check(installedVersion: '1.0.0');
      limited = true;
      final second = await service.check(installedVersion: '1.0.0');
      expect(second, isA<UpdateAvailable>());
      expect((second as UpdateAvailable).isStale, isTrue);
    });

    test('an outage with nothing cached is still a plain failure', () async {
      final service = UpdateService(
        httpClient: MockClient((_) async => throw const SocketishError()),
      );
      final result = await service.check(installedVersion: '1.0.0');
      expect(result, isA<UpdateFailed>());
    });

    test('the provider says when an answer came from an earlier check',
        () async {
      var down = false;
      final provider = UpdateProvider(
        service: UpdateService(
          cacheFor: Duration.zero,
          httpClient: MockClient((_) async {
            if (down) throw const SocketishError();
            return http.Response(payload(), 200);
          }),
        ),
        installedVersion: '1.0.0',
      );

      await provider.check();
      expect(provider.summary, 'Version 1.3.0 is out');
      expect(provider.answeredFromStaleCache, isFalse);

      down = true;
      await provider.check();
      expect(provider.summary, 'Version 1.3.0 is out, checked earlier');
      expect(provider.answeredFromStaleCache, isTrue);
      provider.dispose();
    });

    test('a 304 reuses the cached release', () async {
      var calls = 0;
      final service = UpdateService(
        cacheFor: Duration.zero,
        httpClient: MockClient((request) async {
          calls++;
          if (calls == 1) {
            return http.Response(payload(), 200, headers: {'etag': '"abc"'});
          }
          return http.Response('', 304);
        }),
      );

      final first = await service.check(installedVersion: '1.2.0+6');
      final second = await service.check(installedVersion: '1.2.0+6');

      expect(first, isA<UpdateAvailable>());
      expect(second, isA<UpdateAvailable>());
      expect((second as UpdateAvailable).release.version.toString(), '1.3.0');
    });

    test('a failure is not cached, so the next check retries', () async {
      var calls = 0;
      final service = UpdateService(
        httpClient: MockClient((_) async {
          calls++;
          if (calls == 1) return http.Response('{}', 500);
          return http.Response(payload(), 200);
        }),
      );

      final failed = await service.check(installedVersion: '1.2.0+6');
      final retried = await service.check(installedVersion: '1.2.0+6');

      expect(failed, isA<UpdateFailed>());
      expect(retried, isA<UpdateAvailable>());
    });
  });
}

/// Stands in for a transport error without depending on dart:io in a test that
/// must also run in a web-ish host.

class SocketishError implements Exception {
  const SocketishError();

  @override
  String toString() => 'Connection refused';
}
