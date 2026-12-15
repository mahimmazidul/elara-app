import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'elara_layout.dart';
import 'package:flutter/services.dart';

class ElaraPalette {
  const ElaraPalette({
    required this.bgPrimary,
    required this.bgCard,
    required this.textPrimary,
    required this.textSecondary,
    required this.textSecondaryStrong,
    required this.phaseMenstrual,
    required this.phaseFollicular,
    required this.phaseOvulatory,
    required this.phaseLuteal,
    required this.phaseMenstrualText,
    required this.phaseFollicularText,
    required this.phaseOvulatoryText,
    required this.phaseLutealText,
    required this.accent,
    required this.accentText,
    required this.success,
    required this.successText,
    required this.warning,
    required this.warningText,
    required this.danger,
    required this.dangerText,
    required this.moonGlow,
    required this.onPhase,
    required this.divider,
    required this.track,
    required this.unknownPhase,
    required this.unknownPhaseText,
    required this.heroMenstrual,
    required this.heroFollicular,
    required this.heroOvulatory,
    required this.heroLuteal,
    required this.onHero,
    required this.accentSoft,
  });

  final Color bgPrimary;

  final Color bgCard;

  final Color textPrimary;

  final Color textSecondary;

  final Color textSecondaryStrong;

  final Color phaseMenstrual;
  final Color phaseFollicular;
  final Color phaseOvulatory;
  final Color phaseLuteal;

  final Color phaseMenstrualText;
  final Color phaseFollicularText;
  final Color phaseOvulatoryText;
  final Color phaseLutealText;
  final Color accent;
  final Color accentText;
  final Color success;
  final Color successText;
  final Color warning;
  final Color warningText;
  final Color danger;
  final Color dangerText;

  final Color moonGlow;

  final Color onPhase;

  final Color divider;

  final Color track;

  final Color unknownPhase;
  final Color unknownPhaseText;

  final Color heroMenstrual;
  final Color heroFollicular;
  final Color heroOvulatory;
  final Color heroLuteal;

  final Color onHero;

  /// `--accent-soft`: the phase-independent soft accent used for selection
  /// chrome (the nav pill, chips, quiet buttons). Distinct from [accent],
  /// which is the *phase dye* and is re-pointed per phase by
  /// [ElaraTheme.paletteFor]. Binding selection chrome to `accent` made the
  /// nav pill change colour with the menstrual cycle; the prototype's pill is
  /// always `#EBE4D8`.
  final Color accentSoft;

  static const ElaraPalette light = ElaraPalette(
    bgPrimary: Color(0xFFF5F2EC),
    bgCard: Color(0xFFFFFEFB),
    textPrimary: Color(0xFF231D1A),
    textSecondary: Color(0xFF8B857C),
    textSecondaryStrong: Color(0xFF5F5A53),
    phaseMenstrual: Color(0xFFD57C8B),
    phaseFollicular: Color(0xFF4CA484),
    phaseOvulatory: Color(0xFFB88E56),
    phaseLuteal: Color(0xFFA48AD0),
    phaseMenstrualText: Color(0xFFAC4256),
    phaseFollicularText: Color(0xFF2C7659),
    phaseOvulatoryText: Color(0xFF86602D),
    phaseLutealText: Color(0xFF6A45A6),
    accent: Color(0xFFEBE4D8),
    accentText: Color(0xFF231D1A),
    success: Color(0xFF2C7659),
    successText: Color(0xFF2C7659),
    warning: Color(0xFF96602F),
    warningText: Color(0xFF96602F),
    danger: Color(0xFFB24052),
    dangerText: Color(0xFFAC4256),
    moonGlow: Color(0xFFF6EFE6),
    onPhase: Color(0xFFFFFBF4),
    divider: Color(0x17231D1A),
    track: Color(0xFFECE8E0),
    unknownPhase: Color(0xFFA8708C),
    unknownPhaseText: Color(0xFF7B3F5F),
    heroMenstrual: Color(0xFFA63C52),
    heroFollicular: Color(0xFF276A52),
    heroOvulatory: Color(0xFF8C5A14),
    heroLuteal: Color(0xFF594384),
    onHero: Color(0xFFFFFBF4),
    accentSoft: Color(0xFFEBE4D8),
  );

