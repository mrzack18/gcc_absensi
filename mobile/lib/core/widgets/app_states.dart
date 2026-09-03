import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(AppSpacing.r24),
                border: Border.all(color: AppColors.outlineVariant, width: 0.8),
              ),
              child: Icon(icon, size: 32, color: AppColors.primary.withValues(alpha: 0.6)),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleXY(end: 1.05, duration: 2.seconds, curve: Curves.easeInOutSine),
            const SizedBox(height: AppSpacing.s16),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            if (subtitle != null) ...[
              const SizedBox(height: AppSpacing.s8),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.s24),
              FilledButton.icon(
                icon: const Icon(Icons.add, size: 18),
                label: Text(actionLabel!),
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(160, 48),
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.primaryDark,
                ),
              ),
            ],
          ],
        ).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
      ),
    );
  }
}

class AppErrorState extends StatelessWidget {
  const AppErrorState({super.key, required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.errorBg,
                borderRadius: BorderRadius.circular(AppSpacing.r24),
              ),
              child: const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 32),
            ).animate(onPlay: (c) => c.repeat(reverse: true)).shake(duration: 1.seconds, hz: 2, curve: Curves.easeInOut),
            const SizedBox(height: AppSpacing.s16),
            Text('Terjadi kesalahan',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.s8),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.s24),
            FilledButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba lagi'),
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                minimumSize: const Size(140, 48),
                backgroundColor: AppColors.surfaceVariant,
                foregroundColor: AppColors.textPrimary,
              ),
            ),
          ],
        ).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
      ),
    );
  }
}

class AppSkeleton extends StatelessWidget {
  const AppSkeleton({super.key, this.itemCount = 4, this.withGrid = false});
  final int itemCount;
  final bool withGrid;

  @override
  Widget build(BuildContext context) {
    if (withGrid) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.s16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.6,
          crossAxisSpacing: AppSpacing.s12,
          mainAxisSpacing: AppSpacing.s12,
        ),
        itemCount: itemCount,
        itemBuilder: (_, __) => const _ShimmerBox(height: 96),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.s16),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s12),
      itemBuilder: (_, __) => const _ShimmerBox(height: 88),
    );
  }
}

class AppListSkeleton extends StatelessWidget {
  const AppListSkeleton({super.key});
  @override
  Widget build(BuildContext context) => const AppSkeleton();
}

class AppGridSkeleton extends StatelessWidget {
  const AppGridSkeleton({super.key});
  @override
  Widget build(BuildContext context) => const AppSkeleton(withGrid: true, itemCount: 6);
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({required this.height});
  final double height;
  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(AppSpacing.r16),
        border: Border.all(color: AppColors.outlineVariant, width: 0.5),
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1200.ms, color: Colors.white.withValues(alpha: 0.5));
  }
}

class AppLoadingCenter extends StatelessWidget {
  const AppLoadingCenter({super.key});
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.s32),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
}
