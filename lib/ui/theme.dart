import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const appVersion = 'v0.4.2';

/// Signalrot „Apotheke“ (hell). Rot heißt: jetzt handeln (fällig, vergessen, Vorrat knapp).
/// Für kontextabhängige Farben `context.mc` bzw. das ColorScheme nutzen.
const signalRed = Color(0xFFD93636);

/// Graphit: Text, Hauptknöpfe, Auswahl.
const graphite = Color(0xFF16191C);

/// Farbcode-Palette für Medikamente.
const medColors = <int>[
  0xFFEF4444,
  0xFFF97316,
  0xFFF59E0B,
  0xFFEAB308,
  0xFF84CC16,
  0xFF22C55E,
  0xFF14B8A6,
  0xFF06B6D4,
  0xFF0EA5E9,
  0xFF3B82F6,
  0xFF6366F1,
  0xFF8B5CF6,
  0xFFA855F7,
  0xFFD946EF,
  0xFFEC4899,
  0xFFF43F5E,
  0xFF78716C,
  0xFFE7E5E4,
];

/// Farben der Identität „Apotheke“, die das ColorScheme nicht abdeckt (hell/dunkel).
@immutable
class MedzColors extends ThemeExtension<MedzColors> {
  const MedzColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.muted,
    required this.nav,
    required this.sel,
    required this.acc,
    required this.onAcc,
    required this.accSoft,
    required this.onAccSoft,
    required this.ring,
    required this.ok,
    required this.okSoft,
    required this.onOkSoft,
    required this.warn,
    required this.bad,
    required this.badSoft,
    required this.onBadSoft,
    required this.cardBorder,
    required this.fabShadow,
    required this.foil,
    required this.foilShadow,
    required this.cupHi,
    required this.cupLo,
    required this.cupShadow,
    required this.flat,
    required this.flat2,
    required this.holeA,
    required this.holeB,
    required this.check,
    required this.perf,
    required this.print,
  });

  final Color bg, surface, surface2, line, muted, nav, sel;
  final Color acc, onAcc, accSoft, onAccSoft, ring;
  final Color ok, okSoft, onOkSoft, warn, bad, badSoft, onBadSoft;
  final Color cardBorder;
  final List<BoxShadow> fabShadow;

  /// Blister: Folie (Verlauf), Näpfchen (hell/dunkel), durchgedrückte Folie, Loch, Perforation, Aufdruck.
  final List<Color> foil;
  final List<BoxShadow> foilShadow;
  final Color cupHi, cupLo;
  final List<BoxShadow> cupShadow;
  final Color flat, flat2, holeA, holeB, check, perf, print;

  static const light = MedzColors(
    bg: Color(0xFFEEF0F2),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFF4F5F6),
    line: Color(0xFFDDE1E5),
    muted: Color(0xFF69727A),
    nav: Color(0xFFF7F8F9),
    sel: Color(0xFFE2E6E9),
    acc: signalRed,
    onAcc: Colors.white,
    accSoft: Color(0xFFFBE3E1),
    onAccSoft: Color(0xFF8E1C1C),
    ring: Color(0xFFF3C9C5),
    ok: Color(0xFF3F474E),
    okSoft: Color(0xFFE2E6E9),
    onOkSoft: graphite,
    warn: signalRed,
    bad: signalRed,
    badSoft: Color(0xFFFBE3E1),
    onBadSoft: Color(0xFF8E1C1C),
    cardBorder: Color(0xFFDDE1E5),
    fabShadow: [BoxShadow(color: Color(0x3816191C), blurRadius: 22)],
    foil: [Color(0xFFFFFFFF), Color(0xFFE1E6EA), Color(0xFFF4F6F7), Color(0xFFDCE2E6)],
    foilShadow: [BoxShadow(color: Color(0x1A14191E), blurRadius: 24, offset: Offset(0, 8))],
    cupHi: Color(0xFFFFFFFF),
    cupLo: Color(0xFFE3E8EC),
    cupShadow: [BoxShadow(color: Color(0x2214191E), blurRadius: 10, offset: Offset(0, 5))],
    flat: Color(0xFFD6DCE1),
    flat2: Color(0xFFCDD4DA),
    holeA: Color(0xFFAEB7BE),
    holeB: Color(0xFFC5CCD2),
    check: Colors.white,
    perf: Color(0xFFC3CAD0),
    print: Color(0xFF8A939A),
  );

  static const dark = MedzColors(
    bg: Color(0xFF0F1215),
    surface: Color(0xFF161A1E),
    surface2: Color(0xFF1C2126),
    line: Color(0xFF242A30),
    muted: Color(0xFF8F989F),
    nav: Color(0xFF13171A),
    sel: Color(0xFF262D33),
    acc: Color(0xFFFF6B66),
    onAcc: Color(0xFF2A0606),
    accSoft: Color(0xFF3A1A1A),
    onAccSoft: Color(0xFFFFB4AE),
    ring: Color(0xFF4A2424),
    ok: Color(0xFFB8C0C6),
    okSoft: Color(0xFF262D33),
    onOkSoft: Color(0xFFE9ECEF),
    warn: Color(0xFFFF6B66),
    bad: Color(0xFFFF6B66),
    badSoft: Color(0xFF3A1A1A),
    onBadSoft: Color(0xFFFFB4AE),
    cardBorder: Color(0xFF242A30),
    fabShadow: [],
    foil: [Color(0xFF2B3238), Color(0xFF1B2025), Color(0xFF22282D), Color(0xFF262C32)],
    foilShadow: [BoxShadow(color: Color(0xFF2D343A), spreadRadius: 1)],
    cupHi: Color(0xFF3B444B),
    cupLo: Color(0xFF1F252A),
    cupShadow: [BoxShadow(color: Color(0x80000000), blurRadius: 12, offset: Offset(0, 5))],
    flat: Color(0xFF1A1F23),
    flat2: Color(0xFF20262B),
    holeA: Color(0xFF05070A),
    holeB: Color(0xFF11151A),
    check: Color(0xFFFF6B66),
    perf: Color(0xFF363E45),
    print: Color(0xFF6E787F),
  );

  /// Farbe für Text/Icons auf [ok]/[bad]/[warn]-Flächen.
  Color get onStatus => bg;

  @override
  MedzColors copyWith() => this;

  @override
  MedzColors lerp(MedzColors? other, double t) => t < .5 || other == null ? this : other;
}