  static const ElaraPalette dark = ElaraPalette(
    bgPrimary: Color(0xFF0E0D0F),
    bgCard: Color(0xFF171518),
    textPrimary: Color(0xFFF3EDE6),
    textSecondary: Color(0xFF7F776E),
    textSecondaryStrong: Color(0xFFB0A79D),
    phaseMenstrual: Color(0xFFD57C8B),
    phaseFollicular: Color(0xFF4CA484),
    phaseOvulatory: Color(0xFFB88E56),
    phaseLuteal: Color(0xFFA48AD0),
    phaseMenstrualText: Color(0xFFF2A6B3),
    phaseFollicularText: Color(0xFF81CAB0),
    phaseOvulatoryText: Color(0xFFDAB686),
    phaseLutealText: Color(0xFFC8B1E7),
    accent: Color(0xFF2B2723),
    accentText: Color(0xFFF3EDE6),
    success: Color(0xFF8CC7A9),
    successText: Color(0xFF8CC7A9),
    warning: Color(0xFFE7B78D),
    warningText: Color(0xFFE7B78D),
    danger: Color(0xFFF0AAB0),
    dangerText: Color(0xFFF0AAB0),
    moonGlow: Color(0xFF2A2630),
    onPhase: Color(0xFF1A1514),
    divider: Color(0x14FFFFFF),
    track: Color(0xFF1A181C),
    unknownPhase: Color(0xFF8A6A86),
    unknownPhaseText: Color(0xFFDCAAC4),
    heroMenstrual: Color(0xFFD07283),
    heroFollicular: Color(0xFF5FA98C),
    // Dark mode paints its hero with near-black `onHero` ink, so a hero fill
    // must be light enough to carry it. This was a deep bronze on which the
    // phase name and the day count vanished.
    heroOvulatory: Color(0xFFC08A32),
    // Same rule, and this is the one the late-cycle screenshot caught: the
    // page said "Luteal / 10 days late" in near-black on deep purple.
    heroLuteal: Color(0xFF9A86C4),
    onHero: Color(0xFF1A1514),
    accentSoft: Color(0xFF2B2723),
  );

  ElaraPalette copyWith({
    Color? bgPrimary,
    Color? bgCard,
    Color? accent,
    Color? accentSoft,
    Color? accentText,
    Color? textPrimary,
    Color? textSecondary,
    Color? textSecondaryStrong,
    Color? dangerText,
    Color? warningText,
    Color? successText,
    Color? onPhase,
  }) {
    return ElaraPalette(
      bgPrimary: bgPrimary ?? this.bgPrimary,
      bgCard: bgCard ?? this.bgCard,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textSecondaryStrong: textSecondaryStrong ?? this.textSecondaryStrong,
      phaseMenstrual: phaseMenstrual,
      phaseFollicular: phaseFollicular,
      phaseOvulatory: phaseOvulatory,
      phaseLuteal: phaseLuteal,
      phaseMenstrualText: phaseMenstrualText,
      phaseFollicularText: phaseFollicularText,
      phaseOvulatoryText: phaseOvulatoryText,
      phaseLutealText: phaseLutealText,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentText: accentText ?? this.accentText,
      success: success,
      successText: successText ?? this.successText,
      warning: warning,
      warningText: warningText ?? this.warningText,
      danger: danger,
      dangerText: dangerText ?? this.dangerText,
      moonGlow: moonGlow,
      onPhase: onPhase ?? this.onPhase,
      divider: divider,
      track: track,
      unknownPhase: unknownPhase,
      unknownPhaseText: unknownPhaseText,
      heroMenstrual: heroMenstrual,
      heroFollicular: heroFollicular,
      heroOvulatory: heroOvulatory,
      heroLuteal: heroLuteal,
      onHero: onHero,
    );
  }

  /// CSS `color-mix(in oklab, a <weight>%, b)`: `weight` is the proportion of
  /// **`a`** kept, so `colorMixOklab(dye, card, 0.22)` is 22% dye + 78% card —
  /// a soft tint. It used to lerp `a` *toward* `b` by the dye percentage,
  /// which inverted the meaning of every call site: `phaseTint('ovulatory',
  /// pct: 22)` was returning 78% *dye*, i.e. a near-solid honey block, and
  /// `pct: 6` (the "projected day" wash) returned 94% dye — the darker of the
  /// two, the opposite of what the calendar intends.
  static Color colorMixOklab(Color a, Color b, double weight) {
    return oklabMix(a, b, 1 - weight);
  }

  /// Linear interpolation in Oklab from [a] (t=0) to [b] (t=1).
  static Color oklabMix(Color a, Color b, double t) {
    final ca = _toOklab(a);
    final cb = _toOklab(b);
    return _fromOklab(
      ca[0] + (cb[0] - ca[0]) * t,
      ca[1] + (cb[1] - ca[1]) * t,
      ca[2] + (cb[2] - ca[2]) * t,
      (a.a * 255.0).round().clamp(0, 255),
    );
  }

