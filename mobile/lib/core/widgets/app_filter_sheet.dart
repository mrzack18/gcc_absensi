import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

Future<T?> showAppFilterSheet<T>(BuildContext context, {required Widget child, String title = 'Filter'}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _FilterSheet(title: title, child: child),
  );
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(color: AppColors.outline, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Row(
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.surfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class FilterActionBar extends StatelessWidget {
  const FilterActionBar({super.key, required this.onReset, required this.onApply, this.applyLabel = 'Terapkan'});
  final VoidCallback onReset;
  final VoidCallback onApply;
  final String applyLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: onReset,
            child: const Text('Reset'),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          child: FilledButton(
            onPressed: onApply,
            child: Text(applyLabel),
          ),
        ),
      ],
    );
  }
}
