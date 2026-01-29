import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Aurora Glass Palette
  static const Color deepNavy = Color(0xFF0F172A); // Base background
  static const Color deepPurple = Color(0xFF1E1B4B); // Gradient end
  static const Color accentCyan = Color(0xFF00E5FF); // Bright Cyan
  static const Color accentBlue = Color(0xFF2979FF); // Bright Blue
  static const Color glassBorder = Color(0x33FFFFFF); // 20% White
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8); // Slate 400

  // Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF020024), // Very dark blue/black
      Color(0xFF090979), // Deep rich blue
      Color(
        0xFF00D4FF,
      ), // Cyan hint at the far corner (optional, maybe too bright for full screen)
    ],
    stops: [0.0, 0.6, 1.0],
  );

  static const LinearGradient subtleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A1F38), Color(0xFF101426)],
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