  // Oklab is defined on *linear* sRGB. Flutter's Color channels are
  // gamma-encoded (and already normalised to 0..1), so both directions have to
  // cross the sRGB transfer function (IEC 61966-2-1). Skipping it is not a
  // rounding error: it puts every mix out of gamut, and the clamp then
  // collapses tints to black or blows them out.
  // See test/theme/oklab_test.dart for the round-trip and direction asserts.
  static double _srgbToLinear(double c) =>
      c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  static double _linearToSrgb(double c) {
    final v = c <= 0.0031308 ? c * 12.92 : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
    return v.clamp(0.0, 1.0);
  }

  static List<double> _toOklab(Color c) {
    // `Color.r/.g/.b` are already 0..1 on this Flutter. The old code divided
    // them by 255 as well, so every channel arrived at ~0.0039 and every
    // colour decoded back as pure black — the tint was wrong before the
    // transfer function or the matrix even came into it.
    final r = _srgbToLinear(c.r);
    final g = _srgbToLinear(c.g);
    final b = _srgbToLinear(c.b);
    final l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
    final m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
    final s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;
    final v = math.pow(l, 1 / 3).toDouble();
    final w = math.pow(m, 1 / 3).toDouble();
    final y = math.pow(s, 1 / 3).toDouble();
    return <double>[
      0.2104542553 * v + 0.7936177850 * w - 0.0040720468 * y,
      1.9779984951 * v - 2.4285922050 * w + 0.4505937099 * y,
      0.0259040371 * v + 0.7827717662 * w - 0.8086757660 * y,
    ];
  }

  static Color _fromOklab(double l, double a, double bb, int alpha) {
    final v = l + a * 0.3963377774 + bb * 0.2158037573;
    final w = l - a * 0.1055613458 - bb * 0.0638541728;
    final y = l - a * 0.0894841775 - bb * 1.2914855480;
    final v2 = v * v * v;
    final w2 = w * w * w;
    final y2 = y * y * y;
    // The inverse of the LMS-from-linear-sRGB matrix. (The previous
    // coefficients here were non-standard and did not invert the forward
    // matrix, so even identity mixes drifted.)
    final r = 4.0767416621 * v2 - 3.3077115913 * w2 + 0.2309699292 * y2;
    final g = -1.2684380046 * v2 + 2.6097574011 * w2 - 0.3413193965 * y2;
    final bb2 = -0.0041960863 * v2 - 0.7034186147 * w2 + 1.7076147010 * y2;
    final rf = (_linearToSrgb(r) * 255).round().clamp(0, 255);
    final gf = (_linearToSrgb(g) * 255).round().clamp(0, 255);
    final bf = (_linearToSrgb(bb2) * 255).round().clamp(0, 255);
    return Color.fromARGB(alpha, rf, gf, bf);
  }
}

class ElaraSpacing {
  const ElaraSpacing._();
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  // The redesign's `space-y-11` (44px) between Today's top-level sections.
  static const double section = 44;
  static const double xxxl = 48;

  static const EdgeInsets page = EdgeInsets.symmetric(horizontal: xl);

  static const EdgeInsets card = EdgeInsets.symmetric(
    horizontal: 18,
    vertical: 14,
  );

  static const double readableWidth = 560;

  static const double navigationBarHeight = 88;

  static EdgeInsets pageInsets(
    BuildContext context, {
    double top = lg,
    // xxl plus the nav fade ramp: the last item ends *inside* the fade, which
    // is where content is meant to dissolve under the floating bar. Ending it
    // at the fade's top edge instead leaves the last line of a card hard-cut
    // against an opaque gradient - the "blank space" strip in the report.
    double bottom = xxl + ElaraLayout.navFadeRamp,
    bool underStatusBar = true,
    // Whether this page has to reserve room for the floating bar itself.
    //
    // It does not, inside the app shell: `Scaffold(extendBody: true)` pads the
    // page body by the bar's whole reserve, so the page has *already* been
    // pushed clear of the capsule. Adding the capsule's height here as well is
    // a second margin for one object, and it is the whole of the reported
    // band: 103-113dp of blank paper above the bar on Today, and ~90dp on
    // every page that was never individually corrected - Settings most
    // visibly, because its content is short enough that the band reads as a
    // gap rather than as the end of a scroll.
    //
    // The default is therefore false: reserve nothing, because the Scaffold
    // already has. `reserveBar: true` is for a page that sits *outside* that
    // Scaffold - a full-screen route with no bar of its own.
    bool reserveBar = false,
  }) {
    final layout = ElaraLayout.of(context);
    final media = MediaQuery.of(context);

    final statusBar = underStatusBar ? media.padding.top : 0.0;

    // No bar reserved beside the rail: on a wide window the navigation is a
    // side rail, so there is nothing floating over the bottom of the page.
    //
    // The question is not "is this window wide" but "does it get the rail",
    // which also needs the height. A phone in landscape is wide and short, keeps
    // the floating bar - and was reserving nothing for it, so the last card on
    // every page sat under the bar.
    final hasRail = media.size.width >= 720 && media.size.height >= 520;
    // And nothing reserved when the Scaffold has already paid for it - which,
    // inside the app shell, it always has. See [reserveBar] above.
    final barHeight = hasRail || !reserveBar
        ? 0.0
        : math.max(0.0, layout.navBarHeight + media.padding.bottom);

    // The gutter, and the centring of the reading column, both come from
    // [ElaraLayout] now. This used to recompute a proportion here with its own
    // clamp and its own 560, so the row bleeds and the page padding could - and
    // did - disagree about where the page edge was.
    final gutter = media.size.width > ElaraLayout.readableWidth
        ? (media.size.width - ElaraLayout.readableWidth) / 2
        : layout.gutter;
    return EdgeInsets.fromLTRB(
      gutter,
      statusBar + top,
      gutter,
      bottom + barHeight,
    );
  }
}

