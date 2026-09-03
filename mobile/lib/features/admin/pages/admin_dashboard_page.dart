import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_filter_sheet.dart';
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
        padding: const EdgeInsets.all(AppSpacing.s16),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.s16),
            decoration: BoxDecoration(
              color: AppColors.primaryContainer,
              borderRadius: BorderRadius.circular(AppSpacing.r16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppSpacing.r12)),
                  child: Center(child: Text((user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : 'A',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Halo, ${user?.name ?? "Admin"}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 16)),
                    Text(df.format(_date), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                  ]),
                ),
                IconButton(
                  icon: const Icon(Icons.calendar_today_rounded, size: 18),
                  onPressed: _pickDate,
                  style: IconButton.styleFrom(backgroundColor: Colors.white),
                ),
              ],
            ),
          ),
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
                return AppErrorState(message: snap.error.toString(), onRetry: _reload);
              }
              final summary = snap.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SummaryGrid(counts: summary.counts),
                  const SizedBox(height: AppSpacing.s16),
                  Row(
                    children: [
                      Text('Rincian Pegawai', style: Theme.of(context).textTheme.titleMedium),
                      const Spacer(),
                      Text('${summary.rows.length} orang', style: Theme.of(context).textTheme.bodySmall),
                    ],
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
        _StatData('Total Pegawai', counts.totalEmployees, AppColors.primary, Icons.groups_rounded),
        _StatData('Hadir', counts.hadir, AppColors.success, Icons.check_circle_rounded),
        _StatData('Terlambat', counts.terlambat, AppColors.warning, Icons.schedule_rounded),
        _StatData('Belum Hadir', counts.belumHadir, AppColors.error, Icons.person_off_rounded),
        _StatData('Sedang Kerja', counts.sedangKerja, AppColors.info, Icons.work_history_rounded),
        _StatData('Sudah Checkout', counts.sudahCheckout, const Color(0xFF0D9488), Icons.logout_rounded),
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
        itemBuilder: (_, i) => _StatCard(data: cards[i]),
      );
    });
  }
}

class _StatData {
  const _StatData(this.label, this.value, this.color, this.icon);
  final String label;
  final int value;
  final Color color;
  final IconData icon;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});
  final _StatData data;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 28, height: 28,
            decoration: BoxDecoration(color: data.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppSpacing.r8)),
            child: Icon(data.icon, size: 16, color: data.color),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.value.toString(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: data.color, height: 1)),
              const SizedBox(height: 2),
              Text(data.label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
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

    return Material(
      color: AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.r12), side: const BorderSide(color: AppColors.outlineVariant)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(color: (bg), borderRadius: BorderRadius.circular(AppSpacing.r12)),
              child: Center(child: Text(row.employeeName.isNotEmpty ? row.employeeName[0].toUpperCase() : '?',
                  style: TextStyle(color: color, fontWeight: FontWeight.w800))),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row.employeeName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                Text('${row.employeeCode} • ${row.shiftName ?? row.scheduleStatus ?? "Tanpa jadwal"}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Row(children: [
                  const Icon(Icons.login_rounded, size: 11, color: AppColors.textTertiary),
                  const SizedBox(width: 3),
                  Text(_fmt(row.checkInAt), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  const SizedBox(width: AppSpacing.s8),
                  const Icon(Icons.logout_rounded, size: 11, color: AppColors.textTertiary),
                  const SizedBox(width: 3),
                  Text(_fmt(row.checkOutAt), style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  if (row.overtimeMinutes > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(color: AppColors.orangeBg, borderRadius: BorderRadius.circular(AppSpacing.rFull)),
                      child: Text('+${row.overtimeMinutes}m', style: const TextStyle(fontSize: 10, color: AppColors.orangeFg, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
              ]),
            ),
            const SizedBox(width: AppSpacing.s8),
            AppStatusChip(label: label, color: color, bg: bg, compact: true),
          ],
        ),
      ),
    );
  }
}
