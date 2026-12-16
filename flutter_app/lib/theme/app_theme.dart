import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Warm Riad Minimalism — clean sunlit cream home + deep Moroccan emerald game table
class AppColors {
  // Home / Light surfaces
  static const bgCream = Color(0xFFF6F4EE);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFEEEAE0);
  static const border = Color(0xFFE5DFD3);

  // Ink
  static const ink = Color(0xFF161A18);
  static const inkSoft = Color(0xFF5D6460);
  static const inkMuted = Color(0xFF8C928E);

  // Brand Moroccan Accents
  static const emerald = Color(0xFF114B3A);
  static const emeraldLight = Color(0xFF1B6B53);
  static const emeraldSoft = Color(0xFFE6F0EC);

  static const gold = Color(0xFFC88A32);
  static const goldBright = Color(0xFFE8B45A);
  static const goldSoft = Color(0xFFFBF3E4);

  static const azure = Color(0xFF2563EB);
  static const azureSoft = Color(0xFFEBF2FE);

  static const danger = Color(0xFFDC2626);
  static const success = Color(0xFF16A34A);

  // Game Table Felt (calm, high-contrast for crisp white Spanish cards)
  static const feltCenter = Color(0xFF124D3A);
  static const feltEdge = Color(0xFF07251C);
  static const feltHud = Color(0xFF0A2E23);
}

class AppTheme {
  static ThemeData build() {
    final baseText = GoogleFonts.cairoTextTheme();
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.bgCream,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.emerald,
        primary: AppColors.emerald,
        secondary: AppColors.gold,
        surface: AppColors.surface,
      ),
      textTheme: baseText.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: AppColors.ink,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.emerald,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.border, width: 1.3),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgCream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.emerald, width: 1.6),
        ),
      ),
    );
  }
}
