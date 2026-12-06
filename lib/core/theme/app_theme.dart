import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  const AppTheme._();

  static const Color primaryNavy = Color(0xFF0A2540);
  static const Color deepBlueGradStart = Color(0xFF0B192C);
  static const Color deepBlueGradEnd = Color(0xFF1E3E62);
  static const Color accentBlue = Color(0xFF2563EB);
  static const Color accentGreen = Color(0xFF10B981);

  static ThemeData get light => lightFor('en');
  static ThemeData lightFor(String languageCode) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primaryNavy,
      primary: primaryNavy,
      secondary: accentBlue,
      tertiary: accentGreen,
      brightness: Brightness.light,
    );
    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF4F6F9),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: languageCode == 'fa'
              ? GoogleFonts.vazirmatn(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                )
              : const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primaryNavy, width: 1.5),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.04)),
        ),
      ),
    );
    return languageCode == 'fa'
        ? baseTheme.copyWith(textTheme: GoogleFonts.vazirmatnTextTheme(baseTheme.textTheme))
        : baseTheme;
  }

  static ThemeData get dark => darkFor('en');
  static ThemeData darkFor(String languageCode) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF38BDF8),
      primary: const Color(0xFF38BDF8),
      secondary: const Color(0xFF60A5FA),
      tertiary: const Color(0xFF34D399),
      brightness: Brightness.dark,
    );
    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0B132B),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          textStyle: languageCode == 'fa'
              ? GoogleFonts.vazirmatn(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                )
              : const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF152238),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.3)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.3)),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF152238),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
    );
    return languageCode == 'fa'
        ? baseTheme.copyWith(textTheme: GoogleFonts.vazirmatnTextTheme(baseTheme.textTheme))
        : baseTheme;
  }
}
