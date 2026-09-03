import 'package:flutter/material.dart';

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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.r16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.r16),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: avatarBg,
                  borderRadius: BorderRadius.circular(AppSpacing.r12),
                ),
                child: Center(
                  child: avatarIcon != null
                      ? Icon(avatarIcon, color: avatarColor, size: 22)
                      : Text(
                          avatarLetter ?? '?',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: avatarColor,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: Theme.of(context).textTheme.titleSmall),
                    for (var i = 0; i < meta.length; i++) ...[
                      const SizedBox(height: 2),
                      Text(
                        meta[i],
                        style:
                            Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: i == 0
                                      ? AppColors.textSecondary
                                      : AppColors.textTertiary,
                                ),
                      ),
                    ],
                    if (badge != null) ...[
                      const SizedBox(height: 4),
                      badge!,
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
    );
  }
}
