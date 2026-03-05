import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'constants.dart';

ThemeData buildDarkTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: kPrimaryColor,
      onPrimary: kBackgroundDark, // dark text on white button
      primaryContainer: kCardDark,
      onPrimaryContainer: kTextPrimary,
      secondary: kTextMuted,
      onSecondary: kBackgroundDark,
      secondaryContainer: kCardDark,
      onSecondaryContainer: kTextPrimary,
      tertiary: kTextMuted,
      onTertiary: kBackgroundDark,
      tertiaryContainer: kCardDark,
      onTertiaryContainer: kTextPrimary,
      error: kErrorColor,
      onError: Colors.white,
      errorContainer: Color(0xFF4D0000),
      onErrorContainer: kErrorColor,
      surface: kCardDark,
      onSurface: kTextPrimary,
      surfaceContainerHighest: kCardDark,
      onSurfaceVariant: kTextMuted,
      outline: kBorderDark,
      outlineVariant: kBorderDark,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: kTextPrimary,
      onInverseSurface: kBackgroundDark,
      inversePrimary: kBackgroundDark,
    ),
    scaffoldBackgroundColor: kBackgroundDark,
    textTheme: GoogleFonts.interTextTheme(base.textTheme).copyWith(
      displayLarge: GoogleFonts.inter(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        color: kTextPrimary,
      ),
      displayMedium: GoogleFonts.inter(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: kTextPrimary,
      ),
      headlineLarge: GoogleFonts.inter(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: kTextPrimary,
      ),
      headlineMedium: GoogleFonts.inter(
        fontSize: 20,
        fontWeight: FontWeight.w600,
        color: kTextPrimary,
      ),
      titleLarge: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: kTextPrimary,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: kTextPrimary,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 16,
        color: kTextPrimary,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        color: kTextMuted,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        color: kTextMuted,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: kBackgroundDark,
      foregroundColor: kTextPrimary,
      elevation: 0,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: kTextPrimary,
      ),
    ),
    cardTheme: CardThemeData(
      color: kCardDark,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kBorderDark),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kCardDark,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kBorderDark),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kBorderDark),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kTextPrimary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: kErrorColor),
      ),
      labelStyle: GoogleFonts.inter(
        color: kTextMuted,
        fontSize: 14,
      ),
      hintStyle: GoogleFonts.inter(
        color: kTextMuted,
        fontSize: 14,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    // White pill button — matches web "Log In" CTA
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kPrimaryColor,
        foregroundColor: kBackgroundDark,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100)), // pill
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kTextPrimary,
        minimumSize: const Size(double.infinity, 52),
        side: const BorderSide(color: kBorderDark),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100)), // pill
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kTextPrimary,
        textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: kCardDark,
      selectedColor: kBorderDark,
      labelStyle: GoogleFonts.inter(fontSize: 13, color: kTextPrimary),
      side: const BorderSide(color: kBorderDark),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: kCardDark,
      selectedItemColor: kTextPrimary,
      unselectedItemColor: Color(0xFF6B7280),
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kCardDark,
      indicatorColor: kBorderDark,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: kTextPrimary);
        }
        return const IconThemeData(color: Color(0xFF6B7280));
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: kTextPrimary,
          );
        }
        return GoogleFonts.inter(
          fontSize: 12,
          color: const Color(0xFF6B7280),
        );
      }),
    ),
    dividerTheme: const DividerThemeData(
      color: kBorderDark,
      thickness: 1,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: kCardDark,
      contentTextStyle: GoogleFonts.inter(color: kTextPrimary, fontSize: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: kTextPrimary,
    ),
  );
}

ThemeData buildLightTheme() {
  final base = ThemeData(useMaterial3: true);
  return base.copyWith(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF1A1A1A),
      primary: const Color(0xFF1A1A1A),
    ),
    textTheme: GoogleFonts.interTextTheme(base.textTheme),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1A1A1A),
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
        textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600),
        elevation: 0,
      ),
    ),
  );
}
