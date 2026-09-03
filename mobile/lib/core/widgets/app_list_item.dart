import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Item list standar — ganti pola `Material+InkWell` manual di semua list page.
///
/// Contoh:
/// ```dart
/// AppListItem(
///   title: e.name,
///   meta: ['${e.employeeCode} • ${e.email}', '${e.position ?? "-"}'],
///   avatarLetter: e.name.isNotEmpty ? e.name[0] : '?',
///   badge: AppStatusChip(...),
///   trailing: IconButton(...),
///   onTap: () => _openForm(e),
/// )
/// ```
class AppListItem extends StatelessWidget {
  const AppListItem({
    super.key,
    required this.title,
    this.meta = const [],
    this.avatarLetter,
    this.avatarIcon,
    this.avatarColor = AppColors.primary,
    this.avatarBg = AppColors.primaryContainer,
    this.badge,
    this.trailing,
    this.onTap,
    this.animationDelay = Duration.zero,
  });

  final String title;
  final List<String> meta;
  final String? avatarLetter;
  final IconData? avatarIcon;
  final Color avatarColor;
  final Color avatarBg;
  final Widget? badge;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Duration animationDelay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.r16),
        splashColor: AppColors.primary.withValues(alpha: 0.06),
        highlightColor: AppColors.primary.withValues(alpha: 0.04),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(AppSpacing.r16),
            border: Border.all(color: AppColors.outlineVariant, width: 0.8),
            boxShadow: AppColors.shadowSm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: avatarBg,
                  borderRadius: BorderRadius.circular(AppSpacing.r12),
                ),
                child: Center(
                  child: avatarIcon != null
                      ? Icon(avatarIcon, color: avatarColor, size: 20)
                      : Text(
                          (avatarLetter ?? '?').toUpperCase(),
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: avatarColor,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: AppSpacing.s8),
                          badge!,
                        ],
                      ],
                    ),
                    if (meta.isNotEmpty) const SizedBox(height: 4),
                    for (var i = 0; i < meta.length; i++) ...[
                      if (i > 0) const SizedBox(height: 2),
                      Text(
                        meta[i],
                        style: textTheme.bodySmall?.copyWith(
                          color: i == 0
                              ? AppColors.textSecondary
                              : AppColors.textTertiary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.s8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    ).animate(delay: animationDelay).fade(duration: 300.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad);
  }
}
