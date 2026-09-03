import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../data/models/attendance.dart';
import '../../../data/repositories/attendance_repository.dart';

class HistoryListView extends ConsumerStatefulWidget {
  const HistoryListView({super.key, this.padding});
  final EdgeInsetsGeometry? padding;

  @override
  ConsumerState<HistoryListView> createState() => _HistoryListViewState();
}

class _HistoryListViewState extends ConsumerState<HistoryListView> {
  late Future<List<AttendanceListItem>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(attendanceRepositoryProvider).list();
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      color: AppColors.primary,
      child: FutureBuilder<List<AttendanceListItem>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const AppListSkeleton();
          }
          if (snap.hasError) {
            return ListView(
              padding: widget.padding ?? const EdgeInsets.all(AppSpacing.s16),
              children: [
                AppErrorState(message: snap.error.toString(), onRetry: _reload),
              ],
            );
          }
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return ListView(
              padding: widget.padding ?? const EdgeInsets.all(AppSpacing.s16),
              children: const [
                AppEmptyState(
                  icon: Icons.history_rounded,
                  title: 'Belum ada riwayat',
                  subtitle: 'Riwayat absensi akan muncul di sini setelah check-in.',
                ),
              ],
            );
          }
          return ListView.separated(
            padding: widget.padding ?? const EdgeInsets.all(AppSpacing.s16),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
            itemBuilder: (_, i) => _HistoryCard(item: list[i]),
          );
        },
      ),
    );
  }
}

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Absensi')),
      body: const HistoryListView(),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item});
  final AttendanceListItem item;
  @override
  Widget build(BuildContext context) {
    String fmt(String? iso) {
      if (iso == null) return '—';
      try {
        return DateFormat('HH:mm').format(DateTime.parse(iso).toLocal());
      } catch (_) {
        return iso;
      }
    }

    String dateLabel;
    String dayNum = '';
    String monthLabel = '';
    try {
      final d = DateTime.parse(item.date);
      dateLabel = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(d);
      dayNum = DateFormat('d').format(d);
      monthLabel = DateFormat('MMM', 'id_ID').format(d).toUpperCase();
    } catch (_) {
      dateLabel = item.date;
    }

    return Material(
      color: AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        side: const BorderSide(color: AppColors.outlineVariant),
      ),
      child: InkWell(
        onTap: () => context.push('/employee/history/${item.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.r12),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(dayNum, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.textPrimary, height: 1)),
                    Text(monthLabel, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.5)),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dateLabel, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 13)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.login_rounded, size: 13, color: AppColors.textTertiary),
                        const SizedBox(width: 4),
                        Text(fmt(item.checkInAt), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                        const SizedBox(width: AppSpacing.s12),
                        const Icon(Icons.logout_rounded, size: 13, color: AppColors.textTertiary),
                        const SizedBox(width: 4),
                        Text(fmt(item.checkOutAt), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        AppStatusChip.attendance(item.status, compact: true),
                        if (item.overtimeMinutes > 0) ...[
                          const SizedBox(width: AppSpacing.s8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: AppColors.orangeBg, borderRadius: BorderRadius.circular(AppSpacing.rFull)),
                            child: Text('+${item.overtimeMinutes}m lembur',
                                style: const TextStyle(fontSize: 10, color: AppColors.orangeFg, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
