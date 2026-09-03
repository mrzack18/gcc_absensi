import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Dialog konfirmasi standar — ganti 6 copy dialog hapus di tiap list page.
///
/// Mengembalikan `true` jika user menekan tombol konfirmasi.
abstract class AppConfirmDialog {
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Hapus',
    bool danger = true,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: danger
                ? FilledButton.styleFrom(
                    backgroundColor: AppColors.error,
                    minimumSize: const Size(96, 44),
                  )
                : null,
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return ok == true;
  }
}