extension MedzColorsX on BuildContext {
  MedzColors get mc => Theme.of(this).extension<MedzColors>() ?? MedzColors.light;
}

ColorScheme _scheme(bool dark) => dark
    ? const ColorScheme(
        brightness: Brightness.dark,
        primary: Color(0xFFE9ECEF),
        onPrimary: Color(0xFF0F1215),
        primaryContainer: Color(0xFF262D33),
        onPrimaryContainer: Color(0xFFE9ECEF),
        secondary: Color(0xFFB8C0C6),
        onSecondary: Color(0xFF0F1215),
        secondaryContainer: Color(0xFF262D33),
        onSecondaryContainer: Color(0xFFE9ECEF),
        tertiary: Color(0xFFFF6B66),
        onTertiary: Color(0xFF2A0606),
        tertiaryContainer: Color(0xFF3A1A1A),
        onTertiaryContainer: Color(0xFFFFB4AE),
        error: Color(0xFFFF6B66),
        onError: Color(0xFF2A0606),
        errorContainer: Color(0xFF3A1A1A),
        onErrorContainer: Color(0xFFFFB4AE),
        surface: Color(0xFF0F1215),
        onSurface: Color(0xFFE9ECEF),
        onSurfaceVariant: Color(0xFF8F989F),
        surfaceDim: Color(0xFF0F1215),
        surfaceBright: Color(0xFF262D33),
        surfaceContainerLowest: Color(0xFF0A0C0E),
        surfaceContainerLow: Color(0xFF161A1E),
        surfaceContainer: Color(0xFF161A1E),
        surfaceContainerHigh: Color(0xFF1C2126),
        surfaceContainerHighest: Color(0xFF262D33),
        outline: Color(0xFF59626A),
        outlineVariant: Color(0xFF242A30),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: Color(0xFFE9ECEF),
        onInverseSurface: Color(0xFF16191C),
        inversePrimary: graphite,
        surfaceTint: Colors.transparent,
      )
    : const ColorScheme(
        brightness: Brightness.light,
        primary: graphite,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFE2E6E9),
        onPrimaryContainer: graphite,
        secondary: Color(0xFF3F474E),
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFE2E6E9),
        onSecondaryContainer: graphite,
        tertiary: signalRed,
        onTertiary: Colors.white,
        tertiaryContainer: Color(0xFFFBE3E1),
        onTertiaryContainer: Color(0xFF8E1C1C),
        error: signalRed,
        onError: Colors.white,
        errorContainer: Color(0xFFFBE3E1),
        onErrorContainer: Color(0xFF8E1C1C),
        surface: Color(0xFFEEF0F2),
        onSurface: graphite,
        onSurfaceVariant: Color(0xFF69727A),
        surfaceDim: Color(0xFFE2E6E9),
        surfaceBright: Color(0xFFFFFFFF),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFFFFFFF),
        surfaceContainer: Color(0xFFF7F8F9),
        surfaceContainerHigh: Color(0xFFF4F5F6),
        surfaceContainerHighest: Color(0xFFE2E6E9),
        outline: Color(0xFF8A939A),
        outlineVariant: Color(0xFFDDE1E5),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: graphite,
        onInverseSurface: Color(0xFFEEF0F2),
        inversePrimary: Color(0xFFE9ECEF),
        surfaceTint: Colors.transparent,
      );