class ElaraRadii {
  const ElaraRadii._();
  static const double chip = 8;
  // The redesign's radii, kept 1:1: cards and peek tiles are 28, the hero
  // panel is 40, a way card is 30, and a sheet rounds its top to 34.
  static const double card = 28;
  static const double peek = 28;
  static const double hero = 40;
  static const double way = 30;
  static const double sheet = 34;
  static const double bar = 6;

  static const double glass = 22;
}

class ElaraShadows {
  const ElaraShadows._();
  // The redesign's three elevation levels, kept 1:1 with the CSS. Each is a
  // ring (spreadRadius) plus a short contact shadow plus a long ambient, so
  // a surface reads as lifted by depth rather than by a flat grey.
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0A231D1A),
      offset: Offset(0, 0),
      blurRadius: 0,
      spreadRadius: 1,
    ),
    BoxShadow(color: Color(0x0D231D1A), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(
      color: Color(0x2E231D1A),
      offset: Offset(0, 12),
      blurRadius: 28,
      spreadRadius: -16,
    ),
  ];

  static const List<BoxShadow> lift = [
    BoxShadow(
      color: Color(0x0F231D1A),
      offset: Offset(0, 0),
      blurRadius: 0,
      spreadRadius: 1,
    ),
    BoxShadow(color: Color(0x0F231D1A), offset: Offset(0, 2), blurRadius: 4),
    BoxShadow(
      color: Color(0x47231D1A),
      offset: Offset(0, 22),
      blurRadius: 44,
      spreadRadius: -18,
    ),
  ];

  static const List<BoxShadow> bar = [
    BoxShadow(
      color: Color(0x0F231D1A),
      offset: Offset(0, 0),
      blurRadius: 0,
      spreadRadius: 1,
    ),
    BoxShadow(color: Color(0x12231D1A), offset: Offset(0, 6), blurRadius: 14),
    BoxShadow(
      color: Color(0x42231D1A),
      offset: Offset(0, 24),
      blurRadius: 48,
      spreadRadius: -12,
    ),
  ];

  static const List<BoxShadow> glass = [
    BoxShadow(
      color: Color(0x0A000000),
      offset: Offset(0, 6),
      blurRadius: 18,
      spreadRadius: -6,
    ),
  ];

  static const List<BoxShadow> glassDark = [
    BoxShadow(
      color: Color(0x66000000),
      offset: Offset(0, 8),
      blurRadius: 22,
      spreadRadius: -6,
    ),
    BoxShadow(
      color: Color(0x2E000000),
      offset: Offset(0, 2),
      blurRadius: 6,
      spreadRadius: -2,
    ),
  ];

  static const List<BoxShadow> none = [];
}

class ElaraTypography {
  const ElaraTypography();

  static const String family = 'Hind Siliguri';

  // The display serif from the web prototype, for the big phase numbers,
  // section headings and countdowns. The body stays on the sans.
  static const String displayFamily = 'Newsreader';

  static const List<String> banglaFamily = <String>[];

  static String get activeFamily => _activeFamily ?? family;
  static List<String> get activeFallbacks => _activeFallbacks ?? banglaFamily;
  static String get activeDisplayFamily =>
      _activeDisplayFamily ?? displayFamily;
  static String? _activeFamily;
  static List<String>? _activeFallbacks;
  static String? _activeDisplayFamily;

  static void overrideFamily(
    String family, {
    List<String> fallbacks = const [],
  }) {
    _activeFamily = family;
    _activeFallbacks = fallbacks;
  }

