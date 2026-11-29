import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  // Headers — Share Tech Mono, weight 700, letterSpacing 2.0
  static TextStyle get logo => GoogleFonts.shareTechMono(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: 4.0,
        color: AppColors.matrixGreen,
        shadows: const [
          Shadow(
            color: AppColors.greenDim,
            blurRadius: 12,
          ),
        ],
      );

  static TextStyle get headerLarge => GoogleFonts.shareTechMono(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.0,
        color: AppColors.textPrimary,
      );

  static TextStyle get headerMedium => GoogleFonts.shareTechMono(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.0,
        color: AppColors.matrixGreen,
      );

  static TextStyle get sectionTitle => GoogleFonts.shareTechMono(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.0,
        color: AppColors.textSecondary,
      );

  // AppBar title — JetBrains Mono weight 700, matrixGreen
  static TextStyle get appBarTitle => GoogleFonts.jetBrainsMono(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
        color: AppColors.matrixGreen,
      );

  // Body & Monospace Data — JetBrains Mono weight 400
  static TextStyle get body => GoogleFonts.jetBrainsMono(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
      );

  static TextStyle get bodySmall => GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  static TextStyle get monoData => GoogleFonts.jetBrainsMono(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
      );

  static TextStyle get monoDim => GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w400,
        color: AppColors.textDim,
      );

  static TextStyle get subtitle => GoogleFonts.jetBrainsMono(
        fontSize: 10,
        fontWeight: FontWeight.w400,
        letterSpacing: 2.0,
        color: AppColors.textDim,
      );

  // Status badge — JetBrains Mono weight 700
  static TextStyle get badge => GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      );

  static TextStyle get badgeLarge => GoogleFonts.jetBrainsMono(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.5,
      );

  static TextStyle get tableHeader => GoogleFonts.jetBrainsMono(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: AppColors.matrixGreen,
      );

  static TextStyle get tableCell => GoogleFonts.jetBrainsMono(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
      );

  static TextStyle get button => GoogleFonts.jetBrainsMono(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.0,
        color: AppColors.bg,
      );
}
