import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/theme_service.dart';

class AppTheme {
  static const Color primary = Color(0xFF10B981); // Emerald Green
  static const Color accentGold = Color(0xFFF59E0B); // Gold Accent
  static const Color error = Color(0xFFEF4444); // Alert Red

  // Dynamic colors adapting cleanly to Dark Mode and Light Mode
  static Color get background =>
      ThemeService.isCurrentlyLight ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);

  static Color get surface =>
      ThemeService.isCurrentlyLight ? const Color(0xFFFFFFFF) : const Color(0xFF1E293B);

  static Color get textPrimary =>
      ThemeService.isCurrentlyLight ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);

  static Color get textSecondary =>
      ThemeService.isCurrentlyLight ? const Color(0xFF475569) : const Color(0xFF94A3B8);

  static Color get subtleSurface =>
      ThemeService.isCurrentlyLight ? const Color(0xFFE2E8F0) : Colors.black26;

  static Color get dividerColor =>
      ThemeService.isCurrentlyLight ? const Color(0xFFE2E8F0) : Colors.white12;

  static ThemeData get darkTheme {
    const bg = Color(0xFF0F172A);
    const surf = Color(0xFF1E293B);
    const txt = Color(0xFFF8FAFC);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      primaryColor: primary,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: accentGold,
        surface: surf,
        error: error,
      ),
      textTheme: GoogleFonts.hindSiliguriTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: txt,
        displayColor: txt,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: txt),
      ),
    );
  }

  static ThemeData get lightTheme {
    const bg = Color(0xFFF1F5F9);
    const surf = Color(0xFFFFFFFF);
    const txt = Color(0xFF0F172A);

    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: bg,
      primaryColor: primary,
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accentGold,
        surface: surf,
        error: error,
      ),
      textTheme: GoogleFonts.hindSiliguriTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: txt,
        displayColor: txt,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: txt,
        elevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: txt),
      ),
    );
  }
}
