import 'package:flutter/material.dart';

class AppTheme {
  static const Color brandBlue = Color(0xFF173D62);
  static const Color brandBlueDark = Color(0xFF0E2A44);
  static const Color brandOrange = Color(0xFFF08A00);
  static const Color brandOrangeDark = Color(0xFFC26F00);

  static ThemeData _base(ColorScheme scheme) => ThemeData(
        colorScheme: scheme,
        useMaterial3: true,

        scaffoldBackgroundColor: Colors.transparent, 

        appBarTheme: AppBarTheme(
          elevation: 0,
          centerTitle: true,
          backgroundColor: Colors.transparent,
          foregroundColor: scheme.onSurface,
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: scheme.surface.withOpacity(0.80),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: scheme.outlineVariant, width: 1),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: scheme.outlineVariant.withOpacity(0.6), width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: scheme.primary, width: 1.4),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),

        // Cartes
      cardTheme: CardThemeData(
  color: scheme.surface,
  elevation: 6,
  margin: const EdgeInsets.all(12),
  shadowColor: scheme.shadow.withOpacity(0.18),
  surfaceTintColor: scheme.primary.withOpacity(0.06),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  clipBehavior: Clip.antiAlias,
),

        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            elevation: 2,
            backgroundColor: scheme.primary,
            foregroundColor: scheme.onPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: scheme.primary,
            side: BorderSide(color: scheme.primary.withOpacity(0.65), width: 1.2),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            elevation: 3,
            backgroundColor: scheme.surface,
            foregroundColor: scheme.primary,
            shadowColor: scheme.shadow.withOpacity(0.18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),

        listTileTheme: ListTileThemeData(
          iconColor: scheme.primary,
          textColor: scheme.onSurface,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        ),

        splashFactory: InkSparkle.splashFactory,
        splashColor: scheme.primary.withOpacity(0.08),
        highlightColor: scheme.primary.withOpacity(0.04),
      );

  static final ThemeData light = _base(const ColorScheme(
    brightness: Brightness.light,
    primary: brandBlue,           
    onPrimary: Colors.white,
    secondary: brandOrange,        
    onSecondary: Colors.white,
    error: Color(0xFFBA1A1A),
    onError: Colors.white,
    background: Color(0xFFF5F7FC),
    onBackground: Color(0xFF0C1B2A),
    surface: Colors.white,         
    onSurface: Color(0xFF1B263B),
    surfaceTint: brandBlue,
    shadow: Colors.black,
    outline: Color(0xFFBFC7D3),
    outlineVariant: Color(0xFFE2E6EE),
    tertiary: Color(0xFF3E8EED),
    onTertiary: Colors.white,
    scrim: Colors.black54,
    inverseSurface: Color(0xFF121A24),
    onInverseSurface: Colors.white,
    inversePrimary: brandOrangeDark,
  ));

  static final ThemeData dark = _base(const ColorScheme(
    brightness: Brightness.dark,
    primary: brandOrange,
    onPrimary: Colors.black,
    secondary: brandBlue,
    onSecondary: Colors.white,
    error: Color(0xFFFFB4AB),
    onError: Colors.black,
    background: Color(0xFF0B1320),
    onBackground: Colors.white,
    surface: Color(0xFF111927),
    onSurface: Colors.white,
    surfaceTint: brandOrange,
    shadow: Colors.black,
    outline: Color(0xFF2D3C52),
    outlineVariant: Color(0xFF182332),
    tertiary: Color(0xFF6BB2FF),
    onTertiary: Colors.black,
    scrim: Colors.black54,
    inverseSurface: Color(0xFFE6EBF4),
    onInverseSurface: Color(0xFF0D1320),
    inversePrimary: brandBlueDark,
  ));
}
