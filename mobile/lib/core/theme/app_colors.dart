import 'package:flutter/material.dart';

/// Design tokens — light only, vibrant modern blue.
abstract class AppColors {
  static const primary = Color(0xFF2563EB); // Vibrant Blue
  static const primaryDark = Color(0xFF1D4ED8);
  static const primaryContainer = Color(0xFFDBEAFE);
  static const onPrimaryContainer = Color(0xFF1E3A8A);

  static const surface = Color(0xFFF8FAFC);
  static const surfaceContainer = Color(0xFFFFFFFF);
  static const surfaceVariant = Color(0xFFF1F5F9);
  static const outlineVariant = Color(0xFFE2E8F0);
  static const outline = Color(0xFFCBD5E1);

  // Netral tambahan
  static const border = outlineVariant;
  static const disabled = Color(0xFF94A3B8);
  static const scrim = Color(0x800F172A);

  // Gradient primer terpusat
  static const gradientPrimary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryDark],
  );

  // Shadow token — Softer, multi-layered glass-like shadows
  static List<BoxShadow> get shadowSm => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
  static List<BoxShadow> get shadowMd => [
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: const Color(0xFF0F172A).withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ];

  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF475569);
  static const textTertiary = Color(0xFF94A3B8);

  static const success = Color(0xFF16A34A);
  static const successBg = Color(0xFFDCFCE7);
  static const successFg = Color(0xFF14532D);

  static const warning = Color(0xFFF59E0B);
  static const warningBg = Color(0xFFFEF3C7);
  static const warningFg = Color(0xFF78350F);

  static const error = Color(0xFFDC2626);
  static const errorBg = Color(0xFFFEE2E2);
  static const errorFg = Color(0xFF7F1D1D);

  static const info = Color(0xFF0284C7);
  static const infoBg = Color(0xFFE0F2FE);
  static const infoFg = Color(0xFF0C4A6E);

  static const orange = Color(0xFFEA580C);
  static const orangeBg = Color(0xFFFFEDD5);
  static const orangeFg = Color(0xFF7C2D12);

  // Semantic helpers
  static Color statusBg(String status) {
    switch (status) {
      case 'hadir':
        return successBg;
      case 'terlambat':
        return warningBg;
      case 'belum_checkout':
      case 'sedang_kerja':
        return infoBg;
      case 'belum_hadir':
      case 'tidak_hadir':
        return errorBg;
      default:
        return surfaceVariant;
    }
  }

  static Color statusFg(String status) {
    switch (status) {
      case 'hadir':
        return successFg;
      case 'terlambat':
        return warningFg;
      case 'belum_checkout':
      case 'sedang_kerja':
        return infoFg;
      case 'belum_hadir':
      case 'tidak_hadir':
        return errorFg;
      default:
        return textSecondary;
    }
  }
}
