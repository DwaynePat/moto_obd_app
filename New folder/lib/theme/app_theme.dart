import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryBg    = Color(0xFF0A0E1A);
  static const Color surfaceDark  = Color(0xFF111827);
  static const Color cardBg       = Color(0xFF1A2235);
  static const Color cardBorder   = Color(0xFF243046);
  static const Color accentOrange = Color(0xFFFF6B1A);
  static const Color accentBlue   = Color(0xFF00A8FF);
  static const Color accentGreen  = Color(0xFF00E5A0);
  static const Color accentRed    = Color(0xFFFF3B5C);
  static const Color accentYellow = Color(0xFFFFCC00);
  static const Color textPrimary  = Color(0xFFEFF2FA);
  static const Color textSecondary= Color(0xFF8A9BBF);
  static const Color textMuted    = Color(0xFF4A5878);

  static const Color criticalColor = Color(0xFFFF3B5C);
  static const Color moderateColor = Color(0xFFFFCC00);
  static const Color minorColor    = Color(0xFF00E5A0);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: primaryBg,
      colorScheme: const ColorScheme.dark(
        primary: accentOrange,
        secondary: accentBlue,
        surface: surfaceDark,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryBg,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceDark,
        indicatorColor: Color(0x26FF6B1A),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: accentOrange, fontSize: 11, fontWeight: FontWeight.w600);
          }
          return const TextStyle(
            color: textSecondary, fontSize: 11, fontWeight: FontWeight.w400);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: accentOrange, size: 24);
          }
          return const IconThemeData(color: textSecondary, size: 22);
        }),
      ),
      cardTheme: CardThemeData(
        color: cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: cardBorder, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(color: cardBorder, thickness: 1),
    );
  }
}
