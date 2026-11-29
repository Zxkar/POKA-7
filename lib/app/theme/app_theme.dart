import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

ThemeData buildHackerTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final monoFontFamily = GoogleFonts.jetBrainsMono().fontFamily;
  final monoTextTheme = base.textTheme.apply(
    fontFamily: monoFontFamily,
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
  );

  return base.copyWith(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.pureBlack,
    canvasColor: AppColors.surface,
    cardColor: AppColors.surface,
    dividerColor: AppColors.border,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.surface,
      primary: AppColors.matrixGreen,
      secondary: AppColors.cyan,
      error: AppColors.redAlert,
      onPrimary: AppColors.pureBlack,
      onSecondary: AppColors.pureBlack,
      onSurface: AppColors.textPrimary,
      onError: AppColors.textPrimary,
      outline: AppColors.border,
    ),
    textTheme: monoTextTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.surface.withValues(alpha: 0.94),
      foregroundColor: AppColors.matrixGreen,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppTextStyles.appBarTitle,
      iconTheme: const IconThemeData(color: AppColors.matrixGreen),
      shape: Border(
        bottom: BorderSide(
          color: AppColors.matrixGreen.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface.withValues(alpha: 0.90),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        side: BorderSide(
          color: AppColors.matrixGreen.withValues(alpha: 0.18),
          width: 1,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.pureBlack.withValues(alpha: 0.85),
      labelStyle: AppTextStyles.bodySmall.copyWith(
        color: AppColors.textSecondary,
        letterSpacing: 1.5,
      ),
      floatingLabelStyle: AppTextStyles.bodySmall.copyWith(
        color: AppColors.matrixGreen,
        letterSpacing: 1.5,
      ),
      hintStyle: AppTextStyles.monoDim,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        borderSide: const BorderSide(color: AppColors.borderBright, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        borderSide: const BorderSide(color: AppColors.matrixGreen, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        borderSide: const BorderSide(color: AppColors.redAlert, width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusMd),
        borderSide: const BorderSide(color: AppColors.redAlert, width: 1.4),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.matrixGreen,
        foregroundColor: AppColors.pureBlack,
        disabledBackgroundColor: AppColors.surfaceRaised,
        disabledForegroundColor: AppColors.textDim,
        elevation: 0,
        minimumSize: const Size(double.infinity, 50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusMd),
        ),
        textStyle: AppTextStyles.button,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.matrixGreen,
        side: BorderSide(
          color: AppColors.matrixGreen.withValues(alpha: 0.65),
          width: 1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppColors.radiusSm),
        ),
        textStyle: AppTextStyles.badge,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.matrixGreen,
      unselectedLabelColor: AppColors.textSecondary,
      indicatorColor: AppColors.matrixGreen,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: AppColors.border,
      labelStyle: AppTextStyles.badge,
      unselectedLabelStyle: AppTextStyles.badge,
    ),
    dataTableTheme: DataTableThemeData(
      headingRowColor: WidgetStateProperty.all(AppColors.surfaceRaised),
      dataRowColor: WidgetStateProperty.all(
        AppColors.surface.withValues(alpha: 0.85),
      ),
      headingTextStyle: AppTextStyles.tableHeader,
      dataTextStyle: AppTextStyles.tableCell,
      dividerThickness: 1,
      columnSpacing: 16,
      horizontalMargin: 12,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.matrixGreen.withValues(alpha: 0.18),
      labelStyle: AppTextStyles.badge.copyWith(color: AppColors.textPrimary),
      side: const BorderSide(color: AppColors.border, width: 1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusSm),
      ),
    ),
    dropdownMenuTheme: const DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(AppColors.surfaceRaised),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppColors.radiusLg),
        side: BorderSide(
          color: AppColors.matrixGreen.withValues(alpha: 0.4),
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.matrixGreen,
      linearTrackColor: AppColors.surfaceRaised,
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.matrixGreen,
      selectionColor: Color(0x4400FF41),
      selectionHandleColor: AppColors.matrixGreen,
    ),
  );
}