  static void overrideDisplayFamily(String family) {
    _activeDisplayFamily = family;
  }

  static void resetFamily() {
    _activeFamily = null;
    _activeFallbacks = null;
    _activeDisplayFamily = null;
  }

  static TextStyle _style(
    TextStyle base, {
    required FontWeight weight,
    required double size,
    required String fontFamily,
    double? height,
    double? letterSpacing,
  }) {
    final resolved = switch (weight) {
      FontWeight.w700 || FontWeight.w800 || FontWeight.w900 => FontWeight.w700,
      FontWeight.w600 => FontWeight.w600,
      FontWeight.w500 => FontWeight.w500,

      _ => FontWeight.w400,
    };
    return TextStyle(
      fontFamily: fontFamily,
      fontFamilyFallback: activeFallbacks,
      fontWeight: resolved,
      fontSize: size,
      height: height,
      letterSpacing: letterSpacing,
      color: base.color,
      fontFeatures: base.fontFeatures,
    );
  }

  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  TextStyle display(Color color, {double size = 30}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w500,
    size: size,
    fontFamily: activeDisplayFamily,
    height: 1.1,
    letterSpacing: -0.4,
  );

  TextStyle displayHeading(Color color, {double size = 22}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w600,
    size: size,
    fontFamily: activeDisplayFamily,
    height: 1.15,
    letterSpacing: -0.3,
  );

  TextStyle displayNumber(Color color, {double size = 56}) => _style(
    TextStyle(color: color, fontFeatures: tabularFigures),
    weight: FontWeight.w600,
    size: size,
    fontFamily: activeDisplayFamily,
    height: 1.05,
  );

  TextStyle number(Color color, {double size = 18, FontWeight? weight}) =>
      _style(
        TextStyle(color: color, fontFeatures: tabularFigures),
        weight: weight ?? FontWeight.w700,
        size: size,
        fontFamily: activeFamily,
      );
  TextStyle headline(Color color, {double size = 24}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w700,
    size: size,
    fontFamily: activeFamily,
    height: 1.2,
  );
  TextStyle title(Color color, {double size = 18}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w700,
    size: size,
    fontFamily: activeFamily,
    height: 1.25,
  );
  TextStyle subtitle(Color color, {double size = 15}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w500,
    size: size,
    fontFamily: activeFamily,
    height: 1.35,
  );

  TextStyle body(Color color, {double size = 15}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w500,
    size: size,
    fontFamily: activeFamily,
    height: 1.5,
  );
  TextStyle bodyStrong(Color color, {double size = 15}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w600,
    size: size,
    fontFamily: activeFamily,
    height: 1.4,
  );

  TextStyle label(Color color, {double size = 13}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w400,
    size: size,
    fontFamily: activeFamily,
    height: 1.4,
  );

  TextStyle caption(Color color, {double size = 12}) => _style(
    TextStyle(color: color),
    weight: FontWeight.w400,
    size: size,
    fontFamily: activeFamily,
    height: 1.4,
  );

  TextStyle overline(Color color) => _style(
    TextStyle(color: color),
    weight: FontWeight.w500,
    size: 11,
    fontFamily: activeFamily,
    height: 1.2,
    letterSpacing: 0.8,
  );
}

@immutable
class ElaraTokens extends ThemeExtension<ElaraTokens> {
  const ElaraTokens({
    required this.palette,
    required this.typography,
    required this.isDark,
  });
  final ElaraPalette palette;
  final ElaraTypography typography;
  final bool isDark;
  Color get bgPrimary => palette.bgPrimary;
  Color get bgCard => palette.bgCard;
  Color get textPrimary => palette.textPrimary;
  Color get textSecondary => palette.textSecondary;
  Color get textSecondaryStrong => palette.textSecondaryStrong;
  Color get accent => palette.accent;
  Color get accentSoft => palette.accentSoft;

  /// `--on-ink`: the ink that sits on a filled ink surface (primary buttons).
  Color get onInk => isDark ? const Color(0xFF1A1514) : const Color(0xFFFFFBF4);
  Color get accentText => palette.accentText;
  Color get success => palette.success;
  Color get successText => palette.successText;
  Color get warning => palette.warning;
  Color get warningText => palette.warningText;
  Color get danger => palette.danger;
  Color get dangerText => palette.dangerText;
  Color get moonGlow => palette.moonGlow;
  Color get onPhase => palette.onPhase;
  Color get divider => palette.divider;
  Color get track => palette.track;

  Color get glassSheen =>
      isDark ? const Color(0x0AFFFFFF) : const Color(0xB3FFFFFF);

  Color get glassTopEdge =>
      isDark ? const Color(0x14FFFFFF) : const Color(0x00FFFFFF);

