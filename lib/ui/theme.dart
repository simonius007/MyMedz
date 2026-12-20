import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const appVersion = 'v0.3.0';

/// Markenfarbe „Lagune“ (hell). Für kontextabhängige Farben `context.mc` bzw. das ColorScheme nutzen.
const brandColor = Color(0xFF0B6E6C);

/// Apricot: markiert das, was jetzt zu tun ist.
const apricot = Color(0xFFFF8A57);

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

/// Deckelfarben der Pillenbox (Mo–So), auf die Palette „Lagune“ abgestimmt.
const dayLidColors = <Color>[
  Color(0xFFF28B82),
  Color(0xFFF6AE6B),
  Color(0xFFF2D06B),
  Color(0xFF8FD19E),
  Color(0xFF7FB8F0),
  Color(0xFFA99AF0),
  Color(0xFFF39AC4),
];

/// Zusätzliche Markenfarben, die das ColorScheme nicht abdeckt (hell/dunkel).
@immutable
class MedzColors extends ThemeExtension<MedzColors> {
  const MedzColors({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.muted,
    required this.nav,
    required this.tray,
    required this.acc,
    required this.onAcc,
    required this.accSoft,
    required this.onAccSoft,
    required this.ok,
    required this.okSoft,
    required this.onOkSoft,
    required this.warn,
    required this.bad,
    required this.badSoft,
    required this.onBadSoft,
    required this.cardBorder,
    required this.cardShadow,
    required this.fabShadow,
  });

  final Color bg, surface, surface2, line, muted, nav, tray;
  final Color acc, onAcc, accSoft, onAccSoft;
  final Color ok, okSoft, onOkSoft, warn, bad, badSoft, onBadSoft;

  /// Kontur für Karten (nur im Dark Mode sichtbar).
  final Color cardBorder;
  final List<BoxShadow> cardShadow;

  /// Schatten mittig hinter dem FAB.
  final List<BoxShadow> fabShadow;

  static const light = MedzColors(
    bg: Color(0xFFF5F4EF),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEEEDE6),
    line: Color(0xFFE3E1D8),
    muted: Color(0xFF5B6664),
    nav: Color(0xFFFFFFFF),
    tray: Color(0xFFECEAE2),
    acc: apricot,
    onAcc: Color(0xFF2B1306),
    accSoft: Color(0xFFFFE6DA),
    onAccSoft: Color(0xFFA23F12),
    ok: Color(0xFF1F8A5B),
    okSoft: Color(0xFFDDF3E7),
    onOkSoft: Color(0xFF17643F),
    warn: Color(0xFFC4561F),
    bad: Color(0xFFC93A4B),
    badSoft: Color(0xFFFBE1E4),
    onBadSoft: Color(0xFF9E2232),
    cardBorder: Colors.transparent,
    cardShadow: [
      BoxShadow(color: Color(0x0D15201F), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x0F15201F), blurRadius: 24, offset: Offset(0, 8)),
    ],
    fabShadow: [BoxShadow(color: Color(0x470B6E6C), blurRadius: 22)],
  );

  static const dark = MedzColors(
    bg: Color(0xFF0C1514),
    surface: Color(0xFF142120),
    surface2: Color(0xFF1C2C2A),
    line: Color(0xFF263835),
    muted: Color(0xFF9DB0AC),
    nav: Color(0xFF101B1A),
    tray: Color(0xFF0A1211),
    acc: Color(0xFFFF9C70),
    onAcc: Color(0xFF2B1306),
    accSoft: Color(0xFF3A2418),
    onAccSoft: Color(0xFFFFB592),
    ok: Color(0xFF4CC98C),
    okSoft: Color(0xFF143826),
    onOkSoft: Color(0xFFA6EBC6),
    warn: Color(0xFFFF9C70),
    bad: Color(0xFFFF7D8A),
    badSoft: Color(0xFF3C1A1F),
    onBadSoft: Color(0xFFFFB8BF),
    cardBorder: Color(0xFF263835),
    cardShadow: [],
    fabShadow: [],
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
        primary: Color(0xFF8FC6E3),
        onPrimary: Color(0xFF0B2838),
        primaryContainer: Color(0xFF17323F),
        onPrimaryContainer: Color(0xFFCFE8F5),
        secondary: Color(0xFF8FC6E3),
        onSecondary: Color(0xFF0B2838),
        secondaryContainer: Color(0xFF17323F),
        onSecondaryContainer: Color(0xFFCFE8F5),
        tertiary: Color(0xFFFF9C70),
        onTertiary: Color(0xFF2B1306),
        tertiaryContainer: Color(0xFF3A2418),
        onTertiaryContainer: Color(0xFFFFC9AE),
        error: Color(0xFFFF7D8A),
        onError: Color(0xFF3C0A12),
        errorContainer: Color(0xFF3C1A1F),
        onErrorContainer: Color(0xFFFFB8BF),
        surface: Color(0xFF0C1514),
        onSurface: Color(0xFFE7F0EE),
        onSurfaceVariant: Color(0xFF9DB0AC),
        surfaceDim: Color(0xFF0C1514),
        surfaceBright: Color(0xFF243634),
        surfaceContainerLowest: Color(0xFF081010),
        surfaceContainerLow: Color(0xFF142120),
        surfaceContainer: Color(0xFF142120),
        surfaceContainerHigh: Color(0xFF1C2C2A),
        surfaceContainerHighest: Color(0xFF243634),
        outline: Color(0xFF6C7F7B),
        outlineVariant: Color(0xFF263835),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: Color(0xFFE7F0EE),
        onInverseSurface: Color(0xFF15201F),
        inversePrimary: Color(0xFF2F6F8F),
        surfaceTint: Colors.transparent,
      )
    : const ColorScheme(
        brightness: Brightness.light,
        primary: brandColor,
        onPrimary: Colors.white,
        primaryContainer: Color(0xFFD5EEEA),
        onPrimaryContainer: Color(0xFF064E4C),
        secondary: brandColor,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFD5EEEA),
        onSecondaryContainer: Color(0xFF064E4C),
        tertiary: apricot,
        onTertiary: Color(0xFF2B1306),
        tertiaryContainer: Color(0xFFFFE6DA),
        onTertiaryContainer: Color(0xFF8A3410),
        error: Color(0xFFC93A4B),
        onError: Colors.white,
        errorContainer: Color(0xFFFBE1E4),
        onErrorContainer: Color(0xFF9E2232),
        surface: Color(0xFFF5F4EF),
        onSurface: Color(0xFF15201F),
        onSurfaceVariant: Color(0xFF5B6664),
        surfaceDim: Color(0xFFE6E4DC),
        surfaceBright: Color(0xFFFFFFFF),
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFFFFFFF),
        surfaceContainer: Color(0xFFFAF9F5),
        surfaceContainerHigh: Color(0xFFEEEDE6),
        surfaceContainerHighest: Color(0xFFE6E4DC),
        outline: Color(0xFF8A9391),
        outlineVariant: Color(0xFFE3E1D8),
        shadow: Colors.black,
        scrim: Colors.black,
        inverseSurface: Color(0xFF15201F),
        onInverseSurface: Color(0xFFF5F4EF),
        inversePrimary: Color(0xFF8FD8CF),
        surfaceTint: Colors.transparent,
      );

