import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Text styles. Outfit for headings, Plus Jakarta Sans for everything else,
/// matching the website.
abstract final class AppText {
  /// Turned off in tests, where fonts cannot be fetched.
  static bool useBrandFonts = true;

  static TextStyle display(double size, {Color? color, FontWeight? weight}) {
    final base = TextStyle(
      fontSize: size,
      height: 1.12,
      letterSpacing: size * -0.018,
      fontWeight: weight ?? FontWeight.w700,
      color: color ?? AppColors.text,
    );
    return useBrandFonts ? GoogleFonts.outfit(textStyle: base) : base;
  }

  static TextStyle body(double size, {Color? color, FontWeight? weight}) {
    final base = TextStyle(
      fontSize: size,
      height: 1.45,
      fontWeight: weight ?? FontWeight.w500,
      color: color ?? AppColors.text,
    );
    return useBrandFonts ? GoogleFonts.plusJakartaSans(textStyle: base) : base;
  }

  static TextStyle code(double size, {Color? color}) =>
      body(size, color: color, weight: FontWeight.w700).copyWith(
        letterSpacing: size * 0.06,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Starts font loading early so the first frame is less likely to reflow.
  static Future<void> preload() async {
    display(20);
    display(20, weight: FontWeight.w600);
    for (final weight in const [
      FontWeight.w500,
      FontWeight.w600,
      FontWeight.w700,
    ]) {
      body(14, weight: weight);
    }
    try {
      await GoogleFonts.pendingFonts()
          .timeout(const Duration(milliseconds: 1500));
    } catch (_) {
      // Offline first launch: the system font is used until fonts are cached.
    }
  }
}

abstract final class AppTheme {
  static const lightStatusBar = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );
  static const darkStatusBar = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );

  static ThemeData get light {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );
    final buttonShape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final buttonText = AppText.body(15, weight: FontWeight.w700);
    final baseText = ThemeData.light().textTheme;

    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.canvas,
      splashFactory: InkSparkle.splashFactory,
      textTheme: (AppText.useBrandFonts
              ? GoogleFonts.plusJakartaSansTextTheme(baseText)
              : baseText)
          .apply(bodyColor: AppColors.text, displayColor: AppColors.text),
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.navy600,
        primary: AppColors.navy600,
        secondary: AppColors.red,
        error: AppColors.red,
        surface: AppColors.surface,
        onSurface: AppColors.text,
        outline: AppColors.line,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AppColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: darkStatusBar,
        titleTextStyle: AppText.display(20, weight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.navy100,
          disabledForegroundColor: AppColors.textFaint,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          backgroundColor: AppColors.surface,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: const BorderSide(color: AppColors.navy200),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy600,
          minimumSize: const Size(48, 48),
          textStyle: AppText.body(14, weight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        hintStyle: AppText.body(15, color: AppColors.textFaint),
        errorMaxLines: 3,
        border: border(AppColors.line),
        enabledBorder: border(AppColors.line),
        disabledBorder: border(AppColors.line),
        focusedBorder: border(AppColors.navy600, 1.6),
        errorBorder: border(AppColors.red),
        focusedErrorBorder: border(AppColors.red, 1.6),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.line,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: AppColors.red),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.green
              : AppColors.navy300,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: AppColors.navy200,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.display(20, weight: FontWeight.w600),
        contentTextStyle: AppText.body(14.5, color: AppColors.textSoft),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: AppText.body(14, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
