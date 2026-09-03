import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Status satu langkah dalam [AppStepper].
enum AppStepState { done, current, todo }

/// Stepper horizontal standar untuk flow pegawai
/// (check-in: Lokasi → Foto → Kirim, check-out + Checklist).
class AppStepper extends StatelessWidget {
  const AppStepper({super.key, required this.labels, required this.current});

  /// Label tiap langkah.
  final List<String> labels;

  /// Index langkah yang sedang aktif (0-based). Langkah sebelumnya
  /// otomatis dianggap selesai.
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) _connector(i <= current),
          Expanded(child: _step(labels[i], _stateOf(i))),
        ],
      ],
    );
  }

  AppStepState _stateOf(int i) {
    if (i < current) return AppStepState.done;
    if (i == current) return AppStepState.current;
    return AppStepState.todo;
  }

  Widget _connector(bool filled) {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(top: 13),
        decoration: BoxDecoration(
          color: filled ? AppColors.success : AppColors.border,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }

  Widget _step(String label, AppStepState state) {
    final index = labels.indexOf(label);
    final (circleBg, circleChild, labelColor) = switch (state) {
      AppStepState.done => (
          AppColors.success,
          const Icon(Icons.check_rounded, size: 14, color: Colors.white),
          AppColors.successFg,
        ),
      AppStepState.current => (
          AppColors.primary,
          Text(
            '${index + 1}',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800),
          ),
          AppColors.primary,
        ),
      AppStepState.todo => (
          AppColors.surfaceVariant,
          Text(
            '${index + 1}',
            style: const TextStyle(
                color: AppColors.textTertiary,
                fontSize: 12,
                fontWeight: FontWeight.w700),
          ),
          AppColors.textTertiary,
        ),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: circleBg,
            shape: BoxShape.circle,
            border: state == AppStepState.todo
                ? Border.all(color: AppColors.border)
                : null,
          ),
          alignment: Alignment.center,
          child: circleChild,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 10,
            fontWeight: state == AppStepState.current
                ? FontWeight.w700
                : FontWeight.w500,
            color: labelColor,
          ),
        ),
      ],
    );
  }
}
