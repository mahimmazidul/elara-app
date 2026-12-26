import 'package:elara_app/app_info.dart';
import 'package:elara_app/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Two releases, one repository, one release feed.
///
/// The updater chooses an APK by matching a substring of its file name, and the
/// two applications produce APKs that differ only in which voice they were
/// compiled with. If that filter is wrong, her build offers him his application
/// - and because they are separate packages, Android installs it *beside* hers
/// rather than refusing, leaving two icons and the wrong set of words on the
/// phone. These tests pin the naming rule that `release.yml` writes artifacts
/// with, from both sides, without needing a second compiled binary: `audience`
/// can be asked directly.
void main() {
  const legacy = 'elara-v3.5.24-arm64-v8a.apk';
  const partner = 'elara-partner-v3.5.25-arm64-v8a.apk';
  const herself = 'elara-herself-v3.5.25-arm64-v8a.apk';

  group('artifact names decide who may install them', () {
    test('the build with no flag asked is the partner one', () {
      // Every release tagged before the split, and every plain `flutter run`,
      // land here. If this flipped, the app would silently change audience.
      expect(AppInfo.audience, 'partner');
      expect(AppInfo.isHerself, isFalse);
    });

    test('a release tagged before the split stays the partner one', () {
      // v3.5.24 and older carry no audience token at all. If these stopped
      // matching, the installed base would never again be offered an update.
      expect(apkAssetIsForAudience(legacy, audience: 'partner'), isTrue);
      expect(apkAssetIsForAudience(legacy, audience: 'herself'), isFalse);
    });

    test('an explicit token is honoured by the matching build only', () {
      expect(apkAssetIsForAudience(herself, audience: 'herself'), isTrue);
      expect(apkAssetIsForAudience(herself, audience: 'partner'), isFalse);
      expect(apkAssetIsForAudience(partner, audience: 'partner'), isTrue);
      expect(apkAssetIsForAudience(partner, audience: 'herself'), isFalse);
    });

    test('the token is a whole dash-separated field, and names vary in case', () {
      // Matching on `contains('her')` would be the obvious shortcut and it is
      // wrong: an artifact called elara-heredoc-tests-... would be read as hers.
      expect(
        apkAssetIsForAudience('elara-herself-v1.0.0-universal.apk',
            audience: 'partner'),
        isFalse,
      );
      expect(
        apkAssetIsForAudience('ELARA-HERSELF-V1.0.0-UNIVERSAL.APK',
            audience: 'herself'),
        isTrue,
      );
    });

    test('an unknown audience matches nothing, which is the safe answer', () {
      // A typo in ELARA_AUDIENCE must never be able to pick up the other app's
      // build. main.dart asserts the value at startup; this is the behaviour if
      // that assert is compiled out of a release build.
      expect(apkAssetIsForAudience(legacy, audience: 'partnr'), isFalse);
      expect(apkAssetIsForAudience(herself, audience: 'partnr'), isFalse);
    });
  });

  group('ReleaseInfo hides the other release', () {
    ReleaseAsset asset(String name) => ReleaseAsset(
          name: name,
          downloadUrl: 'https://example.test/$name',
          sizeBytes: 1024,
        );

    ReleaseInfo release(List<String> names) => ReleaseInfo(
          tag: 'v3.5.25',
          version: const SemanticVersion(3, 5, 25),
          name: 'Elara 3.5.25',
          notes: '',
          htmlUrl: 'https://example.test',
          assets: names.map(asset).toList(),
          isPreRelease: false,
          publishedAt: null,
        );

    test('a release holding both builds shows each its own APK', () {
      final info = release([
        'elara-herself-v3.5.25-arm64-v8a.apk',
        legacy.replaceFirst('3.5.24', '3.5.25'),
        'elara-herself-v3.5.25-universal.apk',
        'elara-v3.5.25-universal.apk',
      ]);
      // Her arm64 artifact is listed FIRST on purpose: without the audience
      // filter the loop returns it here, so the test would otherwise pass for
      // exactly the reason it exists to rule out.
      expect(info.arm64Apk?.name, 'elara-v3.5.25-arm64-v8a.apk');
      expect(info.universalApk?.name, 'elara-v3.5.25-universal.apk');
    });

    test('a release holding only her builds offers him nothing', () {
      final info = release([herself]);
      expect(info.arm64Apk, isNull);
      expect(info.universalApk, isNull);
      // "No update" is the correct answer, not "install the other app".
      expect(info.armApk, isNull);
    });
  });
}
