# Elara's patch to `material_ui` 1.12.0

This is `material_ui` 1.12.0 (BSD-3, from the flutter/packages monorepo),
copied verbatim from pub except for the one hunk below. It is pinned through
`dependency_overrides` in the app's `pubspec.yaml` so the patch cannot drift
against a newer release without someone reading this file first.

## `lib/src/app.dart` — `_themeBuilder`

Upstream, `_themeBuilder` ended with:

```dart
SystemChrome.setSystemUIOverlayStyle(
  theme.brightness == Brightness.dark
      ? SystemUiOverlayStyle.light
      : SystemUiOverlayStyle.dark,
);
```

Removed. That call re-asserted the platform's default overlay style — opaque
navigation bar, default contrast scrim — on every rebuild of the app's
material builder. The app styles its bars through
`AnnotatedRegion<SystemUiOverlayStyle>` instead (one region at the root, and
the AppBar's own region, both carrying the same value from
`ElaraSystemUiOverlayStyle.forBrightness`). While the imperative call was
alive, every keyboard inset, metrics change or theme tick made the status and
navigation bars flip between the two styles: the strobe people reported on
real phones. Flutter's own `MaterialApp` dropped this call for the same
reason; the fork predates that.

Everything else in the package is stock. When rebasing onto a newer
`material_ui`, re-apply this hunk and re-run
`test/widgets/system_ui_stability_test.dart`, which exists to fail when a
writer disagrees.
