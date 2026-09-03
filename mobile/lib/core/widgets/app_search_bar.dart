import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';

/// Search bar standar untuk semua list page (ganti pola copy-paste
/// TextField + clear button).
class AppSearchBar extends StatelessWidget {
  const AppSearchBar({
    super.key,
    required this.controller,
    this.hintText = 'Cari...',
    required this.hasQuery,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hintText;
  final bool hasQuery;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.pagePadding,
        AppSpacing.s12,
        AppSpacing.pagePadding,
        AppSpacing.s8,
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hintText,
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: hasQuery
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: onClear,
                )
              : null,
          isDense: true,
        ),
        onSubmitted: onSubmitted,
      ),
    );
  }
}
