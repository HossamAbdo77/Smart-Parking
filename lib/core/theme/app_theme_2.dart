  import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors_1.dart';

final themeModeProvider = StateProvider<ThemeMode>((_) => ThemeMode.dark);

class AppTheme {
  AppTheme._();

  static ThemeData get dark => _buildDark();
  static ThemeData get light => _buildLight();

  static ThemeData _buildDark() {
    final colorScheme = ColorScheme.dark(
      primary: AppColors1.accentGold,
      secondary: AppColors1.accentGoldHover,
      surface: AppColors1.bgCard,
      error: AppColors1.error,
    );
    return _themeData(colorScheme, AppColors1.bgPrimary, AppColors1.bgCard, isDark: true);
  }

  static ThemeData _buildLight() {
    final colorScheme = ColorScheme.light(
      primary: AppColors1.accentGold,
      secondary: AppColors1.accentGoldHover,
      surface: AppColors1.lightSurface,
      error: AppColors1.error,
    );
    return _themeData(colorScheme, AppColors1.lightBackground, AppColors1.lightBgCard, isDark: false);
  }

  static ThemeData _themeData(ColorScheme colorScheme, Color bg, Color cardBg, {required bool isDark}) {
    final textColor = isDark ? AppColors1.textPrimary : AppColors1.lightText;
    final textSecondary = isDark ? AppColors1.textSecondary : AppColors1.lightTextSecondary;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      brightness: isDark ? Brightness.dark : Brightness.light,

      textTheme: GoogleFonts.dmSansTextTheme().copyWith(
        displayLarge: GoogleFonts.fraunces(
          fontSize: 36, fontWeight: FontWeight.w700, color: textColor,
        ),
        displayMedium: GoogleFonts.fraunces(
          fontSize: 28, fontWeight: FontWeight.w600, color: textColor,
        ),
        headlineMedium: GoogleFonts.fraunces(
          fontSize: 22, fontWeight: FontWeight.w600, color: textColor,
        ),
        titleLarge: GoogleFonts.fraunces(
          fontSize: 20, fontWeight: FontWeight.w500, color: textColor,
        ),
        titleMedium: GoogleFonts.dmSans(
          fontSize: 16, fontWeight: FontWeight.w600, color: textColor,
        ),
        titleSmall: GoogleFonts.dmSans(
          fontSize: 14, fontWeight: FontWeight.w600, color: textColor,
        ),
        bodyLarge: GoogleFonts.dmSans(
          fontSize: 16, fontWeight: FontWeight.w400, color: textColor,
        ),
        bodyMedium: GoogleFonts.dmSans(
          fontSize: 14, fontWeight: FontWeight.w400, color: textSecondary,
        ),
        bodySmall: GoogleFonts.dmSans(
          fontSize: 12, fontWeight: FontWeight.w400, color: textSecondary,
        ),
        labelLarge: GoogleFonts.dmSans(
          fontSize: 15, fontWeight: FontWeight.w600, color: textColor,
        ),
        labelMedium: GoogleFonts.jetBrainsMono(
          fontSize: 13, fontWeight: FontWeight.w400, color: textSecondary,
        ),
        labelSmall: GoogleFonts.dmSans(
          fontSize: 11, fontWeight: FontWeight.w600, color: textSecondary,
        ),
      ),

      cardTheme: CardThemeData(
        color: cardBg,
        elevation: isDark ? 18 : 8,
        shadowColor: isDark ? AppColors1.accentGold.withValues(alpha: 0.08) : Colors.black26,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.fraunces(
          fontSize: 20, fontWeight: FontWeight.w600, color: textColor,
        ),
        iconTheme: IconThemeData(color: textColor),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors1.bgCard : AppColors1.lightBgCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppColors1.accentGold, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors1.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors1.error, width: 1.4),
        ),
        labelStyle: TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: TextStyle(color: textSecondary.withValues(alpha: 0.6), fontSize: 14),
        prefixIconColor: textSecondary,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors1.accentGold,
          foregroundColor: isDark ? AppColors1.bgPrimary : Colors.white,
          disabledBackgroundColor: AppColors1.accentGold.withValues(alpha: 0.35),
          disabledForegroundColor: (isDark ? AppColors1.bgPrimary : Colors.white).withValues(alpha: 0.5),
          minimumSize: const Size(double.infinity, 54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 2,
          shadowColor: AppColors1.accentGold.withValues(alpha: 0.3),
          textStyle: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(AppColors1.accentGold),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) {
              return AppColors1.accentGold.withValues(alpha: 0.12);
            }
            return null;
          }),
          side: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return BorderSide(color: AppColors1.accentGold.withValues(alpha: 0.3), width: 1.4);
            }
            return BorderSide(color: AppColors1.accentGold, width: 1.4);
          }),
          minimumSize: const WidgetStatePropertyAll(Size(double.infinity, 54)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          textStyle: WidgetStatePropertyAll(GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w600)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 24)),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors1.accentGold,
          disabledForegroundColor: AppColors1.accentGold.withValues(alpha: 0.35),
          textStyle: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors1.accentGold,
        foregroundColor: isDark ? AppColors1.bgPrimary : Colors.white,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: isDark ? AppColors1.bgCard : AppColors1.lightBgCard,
        selectedColor: AppColors1.accentGold.withValues(alpha: 0.2),
        labelStyle: TextStyle(color: textColor, fontSize: 13),
        side: BorderSide(color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.12)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),

      dividerTheme: DividerThemeData(
        color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08),
        thickness: 1,
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? AppColors1.bgCard : AppColors1.lightBgCard,
        contentTextStyle: TextStyle(color: textColor, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        behavior: SnackBarBehavior.floating,
      ),

      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        selectedItemColor: AppColors1.accentGold,
        unselectedItemColor: textSecondary,
        type: BottomNavigationBarType.fixed,
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors1.bgSecondary.withValues(alpha: 0.95) : AppColors1.lightBgCard,
        indicatorColor: AppColors1.accentGold.withValues(alpha: 0.15),
        labelTextStyle: WidgetStatePropertyAll(
          GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        iconTheme: WidgetStatePropertyAll(IconThemeData(color: textSecondary)),
      ),
    );
  }
}