/// Titelschrift (Bricolage Grotesque) für Überschriften, Zahlen und Wortmarke.
final String? _displayFamily = GoogleFonts.bricolageGrotesque().fontFamily;

TextStyle displayFont([TextStyle? s]) => (s ?? const TextStyle()).copyWith(fontFamily: _displayFamily);

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = _scheme(dark);
  final mc = dark ? MedzColors.dark : MedzColors.light;
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  // google_fonts lädt die Schriften beim ersten Zugriff; Figtree gilt für das ganze Theme.
  final body = base.textTheme.apply(
    fontFamily: GoogleFonts.figtree().fontFamily,
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  TextStyle? head(TextStyle? s, FontWeight w, [double ls = -0.3]) =>
      displayFont(s).copyWith(fontWeight: w, letterSpacing: ls);
  final text = body.copyWith(
    displayLarge: head(body.displayLarge, FontWeight.w800, -1),
    displayMedium: head(body.displayMedium, FontWeight.w800, -1),
    displaySmall: head(body.displaySmall, FontWeight.w800, -.8),
    headlineLarge: head(body.headlineLarge, FontWeight.w800, -.6),
    headlineMedium: head(body.headlineMedium, FontWeight.w800, -.5),
    headlineSmall: head(body.headlineSmall, FontWeight.w800, -.4),
    titleLarge: head(body.titleLarge, FontWeight.w700),
    titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    titleSmall: body.titleSmall?.copyWith(fontWeight: FontWeight.w700),
    labelLarge: body.labelLarge?.copyWith(fontWeight: FontWeight.w700),
  );
  final cardShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(28),
    side: dark ? BorderSide(color: mc.cardBorder) : BorderSide.none,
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
      titleTextStyle: displayFont(
        TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -.4, color: scheme.onSurface),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: mc.nav,
      indicatorColor: scheme.primaryContainer,
      indicatorShape: const StadiumBorder(),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? scheme.onPrimaryContainer : mc.muted),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      extendedTextStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: mc.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: mc.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide(color: mc.line),
      backgroundColor: mc.surface,
      selectedColor: scheme.primaryContainer,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        side: BorderSide(color: mc.line),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: const StadiumBorder(),
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(StadiumBorder()),
        side: WidgetStatePropertyAll(BorderSide(color: mc.line)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.primaryContainer : mc.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? scheme.onPrimaryContainer : mc.muted,
        ),
        textStyle: WidgetStatePropertyAll(text.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.transparent : mc.line,
      ),
    ),
    listTileTheme: ListTileThemeData(iconColor: mc.muted),
    dividerTheme: DividerThemeData(color: mc.line, space: 1, thickness: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: mc.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: mc.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: mc.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: displayFont(
        TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.3, color: scheme.onSurface),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: text.bodyMedium?.copyWith(color: scheme.onInverseSurface, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary, linearTrackColor: mc.surface2),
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
  Color get onColor => computeLuminance() > 0.55 ? const Color(0xFF15201F) : Colors.white;
}
