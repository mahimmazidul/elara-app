class AppInfo {
  const AppInfo._();
  static const String name = 'Elara';
  static const String version = '3.5.24+169';
  static const String license = 'AGPL-3.0';
  static const String repositoryUrl =
      'https://github.com/mahimmazidul/elara-app';
  static const String engineUrl = 'https://github.com/mahimmazidul/elara-core';

  static const String telegramUrl = 'https://t.me/dumbhuman';
  static const String facebookUrl =
      'https://www.facebook.com/notgreatnotterrible';
  static const String tagline =
      'An offline companion for a cycle, and for the person living it.';

  /// The two releases this tree builds: `partner`, addressed to someone who
  /// cares about the woman whose cycle is recorded, and `herself`, addressed to
  /// the woman who has it.
  static const List<String> audiences = ['partner', 'herself'];

  /// Which release this binary is.
  ///
  /// Fixed at compile time with `--dart-define=ELARA_AUDIENCE=herself` and
  /// mirrored by the Gradle flavor, because the two cannot be allowed to drift:
  /// the application id decides which database and which notifications this
  /// install owns, and the audience decides whose copy the screens speak. A
  /// run-time setting could disagree with the package it is stored in, and an
  /// app that believed it was hers while Android knew it as his would offer the
  /// wrong APK as its own update.
  ///
  /// `partner` is the default so that a plain `flutter run`, and every release
  /// tagged before the split, behave exactly as they have always done.
  static const String audience = String.fromEnvironment(
    'ELARA_AUDIENCE',
    defaultValue: 'partner',
  );

  /// True in the build addressed to the person who has the cycle. The copy
  /// tables read this to choose their voice.
  static bool get isHerself => audience == 'herself';

  /// The same fact as a constant, for where a function call cannot go: a const
  /// string in an enum. Choosing there also keeps the other release's wording out
  /// of this APK, which a lookup with a fallback cannot promise.
  static const bool herself = audience == 'herself';
}
