import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../../data/models/attendance.dart';

class AppStatusChip extends StatelessWidget {
  const AppStatusChip({super.key, required this.label, required this.color, this.bg, this.compact = false});
  final String label;
  final Color color;
  final Color? bg;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final background = bg ?? color.withValues(alpha: 0.12);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSpacing.rFull),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  static AppStatusChip attendance(AttendanceStatus s, {bool compact = false}) {
    final color = switch (s) {
      AttendanceStatus.hadir => AppColors.success,
      AttendanceStatus.terlambat => AppColors.warning,
      AttendanceStatus.belumCheckout => AppColors.info,
      AttendanceStatus.tidakHadir => AppColors.error,
    };
    final bg = switch (s) {
      AttendanceStatus.hadir => AppColors.successBg,
      AttendanceStatus.terlambat => AppColors.warningBg,
      AttendanceStatus.belumCheckout => AppColors.infoBg,
      AttendanceStatus.tidakHadir => AppColors.errorBg,
    };
    return AppStatusChip(label: attendanceStatusLabel(s), color: color, bg: bg, compact: compact);
  }

  static AppStatusChip schedule(String status, {bool compact = false}) {
    final (label, color, bg) = switch (status) {
      'terjadwal' => ('Terjadwal', AppColors.success, AppColors.successBg),
      'libur' => ('Libur', AppColors.textSecondary, AppColors.surfaceVariant),
      'cuti' => ('Cuti', AppColors.warning, AppColors.warningBg),
      'tidak_masuk' => ('Tidak Masuk', AppColors.error, AppColors.errorBg),
      _ => (status, AppColors.info, AppColors.infoBg),
    };
    return AppStatusChip(label: label, color: color, bg: bg, compact: compact);
  }

  static AppStatusChip custom(String label, Color color, Color bg, {bool compact = false}) =>
      AppStatusChip(label: label, color: color, bg: bg, compact: compact);
}