final String? _bodyFamily = GoogleFonts.schibstedGrotesk().fontFamily;
final String? _monoFamily = GoogleFonts.splineSansMono().fontFamily;

/// Titelschrift: Schibsted Grotesk, kräftig und eng gesetzt (Titel, Zahlen, Wortmarke).
TextStyle displayFont([TextStyle? s]) =>
    (s ?? const TextStyle()).copyWith(fontFamily: _bodyFamily, fontWeight: FontWeight.w800, letterSpacing: -.6);

/// Monospace (Spline Sans Mono) für Uhrzeiten, Dosierungen und Aufdrucke.
TextStyle monoFont([TextStyle? s]) => (s ?? const TextStyle()).copyWith(fontFamily: _monoFamily);

/// Aufdruck-Label: Versal, gesperrt, Monospace in Druckfarbe.
TextStyle printLabel(BuildContext context, {Color? color, double size = 10.5}) => TextStyle(
  fontFamily: _monoFamily,
  fontSize: size,
  letterSpacing: size * .14,
  fontWeight: FontWeight.w500,
  color: color ?? context.mc.print,
);

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = _scheme(dark);
  final mc = dark ? MedzColors.dark : MedzColors.light;
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  // google_fonts lädt die Schriften beim ersten Zugriff; Schibsted Grotesk gilt für das ganze Theme.
  final body = base.textTheme.apply(
    fontFamily: _bodyFamily,
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  TextStyle? head(TextStyle? s, FontWeight w, [double ls = -0.5]) => s?.copyWith(fontWeight: w, letterSpacing: ls);
  final text = body.copyWith(
    displayLarge: head(body.displayLarge, FontWeight.w800, -1.5),
    displayMedium: head(body.displayMedium, FontWeight.w800, -1.3),
    displaySmall: head(body.displaySmall, FontWeight.w800, -1.1),
    headlineLarge: head(body.headlineLarge, FontWeight.w800, -1),
    headlineMedium: head(body.headlineMedium, FontWeight.w800, -1),
    headlineSmall: head(body.headlineSmall, FontWeight.w800, -.8),
    titleLarge: head(body.titleLarge, FontWeight.w800, -.5),
    titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    titleSmall: body.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    labelLarge: body.labelLarge?.copyWith(fontWeight: FontWeight.w700),
  );
  final cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(22),
    side: BorderSide(color: mc.cardBorder),
  );
  return base.copyWith(
    scaffoldBackgroundColor: mc.bg,
    canvasColor: mc.bg,
    textTheme: text,
    extensions: [mc],
    cardTheme: CardThemeData(elevation: 0, color: mc.surface, shape: cardShape, margin: EdgeInsets.zero),
    appBarTheme: AppBarTheme(
      backgroundColor: mc.bg,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: _bodyFamily,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -.4,
        color: scheme.onSurface,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: mc.nav,
      indicatorColor: mc.sel,
      indicatorShape: const StadiumBorder(),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? scheme.onSurface : mc.muted),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => text.labelMedium?.copyWith(
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: s.contains(WidgetState.selected) ? scheme.onSurface : mc.muted,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: const StadiumBorder(),
      extendedTextStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: mc.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: mc.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.onSurface, width: 1.5),
      ),
      floatingLabelStyle: TextStyle(color: scheme.onSurface),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: mc.line),
      backgroundColor: mc.surface,
      selectedColor: mc.sel,
      checkmarkColor: scheme.onSurface,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        side: BorderSide(color: mc.line, width: 1.5),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurface,
        shape: const StadiumBorder(),
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        side: WidgetStatePropertyAll(BorderSide(color: mc.sel, width: 3)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? mc.surface : mc.sel),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.onSurface : mc.muted,
        ),
        iconColor: WidgetStatePropertyAll(scheme.onSurface),
        textStyle: WidgetStatePropertyAll(text.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : mc.line,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.onSurface,
      thumbColor: scheme.onSurface,
      inactiveTrackColor: mc.sel,
    ),
    listTileTheme: ListTileThemeData(iconColor: mc.muted),
    dividerTheme: DividerThemeData(color: mc.line, space: 1, thickness: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: mc.bg,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: mc.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: mc.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      titleTextStyle: TextStyle(
        fontFamily: _bodyFamily,
        fontSize: 21,
        fontWeight: FontWeight.w800,
        letterSpacing: -.4,
        color: scheme.onSurface,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    badgeTheme: BadgeThemeData(backgroundColor: mc.acc, textColor: mc.onAcc),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.onSurface, linearTrackColor: mc.sel),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
    ),
  );
}

extension ColorX on Color {
  Color darken([double amount = .15]) {
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }

  Color lighten([double amount = .15]) {
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }

  /// Lesbare Textfarbe auf dieser Hintergrundfarbe.
  Color get onColor => computeLuminance() > 0.55 ? graphite : Colors.white;
}
