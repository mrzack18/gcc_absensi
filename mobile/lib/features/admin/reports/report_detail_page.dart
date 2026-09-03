import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../data/models/attendance.dart';
import '../../../data/repositories/reports_repository.dart';

class ReportDetailPage extends ConsumerStatefulWidget {
  const ReportDetailPage({super.key, required this.id});
  final int id;

  @override
  ConsumerState<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends ConsumerState<ReportDetailPage> {
  late Future<AttendanceDetail> _future;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _version += 1;
    setState(() {
      _future = ref.read(reportsRepositoryProvider).detail(widget.id);
    });
  }

  String _fmt(String? iso) {
    if (iso == null) return '-';
    try {
      return DateFormat('dd MMM yyyy • HH:mm:ss').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }

  String _coord(double? v) => v == null ? '-' : v.toStringAsFixed(6);

  /// Foto absensi dengan state loading & gagal — ganti 2 copy
  /// `Image.network` tanpa loading di check-in/check-out.
  Widget _photo(String url) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.r12),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            height: 180,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppSpacing.r12),
            ),
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          );
        },
        errorBuilder: (_, _, _) => Container(
          height: 120,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: AppColors.surfaceVariant,
              borderRadius: BorderRadius.circular(AppSpacing.r12)),
          child: const Text('Gagal memuat foto',
              style: TextStyle(color: AppColors.textTertiary)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(reportsRepositoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Absensi'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload),
        ],
      ),
      body: FutureBuilder<AttendanceDetail>(
        key: ValueKey(_version),
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const AppLoadingCenter();
          }
          if (snap.hasError) {
            return AppErrorState(message: AppErrors.message(snap.error!), onRetry: _reload);
          }
          final a = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            children: [
              AppSectionCard(
                title: 'Ringkasan',
                icon: Icons.person_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.employeeName,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(a.employeeCode,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            )),
                    const SizedBox(height: AppSpacing.s8),
                    Wrap(
                      spacing: AppSpacing.s8,
                      runSpacing: AppSpacing.s8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(AppSpacing.r8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.textSecondary),
                              const SizedBox(width: 4),
                              Text(a.date, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                        AppStatusChip.attendance(a.status),
                        if (a.shiftName != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primaryContainer,
                              borderRadius: BorderRadius.circular(AppSpacing.r8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.schedule_rounded, size: 12, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text('${a.shiftName} (${a.shiftStart}-${a.shiftEnd})',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        if (a.workingDurationStatusText != null)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: a.isWorkingDurationMet ? AppColors.successBg : AppColors.errorBg,
                              borderRadius: BorderRadius.circular(AppSpacing.r8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(a.isWorkingDurationMet ? Icons.check_circle_rounded : Icons.cancel_rounded, size: 12, color: a.isWorkingDurationMet ? AppColors.success : AppColors.error),
                                const SizedBox(width: 4),
                                Text(a.workingDurationStatusText!,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: a.isWorkingDurationMet ? AppColors.successFg : AppColors.errorFg, fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              AppSectionCard(
                title: 'Check-in',
                icon: Icons.login_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Waktu', Text(_fmt(a.checkInAt), style: Theme.of(context).textTheme.titleSmall)),
                    if (a.checkInLat != null)
                      _kv('Lokasi', Text('${_coord(a.checkInLat)}, ${_coord(a.checkInLng)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary))),
                    if (a.checkInPhotoPath != null) ...[
                      const SizedBox(height: AppSpacing.s12),
                      _photo(repo.photoUrl(a.checkInPhotoPath!)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s12),
              AppSectionCard(
                title: 'Check-out',
                icon: Icons.logout_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _kv('Waktu', Text(_fmt(a.checkOutAt),
                        style: Theme.of(context).textTheme.titleSmall)),
                    if (a.checkOutLat != null)
                      _kv('Lokasi', Text('${_coord(a.checkOutLat)}, ${_coord(a.checkOutLng)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary))),
                    if (a.checkOutPhotoPath != null) ...[
                      const SizedBox(height: AppSpacing.s12),
                      _photo(repo.photoUrl(a.checkOutPhotoPath!)),
                    ] else if (a.checkOutAt == null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.s8),
                        child: Text('Belum check-out',
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                  ],
                ),
              ),
              if (a.checklists.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s12),
                AppSectionCard(
                  title: 'Checklist',
                  icon: Icons.checklist_rounded,
                  child: Column(
                    children: a.checklists.map((c) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.s8),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          color: c.isChecked
                              ? AppColors.successBg.withValues(alpha: 0.5)
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppSpacing.r12),
                          border: Border.all(
                              color: c.isChecked
                                  ? AppColors.success.withValues(alpha: 0.18)
                                  : AppColors.outlineVariant),
                        ),
                        child: Row(
                          children: [
                            Icon(
                                c.isChecked
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                size: 20,
                                color: c.isChecked ? AppColors.success : AppColors.textTertiary),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(
                              child: Text(c.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.copyWith(
                                          fontWeight: c.isChecked
                                              ? FontWeight.w600
                                              : FontWeight.w400)),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              // Laporan Kerja
              if (a.workReport != null && a.workReport!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.s12),
                AppSectionCard(
                  title: 'Laporan Kerja',
                  icon: Icons.edit_note_rounded,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppSpacing.r12),
                      border: Border.all(color: AppColors.outlineVariant, width: 0.8),
                    ),
                    child: Text(
                      a.workReport!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            height: 1.6,
                            color: AppColors.textPrimary,
                          ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.s16),
            ],
          );
        },
      ),
    );
  }

  Widget _kv(String label, Widget value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 64, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
            Expanded(child: value),
          ],
        ),
      );
}
