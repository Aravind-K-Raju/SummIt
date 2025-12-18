import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Glass Theme Palette
  static const Color glassCyan = Color(0xFF00C6FF); // Bright Cyan
  static const Color glassMuted = Color(0xFF5E6081); // Muted Blue/Grey
  static const Color glassDarkCyan = Color(0xFF007FA1); // Dark Cyan
  static const Color glassPale = Color(0xFF83FEFE); // Pale Cyan
  static const Color glassWhite = Color(0xFFFFFFFF); // White

  // Semantic mappings
  static const Color primaryColor = glassCyan;
  static const Color secondaryColor = glassPale;
  static const Color accentColor = glassDarkCyan;

  static const Color backgroundColor = Color(
    0xFF0F172A,
  ); // Deep Navy/Black for contrast
  static const Color surfaceColor = Color(
    0xFF1E293B,
  ); // Slightly lighter for base cards

  static const Color textPrimary = glassWhite;
  static const Color textSecondary = Color(0xFF94A3B8); // Light Slate

  static ThemeData get lightTheme {
    // We will use a dark base for the Glass Theme effectively,
    // even if called lightTheme for compatibility, or better yet, proper dark theme.
    // Let's standardise on a single 'glassTheme' or overrides.
    // For now, replacing the contents to be the Dark/Glass theme.

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundColor,
      primaryColor: primaryColor,

      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: secondaryColor,
        surface: surfaceColor,
        onPrimary: Colors.black, // Cyan text usually needs dark contrast
        onSurface: textPrimary,
      ),

      textTheme: GoogleFonts.outfitTextTheme(
        ThemeData.dark().textTheme,
      ).apply(bodyColor: textPrimary, displayColor: textPrimary),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.black, // Contrast on cyan
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          textStyle: GoogleFonts.outfit(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      cardTheme: CardThemeData(
        color: surfaceColor.withValues(alpha: 0.7), // Semi-transparent
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: glassCyan.withValues(alpha: 0.1), width: 1),
        ),
      ),
    );
  }

  // Also provide a dedicated getter if we want to be explicit
  static ThemeData get glassTheme => lightTheme;
}
