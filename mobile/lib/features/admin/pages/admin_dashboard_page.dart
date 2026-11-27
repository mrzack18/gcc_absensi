import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_list_item.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../../core/widgets/app_stat_card.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../data/models/shift.dart';
import '../../../data/repositories/dashboard_repository.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../data/repositories/shift_repository.dart';
import '../../auth/controllers/auth_controller.dart';
import '../widgets/admin_drawer.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends ConsumerState<AdminDashboardPage> {
  DateTime _date = DateTime.now();
  int? _shiftId;
  int? _employeeId;
  late Future<DashboardSummary> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(dashboardRepositoryProvider).summary(
            date: _fmt(_date),
            shiftId: _shiftId,
            employeeId: _employeeId,
          );
    });
  }

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _reload();
    }
  }

  void _openFilter() {
    int? tmpShift = _shiftId;
    int? tmpEmp = _employeeId;
    DateTime tmpDate = _date;
    showAppFilterSheet(
      context,
      title: 'Filter Dashboard',
      child: StatefulBuilder(builder: (ctx, setSheet) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              label: Text(DateFormat('EEEE, d MMM yyyy', 'id_ID').format(tmpDate)),
              onPressed: () async {
                final p = await showDatePicker(context: ctx, initialDate: tmpDate, firstDate: DateTime(2025), lastDate: DateTime(2030));
                if (p != null) setSheet(() => tmpDate = p);
              },
            ),
            const SizedBox(height: AppSpacing.s12),
            FutureBuilder<List<Shift>>(
              future: ref.read(shiftRepositoryProvider).list(),
              builder: (c, snap) {
                final items = snap.data ?? const <Shift>[];
                return DropdownButtonFormField<int?>(
                  isExpanded: true,
                  initialValue: tmpShift,
                  decoration: const InputDecoration(labelText: 'Shift', isDense: true),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua shift')),
                    ...items.map((e) => DropdownMenuItem(value: e.id, child: Text('${e.name} (${e.startTime})'))),
                  ],
                  onChanged: (v) => setSheet(() => tmpShift = v),
                );
              },
            ),
            const SizedBox(height: AppSpacing.s12),
            FutureBuilder<EmployeeListResult>(
              future: ref.read(employeeRepositoryProvider).list(limit: 200),
              builder: (c, snap) {
                final items = snap.data?.rows ?? const [];
                return DropdownButtonFormField<int?>(
                  isExpanded: true,
                  initialValue: tmpEmp,
                  decoration: const InputDecoration(labelText: 'Pegawai', isDense: true),
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Semua pegawai')),
                    ...items.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
                  ],
                  onChanged: (v) => setSheet(() => tmpEmp = v),
                );
              },
            ),
            const SizedBox(height: AppSpacing.s20),
            FilterActionBar(
              onReset: () {
                setSheet(() { tmpShift = null; tmpEmp = null; tmpDate = DateTime.now(); });
              },
              onApply: () {
                setState(() { _shiftId = tmpShift; _employeeId = tmpEmp; _date = tmpDate; });
                Navigator.pop(ctx);
                _reload();
              },
            ),
          ],
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final df = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
    final hasFilter = _shiftId != null || _employeeId != null || _date.day != DateTime.now().day;

    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(icon: const Icon(Icons.tune_rounded), tooltip: 'Filter', onPressed: _openFilter),
          IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.pagePadding),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              gradient: AppColors.gradientPrimary,
              borderRadius: BorderRadius.circular(AppSpacing.r16),
              boxShadow: AppColors.shadowMd,
            ),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(AppSpacing.r12)),
                  child: Center(child: Text((user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : 'A',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Halo, ${user?.name ?? "Admin"}', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white)),
                    Text(df.format(_date), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                  ]),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  color: AppColors.primary,
                  onPressed: _pickDate,
                  style: IconButton.styleFrom(backgroundColor: Colors.white),
                ),
              ],
            ),
          ).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),
          if (hasFilter) ...[
            const SizedBox(height: AppSpacing.s12),
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: [
                if (_shiftId != null)
                  Chip(label: const Text('Shift'), deleteIcon: const Icon(Icons.close, size: 14), onDeleted: () { setState(() => _shiftId = null); _reload(); }),
                if (_employeeId != null)
                  Chip(label: const Text('Pegawai'), deleteIcon: const Icon(Icons.close, size: 14), onDeleted: () { setState(() => _employeeId = null); _reload(); }),
                ActionChip(
                  label: const Text('Reset filter'),
                  avatar: const Icon(Icons.filter_alt_off_rounded, size: 14),
                  onPressed: () { setState(() { _shiftId = null; _employeeId = null; _date = DateTime.now(); }); _reload(); },
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.s16),
          FutureBuilder<DashboardSummary>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const AppGridSkeleton();
              }
              if (snap.hasError) {
                return AppErrorState(message: AppErrors.message(snap.error!), onRetry: _reload);
              }
              final summary = snap.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummaryGrid(counts: summary.counts),
                  const SizedBox(height: AppSpacing.s16),
                  AppSectionHeader(
                    title: 'Rincian Pegawai',
                    countText: '${summary.rows.length} orang',
                  ),
                  const SizedBox(height: AppSpacing.s8),
                  if (summary.rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.s24),
                      child: AppEmptyState(icon: Icons.people_outline_rounded, title: 'Tidak ada data', subtitle: 'Tidak ada rincian untuk filter ini.'),
                    )
                  else
                    ...summary.rows.map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                          child: _RowTile(row: r),
                        )),
                  const SizedBox(height: AppSpacing.s16),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.bar_chart_rounded, size: 18),
                    label: const Text('Buka Laporan Lengkap'),
                    onPressed: () => context.push('/admin/reports'),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.counts});
  final DashboardCounts counts;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, c) {
      final isNarrow = c.maxWidth < 360;
      final cross = isNarrow ? 2 : 3;
      final cards = [
        AppStatCard(label: 'Total Pegawai', value: counts.totalEmployees, color: AppColors.primary, icon: Icons.groups_rounded, delay: 0.ms),
        AppStatCard(label: 'Hadir', value: counts.hadir, color: AppColors.success, icon: Icons.check_circle_rounded, delay: 50.ms),
        AppStatCard(label: 'Terlambat', value: counts.terlambat, color: AppColors.warning, icon: Icons.schedule_rounded, delay: 100.ms),
        AppStatCard(label: 'Belum Hadir', value: counts.belumHadir, color: AppColors.error, icon: Icons.person_off_rounded, delay: 150.ms),
        AppStatCard(label: 'Sedang Kerja', value: counts.sedangKerja, color: AppColors.info, icon: Icons.work_history_rounded, delay: 200.ms),
        AppStatCard(label: 'Sudah Checkout', value: counts.sudahCheckout, color: const Color(0xFF0D9488), icon: Icons.logout_rounded, delay: 250.ms),
      ];
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cross,
          childAspectRatio: isNarrow ? 1.4 : 1.15,
          crossAxisSpacing: AppSpacing.s8,
          mainAxisSpacing: AppSpacing.s8,
        ),
        itemCount: cards.length,
        itemBuilder: (_, i) => cards[i],
      );
    });
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.row});
  final DashboardRow row;

  String _fmt(String? iso) {
    if (iso == null) return '—';
    try {
      return DateFormat('HH:mm').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = row.attendanceStatus;
    final (color, bg, label) = switch (status) {
      'hadir' => (AppColors.success, AppColors.successBg, 'Hadir'),
      'terlambat' => (AppColors.warning, AppColors.warningBg, 'Terlambat'),
      null => (AppColors.textTertiary, AppColors.surfaceVariant, row.scheduleStatus == null ? 'Tanpa Jadwal' : 'Belum Absen'),
      _ => (AppColors.error, AppColors.errorBg, status),
    };

    final timeLine = StringBuffer('Masuk ${_fmt(row.checkInAt)} • Pulang ${_fmt(row.checkOutAt)}');
    if (row.overtimeMinutes > 0) timeLine.write(' (+${row.overtimeMinutes}m lembur)');

    return AppListItem(
      title: row.employeeName,
      meta: [
        '${row.employeeCode} • ${row.shiftName ?? row.scheduleStatus ?? "Tanpa jadwal"}',
        timeLine.toString(),
      ],
      avatarLetter: row.employeeName.isNotEmpty ? row.employeeName[0].toUpperCase() : '?',
      avatarColor: color,
      avatarBg: bg,
      badge: AppStatusChip(label: label, color: color, bg: bg, compact: true),
    );
  }
}
