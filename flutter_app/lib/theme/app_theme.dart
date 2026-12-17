import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Sunny Moroccan Tabletop — vibrant Mediterranean sky blues, warm sunlit
/// oasis emerald felt, carved sandstone/brass rims, and tactile 3D surfaces.
class AppColors {
  // Sunny Mediterranean / Atlantic Sky Backdrop
  static const skyTop = Color(0xFF1D8EF8);
  static const skyMid = Color(0xFF4CC4FF);
  static const skyBottom = Color(0xFF8BE8F5);
  static const skyHorizon = Color(0xFFD2F7FA);
  static const sunGlow = Color(0xFFFFF1B8);

  // Light Riad Parchment Surfaces (Chunky Cards & Modals)
  static const bgCream = Color(0xFFFFF9EE);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceSoft = Color(0xFFF6ECD7);
  static const border = Color(0xFFE7D7B7);
  static const borderDepth = Color(0xFFD2BC93);

  // High-Contrast Ink
  static const ink = Color(0xFF172235);
  static const inkSoft = Color(0xFF4B5B73);
  static const inkMuted = Color(0xFF7B8BA3);

  // Brand Moroccan Emerald & Oasis Green
  static const emerald = Color(0xFF168E56);
  static const emeraldLight = Color(0xFF28C375);
  static const emeraldDepth = Color(0xFF0E623A);
  static const emeraldSoft = Color(0xFFE3FAEE);

  // Moroccan Brass, Sun Gold & Amber Beacon
  static const gold = Color(0xFFE09518);
  static const goldBright = Color(0xFFFFD34E);
  static const goldDepth = Color(0xFFAE6907);
  static const goldSoft = Color(0xFFFFF4D4);
  static const amberGlow = Color(0xFFFFB703);

  // Majorelle / Chefchaouen Cobalt & Fez Turquoise
  static const azure = Color(0xFF1E78F0);
  static const azureLight = Color(0xFF4CA4FF);
  static const azureDepth = Color(0xFF124FA8);
  static const azureSoft = Color(0xFFE5F2FF);
  static const zelligeCobalt = Color(0xFF194EC2);
  static const zelligeCobaltDeep = Color(0xFF0D2D7A);
  static const zelligeTeal = Color(0xFF13B8B5);
  static const terracotta = Color(0xFFE15B3E);

  // Semantic Feedback
  static const danger = Color(0xFFE53935);
  static const dangerDepth = Color(0xFFA61E1B);
  static const success = Color(0xFF16A34A);

  // Floating Circular Tabletop Felt & Carved Sandstone/Cedar Rim
  static const feltCenter = Color(0xFF34CF7B);
  static const feltMid = Color(0xFF1FA85F);
  static const feltEdge = Color(0xFF127A46);
  static const feltHud = Color(0xFF104F36);

  static const rimHighlight = Color(0xFFFFF3D4);
  static const rimTop = Color(0xFFE8B96E);
  static const rimMid = Color(0xFFC8873A);
  static const rimDepth = Color(0xFF8A4F1C);
  static const rimShadow = Color(0xFF0C4866);
}

class AppRadii {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;
}

class AppShadows {
  static List<BoxShadow> softLift({Color? color, double blur = 16, double y = 6}) => [
        BoxShadow(
          color: (color ?? const Color(0xFF0D3D5E)).withValues(alpha: 0.22),
          blurRadius: blur,
          offset: Offset(0, y),
        ),
      ];

  static List<BoxShadow> cardShadow({bool lifted = false}) => [
        BoxShadow(
          color: const Color(0xFF0A2E20).withValues(alpha: lifted ? 0.38 : 0.28),
          blurRadius: lifted ? 18 : 9,
          offset: Offset(0, lifted ? 10 : 4),
        ),
      ];

  static List<BoxShadow> turnGlow([Color color = AppColors.goldBright]) => [
        BoxShadow(
          color: color.withValues(alpha: 0.72),
          blurRadius: 18,
          spreadRadius: 2,
        ),
        BoxShadow(
          color: AppColors.amberGlow.withValues(alpha: 0.42),
          blurRadius: 28,
          spreadRadius: 1,
        ),
      ];
}

class AppGradients {
  static const LinearGradient sunnySky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.48, 0.85, 1.0],
    colors: [
      AppColors.skyTop,
      AppColors.skyMid,
      AppColors.skyBottom,
      AppColors.skyHorizon,
    ],
  );

  static const RadialGradient oasisFelt = RadialGradient(
    center: Alignment(0.0, -0.12),
    radius: 0.88,
    stops: [0.0, 0.58, 1.0],
    colors: [
      AppColors.feltCenter,
      AppColors.feltMid,
      AppColors.feltEdge,
    ],
  );

  static const LinearGradient brassRim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.35, 0.78, 1.0],
    colors: [
      AppColors.rimHighlight,
      AppColors.rimTop,
      AppColors.rimMid,
      AppColors.rimDepth,
    ],
  );

  static const LinearGradient goldPill = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFE57F), AppColors.goldBright, AppColors.gold],
  );
}

class AppTheme {
  static ThemeData build() {
    final baseText = GoogleFonts.cairoTextTheme();
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.skyMid,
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
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.emerald,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.ink,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.borderDepth, width: 1.6),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.md),
          ),
          textStyle: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w800),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgCream,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.border, width: 1.6),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.border, width: 1.6),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: const BorderSide(color: AppColors.emerald, width: 2.0),
        ),
      ),
    );
  }
}