  Color get glassRim =>
      isDark ? const Color(0x0AFFFFFF) : const Color(0x0F241E1B);

  Color get glassBase => isDark ? const Color(0xFF16161A) : palette.bgCard;

  Color get transparent => const Color(0x00000000);

  Color get scrim => isDark ? const Color(0x99000000) : const Color(0x6B1C1614);

  Color phaseFill(String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return palette.phaseMenstrual;
      case 'follicular':
        return palette.phaseFollicular;
      case 'ovulatory':
        return palette.phaseOvulatory;
      case 'luteal':
        return palette.phaseLuteal;
      default:
        return palette.unknownPhase;
    }
  }

  Color phaseText(String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return palette.phaseMenstrualText;
      case 'follicular':
        return palette.phaseFollicularText;
      case 'ovulatory':
        return palette.phaseOvulatoryText;
      case 'luteal':
        return palette.phaseLutealText;
      default:
        return palette.unknownPhaseText;
    }
  }

  Color phaseWash(String phaseKey, {double opacity = 0.22}) =>
      phaseFill(phaseKey).withValues(alpha: opacity);

  // The redesign's `tint(k, pct)` = color-mix(in oklab, dye p%, card): a
  // soft, perceptually-mixed fill of the phase dye over the card colour.
  // Solid alpha blends read muddy; oklab keeps the tint clean in light and
  // dark. pct is 0..100 of the dye.
  Color phaseTint(String phaseKey, {double pct = 18}) {
    return ElaraPalette.colorMixOklab(
      phaseFill(phaseKey),
      palette.bgCard,
      pct / 100,
    );
  }

  Color heroFill(String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return palette.heroMenstrual;
      case 'follicular':
        return palette.heroFollicular;
      case 'ovulatory':
        return palette.heroOvulatory;
      case 'luteal':
        return palette.heroLuteal;
      // An overdue cycle used to fall through to `textPrimary`, which is
      // near-white in dark mode and near-black in light - so a late period
      // rendered the hero's cream `onHero` ink on a pale slab, and the number
      // and the phase label went body-weight illegible at exactly the moment
      // the card matters most. A late cycle is still a luteal cycle running
      // long: it keeps the luteal colour and only the wording changes.
      case 'unknown':
      default:
        return palette.heroLuteal;
    }
  }

  Color get onHero => palette.onHero;
  @override
  ElaraTokens copyWith({
    ElaraPalette? palette,
    ElaraTypography? typography,
    bool? isDark,
  }) {
    return ElaraTokens(
      palette: palette ?? this.palette,
      typography: typography ?? this.typography,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  ElaraTokens lerp(ThemeExtension<ElaraTokens>? other, double t) {
    if (other is! ElaraTokens) return this;

    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    final a = palette;
    final b = other.palette;
    return ElaraTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      typography: other.typography,
      palette: ElaraPalette(
        bgPrimary: mix(a.bgPrimary, b.bgPrimary),
        bgCard: mix(a.bgCard, b.bgCard),
        textPrimary: mix(a.textPrimary, b.textPrimary),
        textSecondary: mix(a.textSecondary, b.textSecondary),
        textSecondaryStrong: mix(a.textSecondaryStrong, b.textSecondaryStrong),
        phaseMenstrual: mix(a.phaseMenstrual, b.phaseMenstrual),
        phaseFollicular: mix(a.phaseFollicular, b.phaseFollicular),
        phaseOvulatory: mix(a.phaseOvulatory, b.phaseOvulatory),
        phaseLuteal: mix(a.phaseLuteal, b.phaseLuteal),
        phaseMenstrualText: mix(a.phaseMenstrualText, b.phaseMenstrualText),
        phaseFollicularText: mix(a.phaseFollicularText, b.phaseFollicularText),
        phaseOvulatoryText: mix(a.phaseOvulatoryText, b.phaseOvulatoryText),
        phaseLutealText: mix(a.phaseLutealText, b.phaseLutealText),
        accent: mix(a.accent, b.accent),
        accentSoft: mix(a.accentSoft, b.accentSoft),
        accentText: mix(a.accentText, b.accentText),
        success: mix(a.success, b.success),
        successText: mix(a.successText, b.successText),
        warning: mix(a.warning, b.warning),
        warningText: mix(a.warningText, b.warningText),
        danger: mix(a.danger, b.danger),
        dangerText: mix(a.dangerText, b.dangerText),
        moonGlow: mix(a.moonGlow, b.moonGlow),
        onPhase: mix(a.onPhase, b.onPhase),
        divider: mix(a.divider, b.divider),
        track: mix(a.track, b.track),
        unknownPhase: mix(a.unknownPhase, b.unknownPhase),
        unknownPhaseText: mix(a.unknownPhaseText, b.unknownPhaseText),
        heroMenstrual: mix(a.heroMenstrual, b.heroMenstrual),
        heroFollicular: mix(a.heroFollicular, b.heroFollicular),
        heroOvulatory: mix(a.heroOvulatory, b.heroOvulatory),
        heroLuteal: mix(a.heroLuteal, b.heroLuteal),
        onHero: mix(a.onHero, b.onHero),
      ),
    );
  }
}

