import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Official Huzentra Technologies brand palette and Material 3 theme.
class HuzentraColors {
  HuzentraColors._();

  static const Color midnightNavy = Color(0xFF0B1F4D);
  static const Color royalBlue = Color(0xFF114DCE);
  static const Color horizonBlue = Color(0xFF1E88FF);
  static const Color aquaTeal = Color(0xFF18C6C8);
  static const Color brightCyan = Color(0xFF35D7E7);
  static const Color softIce = Color(0xFFF5F8FC);
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color mutedText = Color(0xFF4F6080);
  static const Color borderSubtle = Color(0xFFDCE6F4);
}

class HuzentraTheme {
  HuzentraTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: HuzentraColors.royalBlue,
      onPrimary: Colors.white,
      secondary: HuzentraColors.aquaTeal,
      onSecondary: HuzentraColors.midnightNavy,
      surface: HuzentraColors.surfaceWhite,
      onSurface: HuzentraColors.midnightNavy,
      error: Color(0xFFD93025),
      onError: Colors.white,
      outline: HuzentraColors.borderSubtle,
    );

    final baseText = GoogleFonts.manropeTextTheme();
    final headingStyle = GoogleFonts.sora(color: HuzentraColors.midnightNavy);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: HuzentraColors.softIce,
      textTheme: baseText.copyWith(
        headlineMedium: headingStyle.copyWith(fontWeight: FontWeight.w700),
        titleLarge: headingStyle.copyWith(fontWeight: FontWeight.w700),
        titleMedium: headingStyle.copyWith(fontWeight: FontWeight.w600),
        bodyLarge: baseText.bodyLarge?.copyWith(color: HuzentraColors.midnightNavy),
        bodyMedium: baseText.bodyMedium?.copyWith(color: HuzentraColors.mutedText),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: HuzentraColors.surfaceWhite,
        foregroundColor: HuzentraColors.midnightNavy,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: false,
        titleTextStyle: GoogleFonts.sora(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: HuzentraColors.midnightNavy,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: HuzentraColors.royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: HuzentraColors.midnightNavy,
        contentTextStyle: GoogleFonts.manrope(color: Colors.white, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dividerTheme: const DividerThemeData(
        color: HuzentraColors.borderSubtle,
        thickness: 1,
      ),
    );
  }
}