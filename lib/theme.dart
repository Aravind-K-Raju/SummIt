import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Deep Violet / Amethyst Palette - High Contrast & Depth
  static const Color deepNavy = Color(
    0xFF0A0518,
  ); // Almost black violet for depth
  static const Color deepPurple = Color(0xFF24153D); // Rich deep purple

  // Neon Accents
  static const Color accentCyan = Color(
    0xFF40C4FF,
  ); // Ice Blue (High visibility, thematic)
  static const Color accentBlue = Color(0xFF651FFF); // Deep Electric Purple
  static const Color accentPink = Color(
    0xFFE040FB,
  ); // Neon Pink accent for gradients

  // Glass System
  static final Color glassBorder = Colors.white.withValues(
    alpha: 0.15,
  ); // Crisp subtle white border
  static final Color glassBorderActive = accentCyan.withValues(
    alpha: 0.5,
  ); // Glowing active border
  static final Color glassBackground = const Color(
    0xFF05020A,
  ).withValues(alpha: 0.6); // DARK glass for contrast

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFE1BEE7); // Soft pale purple text

  // Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF120B29), Color(0xFF2D1B4E)],
  );

  static const LinearGradient subtleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x991A103C), // Transparent Dark Violet
      Color(0x66120B29), // More transparent
    ],
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor:
          Colors.transparent, // Important for GradientScaffold
      primaryColor: accentCyan,
      colorScheme: const ColorScheme.dark(
        primary: accentCyan,
        secondary: accentBlue,
        surface: Colors.transparent, // Glass containers handle surface
        onSurface: textPrimary,
      ),
      textTheme: GoogleFonts.outfitTextTheme(
        ThemeData.dark().textTheme,
      ).apply(bodyColor: textPrimary, displayColor: textPrimary),

      iconTheme: const IconThemeData(color: textPrimary),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