class ElaraTheme {
  const ElaraTheme._();
  static ThemeData light({String? phaseKey}) =>
      _build(ElaraPalette.light, Brightness.light, phaseKey);
  static ThemeData dark({String? phaseKey}) =>
      _build(ElaraPalette.dark, Brightness.dark, phaseKey);

  static const String neutralPhaseKey = 'unknown';

  static const double surfaceTintOpacity = 0.08;

  static bool isCyclePhase(String? phaseKey) => const {
    'menstrual',
    'follicular',
    'ovulatory',
    'luteal',
  }.contains(phaseKey);

  static ElaraPalette paletteFor(ElaraPalette base, String? phaseKey) {
    if (!isCyclePhase(phaseKey)) return base;
    final accent = _phaseFill(base, phaseKey!);
    final isDark = base.bgPrimary.computeLuminance() < 0.5;

    Color ink(Color colour) => _ensureContrastOn(
      colour,
      [base.bgCard, base.bgPrimary],
      minRatio: 4.5,
      towards: isDark ? const Color(0xFFFFFFFF) : const Color(0xFF000000),
    );

    return base.copyWith(
      accent: accent,

      onPhase: _inkOn(accent),

      accentText: ink(_phaseText(base, phaseKey)),
      textPrimary: ink(base.textPrimary),
      textSecondary: ink(base.textSecondary),
      textSecondaryStrong: ink(base.textSecondaryStrong),
      dangerText: ink(base.dangerText),
      warningText: ink(base.warningText),
      successText: ink(base.successText),
    );
  }

  static Color _ensureContrast(
    Color colour,
    Color background, {
    required double minRatio,
    required Color towards,
  }) {
    if (contrastRatio(colour, background) >= minRatio) return colour;
    var candidate = colour;

    for (var step = 0; step < 20; step++) {
      candidate = Color.alphaBlend(towards.withValues(alpha: 0.03), candidate);
      if (contrastRatio(candidate, background) >= minRatio) return candidate;
    }

    return towards;
  }

  static Color _ensureContrastOn(
    Color colour,
    List<Color> backgrounds, {
    required double minRatio,
    required Color towards,
  }) {
    double worst(Color c) => backgrounds
        .map((background) => contrastRatio(c, background))
        .reduce((a, b) => a < b ? a : b);
    var candidate = colour;
    for (var step = 0; step < 20; step++) {
      if (worst(candidate) >= minRatio) return candidate;
      candidate = Color.alphaBlend(towards.withValues(alpha: 0.03), candidate);
    }

    return towards;
  }

  static Color _inkOn(Color fill) {
    const deep = Color(0xFF141C28);
    const cream = Color(0xFFFFFBF4);
    final useDeep = contrastRatio(deep, fill) >= contrastRatio(cream, fill);
    return _ensureContrast(
      useDeep ? deep : cream,
      fill,
      minRatio: 4.5,
      towards: useDeep ? const Color(0xFF000000) : const Color(0xFFFFFFFF),
    );
  }

