import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Skala tipografi (Plus Jakarta Sans).
/// Mapping pemakaian — jangan hardcode fontSize di page:
/// - Judul page (AppBar)      → titleLarge (18)
/// - Judul card/section       → titleMedium (16)
/// - Nama item di list        → titleSmall (14)
/// - Meta/baris kedua         → bodySmall (12, textSecondary/textTertiary)
/// - Body/paragraf            → bodyMedium (14)
abstract class AppText {
  static TextTheme textTheme(ColorScheme scheme) {
    final base = GoogleFonts.plusJakartaSansTextTheme();
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5, height: 1.2),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: -0.3),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary, height: 1.3),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.textPrimary, height: 1.5),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.textSecondary, height: 1.5),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.textTertiary, height: 1.4),
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0.1),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 12, fontWeight: FontWeight.w600, letterSpacing: 0.3),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.4),
    );
  }
}
