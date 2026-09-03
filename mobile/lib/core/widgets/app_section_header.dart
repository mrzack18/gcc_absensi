import 'package:flutter/material.dart';

/// Header section standar: judul + info jumlah + aksi opsional.
///
/// Contoh: "Rincian Pegawai — 12 orang [Lihat semua]"
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.countText,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? countText;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: Theme.of(context).textTheme.titleMedium),
              if (countText != null)
                Text(countText!,
                    style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}