  static double contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }

  static Color _phaseFill(ElaraPalette p, String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return p.phaseMenstrual;
      case 'follicular':
        return p.phaseFollicular;
      case 'ovulatory':
        return p.phaseOvulatory;
      case 'luteal':
        return p.phaseLuteal;
      default:
        return p.unknownPhase;
    }
  }

  static Color _phaseText(ElaraPalette p, String phaseKey) {
    switch (phaseKey) {
      case 'menstrual':
        return p.phaseMenstrualText;
      case 'follicular':
        return p.phaseFollicularText;
      case 'ovulatory':
        return p.phaseOvulatoryText;
      case 'luteal':
        return p.phaseLutealText;
      default:
        return p.unknownPhaseText;
    }
  }

  static ThemeData _build(
    ElaraPalette basePalette,
    Brightness brightness,
    String? phaseKey,
  ) {
    final palette = paletteFor(basePalette, phaseKey);
    final tokens = ElaraTokens(
      palette: palette,
      typography: const ElaraTypography(),
      isDark: brightness == Brightness.dark,
    );
    final scheme = ColorScheme(
      brightness: brightness,
      primary: palette.accent,
      onPrimary: palette.onPhase,
      secondary: palette.phaseLuteal,
      onSecondary: palette.onPhase,
      error: palette.danger,
      onError: palette.onPhase,
      surface: palette.bgCard,
      onSurface: palette.textPrimary,

      surfaceContainerHighest: palette.bgCard,
      outline: palette.divider,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,

      fontFamily: ElaraTypography.activeFamily,
      fontFamilyFallback: ElaraTypography.activeFallbacks,
      scaffoldBackgroundColor: palette.bgPrimary,

      shadowColor: Colors.transparent,
      splashFactory: InkSparkle.splashFactory,
      extensions: [tokens],
      textTheme: TextTheme(
        displayLarge: tokens.typography.displayNumber(palette.textPrimary),
        headlineMedium: tokens.typography.headline(palette.textPrimary),
        titleLarge: tokens.typography.title(palette.textPrimary),
        titleMedium: tokens.typography.body(palette.textPrimary),
        bodyLarge: tokens.typography.body(palette.textPrimary),
        bodyMedium: tokens.typography.body(palette.textPrimary),
        bodySmall: tokens.typography.caption(palette.textSecondaryStrong),
        labelLarge: tokens.typography.label(palette.textPrimary),
      ),
      dividerTheme: DividerThemeData(
        color: palette.divider,
        thickness: 1,
        space: 1,
      ),

      chipTheme: ChipThemeData(
        backgroundColor: palette.bgCard,
        selectedColor: palette.moonGlow,
        checkmarkColor: palette.textPrimary,
        side: BorderSide(color: palette.divider),
        labelStyle: tokens.typography.label(palette.textPrimary),
        secondaryLabelStyle: tokens.typography.label(palette.textPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ElaraRadii.chip),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bgPrimary,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: tokens.typography.headline(palette.textPrimary),

        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
          statusBarBrightness: brightness == Brightness.dark
              ? Brightness.dark
              : Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: brightness == Brightness.dark
              ? Brightness.light
              : Brightness.dark,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        ),
      ),
      cardTheme: CardThemeData(
        color: palette.bgCard,
        elevation: 0,
        shadowColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ElaraRadii.card),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.bgCard,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(ElaraRadii.sheet),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.bgCard,
        elevation: 0,
        contentTextStyle: tokens.typography.caption(
          palette.textSecondaryStrong,
        ),
        actionTextColor: palette.accentText,
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: ElaraSpacing.lg,
          vertical: ElaraSpacing.sm,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ElaraRadii.card),
          side: BorderSide(color: palette.divider, width: 1),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.bgCard
              : palette.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.accent
              : palette.track,
        ),
        trackOutlineColor: WidgetStateProperty.all(palette.divider),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.onPhase
                : palette.textPrimary,
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? palette.accent
                : palette.bgCard,
          ),
          side: WidgetStateProperty.all(BorderSide(color: palette.divider)),
          textStyle: WidgetStateProperty.all(
            tokens.typography.label(palette.textPrimary),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.accentText,
          textStyle: tokens.typography.bodyStrong(palette.accentText),
        ),
      ),
      // The prototype's primary button is `bg-ink text-on-ink`: near-black on
      // paper, never a saturated phase slab. `palette.accent` is the phase dye
      // (it gets re-pointed per phase by paletteFor), so binding the primary
      // button to it painted "Period start" in solid honey — a loud slab that
      // the reference does not have. Phase-coloured actions use
      // ProtoButtonVariant.phase explicitly instead.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.textPrimary,
          foregroundColor: tokens.onInk,
          elevation: 0,
          textStyle: tokens.typography.bodyStrong(tokens.onInk),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ElaraRadii.chip),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: ElaraSpacing.xl,
            vertical: ElaraSpacing.md,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.accentText,
          side: BorderSide(color: palette.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ElaraRadii.chip),
          ),
          textStyle: tokens.typography.bodyStrong(palette.accentText),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.accent,
        linearTrackColor: palette.track,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.bgCard,
        surfaceTintColor: Colors.transparent,
        indicatorColor: palette.moonGlow,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => tokens.typography.caption(
            states.contains(WidgetState.selected)
                ? palette.textPrimary
                : palette.textSecondaryStrong,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? palette.accentText
                : palette.textSecondaryStrong,
          ),
        ),
      ),
    );
  }
}

extension ElaraThemeContext on BuildContext {
  ElaraTokens get elara =>
      Theme.of(this).extension<ElaraTokens>() ??
      const ElaraTokens(
        palette: ElaraPalette.light,
        typography: ElaraTypography(),
        isDark: false,
      );
  ElaraPalette get palette => elara.palette;
  ElaraTypography get type => elara.typography;
}
