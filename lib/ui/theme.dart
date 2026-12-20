import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const appVersion = 'v0.2.1';
const seedColor = Color(0xFF6750F5);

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

/// Deckelfarben der Pillenbox (Mo–So), wie bei echten Wochenboxen.
const dayLidColors = <Color>[
  Color(0xFFFF6B6B),
  Color(0xFFFFA94D),
  Color(0xFFFFD43B),
  Color(0xFF69DB7C),
  Color(0xFF4DABF7),
  Color(0xFF9775FA),
  Color(0xFFF783AC),
];

const okColor = Color(0xFF12B76A);
const warnColor = Color(0xFFF79009);
const badColor = Color(0xFFE5484D);

ThemeData buildTheme(Brightness b) {
  final scheme = ColorScheme.fromSeed(seedColor: seedColor, brightness: b);
  final dark = b == Brightness.dark;
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: b);
  // google_fonts lädt die Schrift beim ersten Zugriff; die Familie gilt dann für das ganze Theme.
  final text = base.textTheme.apply(fontFamily: GoogleFonts.plusJakartaSans().fontFamily);
  final bg = dark ? const Color(0xFF0F0E17) : const Color(0xFFF5F4FA);
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineMedium: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF1B1A26) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      margin: EdgeInsets.zero,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: scheme.onSurface),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF16151F) : Colors.white,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(text.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B1A26) : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? const Color(0xFF16151F) : Colors.white,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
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
  Color get onColor => computeLuminance() > 0.55 ? const Color(0xFF1F1D2B) : Colors.white;
}
