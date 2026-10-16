import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFFC96A1B);
  static const Color secondaryColor = Color(0xFF406B64);
  static const Color tertiaryColor = Color(0xFF8D5B2A);
  static const Color vratAccent = Color(0xFF7E57C2);
  static const Color backgroundLight = Color(0xFFFCF7F0);
  static const Color backgroundDark = Color(0xFF141615);
  static const Color surfaceLight = Color(0xFFFFFCF8);
  static const Color surfaceDark = Color(0xFF1C201E);
  static const Color surfaceContainerLight = Color(0xFFF4EADF);
  static const Color surfaceContainerDark = Color(0xFF232826);
  static const Color outlineLight = Color(0xFFD9CCBD);
  static const Color outlineDark = Color(0xFF4A544F);
  static const Color textLight = Color(0xFF1F2321);
  static const Color textDark = Color(0xFFF2F3EF);

  static TextTheme _textTheme(Brightness brightness) {
    final base = brightness == Brightness.dark
        ? ThemeData.dark(useMaterial3: true).textTheme
        : ThemeData.light(useMaterial3: true).textTheme;
    final textColor = brightness == Brightness.dark ? textDark : textLight;
    final mutedColor = brightness == Brightness.dark
        ? const Color(0xFFCDD4D0)
        : const Color(0xFF53605B);

    final jakartaTheme = base.copyWith(
      displayLarge: GoogleFonts.plusJakartaSans(textStyle: base.displayLarge),
      displayMedium: GoogleFonts.plusJakartaSans(textStyle: base.displayMedium),
      displaySmall: GoogleFonts.plusJakartaSans(textStyle: base.displaySmall),
      headlineLarge: GoogleFonts.plusJakartaSans(textStyle: base.headlineLarge),
      headlineMedium:
          GoogleFonts.plusJakartaSans(textStyle: base.headlineMedium),
      headlineSmall: GoogleFonts.plusJakartaSans(textStyle: base.headlineSmall),
      titleLarge: GoogleFonts.plusJakartaSans(textStyle: base.titleLarge),
      titleMedium: GoogleFonts.plusJakartaSans(textStyle: base.titleMedium),
      titleSmall: GoogleFonts.plusJakartaSans(textStyle: base.titleSmall),
      bodyLarge: GoogleFonts.plusJakartaSans(textStyle: base.bodyLarge),
      bodyMedium: GoogleFonts.plusJakartaSans(textStyle: base.bodyMedium),
      bodySmall: GoogleFonts.plusJakartaSans(textStyle: base.bodySmall),
      labelLarge: GoogleFonts.plusJakartaSans(textStyle: base.labelLarge),
      labelMedium: GoogleFonts.plusJakartaSans(textStyle: base.labelMedium),
      labelSmall: GoogleFonts.plusJakartaSans(textStyle: base.labelSmall),
    );

    return jakartaTheme.copyWith(
      displayLarge: GoogleFonts.dmSerifDisplay(
        color: textColor,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.6,
      ),
      displayMedium: GoogleFonts.dmSerifDisplay(
        color: textColor,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.4,
      ),
      headlineSmall: GoogleFonts.dmSerifDisplay(
        color: textColor,
        fontWeight: FontWeight.w400,
      ),
      titleLarge: GoogleFonts.plusJakartaSans(
        color: textColor,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        color: textColor,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: GoogleFonts.plusJakartaSans(
        color: textColor,
        fontWeight: FontWeight.w500,
        height: 1.35,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        color: textColor,
        fontWeight: FontWeight.w500,
        height: 1.35,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        color: mutedColor,
        fontWeight: FontWeight.w500,
        height: 1.3,
      ),
      labelLarge: GoogleFonts.plusJakartaSans(
        color: textColor,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  static ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primaryColor,
      onPrimary: Colors.white,
      primaryContainer:
          isDark ? const Color(0xFF5B3413) : const Color(0xFFFFD7B8),
      onPrimaryContainer:
          isDark ? const Color(0xFFFFE9D8) : const Color(0xFF3A1D00),
      secondary: secondaryColor,
      onSecondary: Colors.white,
      secondaryContainer:
          isDark ? const Color(0xFF294640) : const Color(0xFFD2E8E1),
      onSecondaryContainer:
          isDark ? const Color(0xFFE2F4EE) : const Color(0xFF0E2A25),
      tertiary: tertiaryColor,
      onTertiary: Colors.white,
      tertiaryContainer:
          isDark ? const Color(0xFF5A3A1B) : const Color(0xFFFFDDBF),
      onTertiaryContainer:
          isDark ? const Color(0xFFFFEBD9) : const Color(0xFF351B03),
      error: const Color(0xFFBA1A1A),
      onError: Colors.white,
      errorContainer:
          isDark ? const Color(0xFF93000A) : const Color(0xFFFFDAD6),
      onErrorContainer:
          isDark ? const Color(0xFFFFDAD6) : const Color(0xFF410002),
      surface: isDark ? surfaceDark : surfaceLight,
      onSurface: isDark ? textDark : textLight,
      surfaceContainerLowest:
          isDark ? const Color(0xFF111412) : const Color(0xFFFFFFFF),
      surfaceContainerLow:
          isDark ? const Color(0xFF1A1E1B) : const Color(0xFFFCF4EB),
      surfaceContainer: isDark ? surfaceContainerDark : surfaceContainerLight,
      surfaceContainerHigh:
          isDark ? const Color(0xFF2C322F) : const Color(0xFFF0E3D5),
      surfaceContainerHighest:
          isDark ? const Color(0xFF353B38) : const Color(0xFFE8D8C8),
      onSurfaceVariant:
          isDark ? const Color(0xFFC1CBC5) : const Color(0xFF4B635A),
      outline: isDark ? outlineDark : outlineLight,
      outlineVariant:
          isDark ? const Color(0xFF313936) : const Color(0xFFE8DCCF),
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface:
          isDark ? const Color(0xFFE8EEE9) : const Color(0xFF2D312F),
      onInverseSurface:
          isDark ? const Color(0xFF1B1D1C) : const Color(0xFFF0F4F1),
      inversePrimary:
          isDark ? const Color(0xFFFFB77B) : const Color(0xFF8F4700),
      surfaceTint: primaryColor,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: _textTheme(brightness),
      scaffoldBackgroundColor: isDark ? backgroundDark : backgroundLight,
      canvasColor: isDark ? backgroundDark : backgroundLight,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: _textTheme(brightness).headlineSmall?.copyWith(
              color: scheme.primary,
            ),
        iconTheme: IconThemeData(color: scheme.primary),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            size: 24,
          );
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        modalBackgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.primaryContainer;
            }
            return scheme.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.onPrimaryContainer;
            }
            return scheme.onSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant),
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ),
      dividerColor: scheme.outlineVariant,
      splashFactory: InkSparkle.splashFactory,
    );
  }

  static ThemeData get lightTheme => _theme(Brightness.light);

  static ThemeData get darkTheme => _theme(Brightness.dark);
}
