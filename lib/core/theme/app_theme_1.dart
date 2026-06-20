import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  // Returns appropriate text theme based on language
  static TextTheme _getTextTheme(bool isArabic, Color textColor) {
    // Both languages use Readex Pro for the modern web look
    return GoogleFonts.readexProTextTheme().apply(
      bodyColor: textColor,
      displayColor: textColor,
    );
  }

  static ThemeData getDarkTheme(bool isArabic) {
    final textTheme = _getTextTheme(isArabic, AppColors.darkText);
    
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      primaryColor: AppColors.darkAccent,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.darkAccent,
        secondary: AppColors.darkAccent2,
        surface: AppColors.darkBg2,
        error: AppColors.red,
        onPrimary: Colors.black,
        onSurface: AppColors.darkText,
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: AppColors.darkAccent.withValues(alpha: 0.1)),
        ),
      ),
      textTheme: textTheme,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.darkAccent, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.darkText2, fontSize: 11, fontWeight: FontWeight.bold),
        hintStyle: const TextStyle(color: AppColors.darkText3),
      ),
    );
  }

  static ThemeData getLightTheme(bool isArabic) {
    final textTheme = _getTextTheme(isArabic, AppColors.lightText);
    
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      primaryColor: AppColors.lightAccent,
      colorScheme: const ColorScheme.light(
        primary: AppColors.lightAccent,
        secondary: AppColors.lightAccentD,
        surface: AppColors.lightBg2,
        error: AppColors.red,
        onPrimary: Colors.white,
        onSurface: AppColors.lightText,
      ),
      cardTheme: CardThemeData(
        color: AppColors.lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0x24A07828)), // border: rgba(160,120,40,0.14)
        ),
      ),
      textTheme: textTheme,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0x24000000)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0x24000000)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.lightAccent, width: 2),
        ),
        labelStyle: const TextStyle(color: AppColors.lightText2, fontSize: 11, fontWeight: FontWeight.bold),
        hintStyle: const TextStyle(color: AppColors.lightText3),
      ),
    );
  }
}
