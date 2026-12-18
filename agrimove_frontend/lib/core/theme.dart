import 'package:flutter/material.dart';

class AppTheme {
  static const Color ink = Color(0xFF192820);
  static const Color mint = Color(0xFFC9E8D8);
  static const Color lavender = Color(0xFFE6DDF3);

  // ── Brand colours ──────────────────────────────────────────────────────────
  static const Color primary = Color(0xFF246B4D);
  static const Color primaryDark = Color(0xFF214C39);
  static const Color primaryLight = Color(0xFFE3F2E9);
  static const Color primaryMid = Color(0xFF22C55E);

  static const Color textPrimary = Color(0xFF192820);
  static const Color textSecondary = Color(0xFF53625A);
  static const Color textHint = Color(0xFF9CA3AF);

  static const Color surface = Color(0xFFFFFFFF);
  static const Color background = Color(0xFFF3F5F1);
  static const Color border = Color(0xFFDDE4DE);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF246B4D);

  // ── Role accent colours ────────────────────────────────────────────────────
  static const Color farmerColor = Color(0xFF246B4D);
  static const Color agentColor = Color(0xFF2563EB);
  static const Color driverColor = Color(0xFFF59E0B);
  static const Color adminColor = Color(0xFF7C3AED);

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: primary),
        fontFamily: 'Roboto',
        scaffoldBackgroundColor: background,
        appBarTheme: const AppBarTheme(
          backgroundColor: surface,
          foregroundColor: textPrimary,
          elevation: 0,
          centerTitle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF7F8F5),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: primary, width: 1.8),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: error),
          ),
          hintStyle: const TextStyle(color: textHint, fontSize: 14),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor: primaryLight,
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w600, color: ink),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: ink,
            side: const BorderSide(color: border),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: ink,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle:
                const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      );
}
