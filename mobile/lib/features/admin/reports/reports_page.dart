import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_filter_sheet.dart';
import '../../../core/widgets/app_list_item.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_stat_card.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../data/models/attendance.dart';
import '../../../data/models/shift.dart';
import '../../../data/repositories/employee_repository.dart';
import '../../../data/repositories/reports_repository.dart';
import '../../../data/repositories/shift_repository.dart';
import '../widgets/admin_drawer.dart';

class ReportsPage extends ConsumerStatefulWidget {
  const ReportsPage({super.key});
  @override
  ConsumerState<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends ConsumerState<ReportsPage> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 6));
  DateTime _to = DateTime.now();
  int? _employeeId;
  int? _shiftId;
  String? _status;
  late Future<List<ReportItem>> _future;
  bool _exporting = false;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(reportsRepositoryProvider).list(
            dateFrom: _fmt(_from),
            dateTo: _fmt(_to),
            employeeId: _employeeId,
            shiftId: _shiftId,
            status: _status,
          );
    });
  }

  String _fmt(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  Future<void> _pickRange() async {
    final res = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
      initialDateRange: DateTimeRange(start: _from, end: _to),
    );
    if (res != null) {
      setState(() {
        _from = res.start;
        _to = res.end;
      });
      _reload();
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      final file = await ref.read(reportsRepositoryProvider).exportCsvToFile(
            dateFrom: _fmt(_from),
            dateTo: _fmt(_to),
            employeeId: _employeeId,
            shiftId: _shiftId,
            status: _status,
          );
      if (!mounted) return;
      AppSnackbar.success(context, 'CSV tersimpan: ${file.path}');
    } catch (e) {
      if (mounted) AppSnackbar.error(context, 'Export gagal: ${AppErrors.message(e)}');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openFilter() {
    int? tmpEmp = _employeeId;
    int? tmpShift = _shiftId;
    String? tmpStatus = _status;
    showAppFilterSheet(
      context,
      title: 'Filter Laporan',
      child: StatefulBuilder(builder: (ctx, setSheet) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FutureBuilder(
            future: ref.read(employeeRepositoryProvider).list(limit: 200),
            builder: (c, s) {
              final items = s.data?.rows ?? [];
              return DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: tmpEmp,
                decoration: const InputDecoration(labelText: 'Pegawai', isDense: true),
                items: [const DropdownMenuItem(value: null, child: Text('Semua')), ...items.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name)))],
                onChanged: (v) => setSheet(() => tmpEmp = v),
              );
            },
          ),
          const SizedBox(height: AppSpacing.s12),
          FutureBuilder<List<Shift>>(
            future: ref.read(shiftRepositoryProvider).list(),
            builder: (c, s) {
              final items = s.data ?? [];
              return DropdownButtonFormField<int?>(
                isExpanded: true,
                initialValue: tmpShift,
                decoration: const InputDecoration(labelText: 'Shift', isDense: true),
                items: [const DropdownMenuItem(value: null, child: Text('Semua')), ...items.map((e) => DropdownMenuItem(value: e.id, child: Text('${e.name} (${e.startTime})')))],
                onChanged: (v) => setSheet(() => tmpShift = v),
              );
            },
          ),
          const SizedBox(height: AppSpacing.s12),
          DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: tmpStatus,
            decoration: const InputDecoration(labelText: 'Status', isDense: true),
            items: const [
              DropdownMenuItem(value: null, child: Text('Semua')),
              DropdownMenuItem(value: 'hadir', child: Text('Hadir')),
              DropdownMenuItem(value: 'terlambat', child: Text('Terlambat')),
              DropdownMenuItem(value: 'belum_checkout', child: Text('Belum Checkout')),
              DropdownMenuItem(value: 'tidak_hadir', child: Text('Tidak Hadir')),
            ],
            onChanged: (v) => setSheet(() => tmpStatus = v),
          ),
          const SizedBox(height: AppSpacing.s20),
          FilterActionBar(
            onReset: () {
              setSheet(() {
                tmpEmp = null;
                tmpShift = null;
                tmpStatus = null;
              });
            },
            onApply: () {
              setState(() {
                _employeeId = tmpEmp;
                _shiftId = tmpShift;
                _status = tmpStatus;
              });
              Navigator.pop(ctx);
              _reload();
            },
          ),
        ]);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMM yyyy');
    final hasFilter = _employeeId != null || _shiftId != null || _status != null;
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(title: const Text('Laporan Absensi'), actions: [
        IconButton(icon: const Icon(Icons.tune_rounded), onPressed: _openFilter),
        IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _exporting ? null : _exportCsv,
        icon: _exporting ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.download_rounded, size: 18),
        label: Text(_exporting ? 'Mengekspor...' : 'Export CSV'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, AppSpacing.s8),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.date_range_rounded, size: 18), label: Text('${df.format(_from)} - ${df.format(_to)}', style: const TextStyle(fontSize: 13)), onPressed: _pickRange)),
            const SizedBox(width: AppSpacing.s8),
            if (hasFilter)
              ActionChip(
                label: const Text('Reset', style: TextStyle(fontSize: 12)),
                avatar: const Icon(Icons.filter_alt_off_rounded, size: 14),
                onPressed: () {
                  setState(() {
                    _employeeId = null;
                    _shiftId = null;
                    _status = null;
                  });
                  _reload();
                },
              ),
          ]),
        ),
        if (hasFilter)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Wrap(spacing: AppSpacing.s8, children: [
              if (_employeeId != null)
                Chip(
                  label: const Text('Pegawai'),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() => _employeeId = null);
                    _reload();
                  },
                ),
              if (_shiftId != null)
                Chip(
                  label: const Text('Shift'),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() => _shiftId = null);
                    _reload();
                  },
                ),
              if (_status != null)
                Chip(
                  label: Text(_status!),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() => _status = null);
                    _reload();
                  },
                ),
            ]),
          ),
        const SizedBox(height: AppSpacing.s8),
        Expanded(
          child: FutureBuilder<List<ReportItem>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) return const AppListSkeleton();
              if (snap.hasError) return AppErrorState(message: AppErrors.message(snap.error!), onRetry: _reload);
              final list = snap.data ?? [];
              if (list.isEmpty) return const AppEmptyState(icon: Icons.assignment_outlined, title: 'Tidak ada data', subtitle: 'Tidak ada data pada rentang dan filter ini.');
              final hadir = list.where((e) => e.status == AttendanceStatus.hadir).length;
              final terlambat = list.where((e) => e.status == AttendanceStatus.terlambat).length;
              final belumCheckout = list.where((e) => e.status == AttendanceStatus.belumCheckout).length;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpacing.pagePadding, 0, AppSpacing.pagePadding, AppSpacing.s12),
                    child: SizedBox(
                      height: 104,
                      child: Row(
                        children: [
                          Expanded(child: AppStatCard(label: 'Hadir', value: hadir, color: AppColors.success, icon: Icons.check_circle_rounded)),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(child: AppStatCard(label: 'Terlambat', value: terlambat, color: AppColors.warning, icon: Icons.schedule_rounded)),
                          const SizedBox(width: AppSpacing.s8),
                          Expanded(child: AppStatCard(label: 'Blm Checkout', value: belumCheckout, color: AppColors.info, icon: Icons.work_history_rounded)),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () async => _reload(),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(AppSpacing.pagePadding, 0, AppSpacing.pagePadding, 80),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s8),
                        itemBuilder: (_, i) => _ReportTile(item: list[i]),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _ReportTile extends StatelessWidget {
  const _ReportTile({required this.item});
  final ReportItem item;
  String _fmt(String? iso) {
    if (iso == null) return '-';
    try {
      return DateFormat('HH:mm').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final shiftLabel = item.shiftName ?? '-';
    final shiftTime = item.shiftStart != null ? '(${item.shiftStart}-${item.shiftEnd})' : '';
    final timeLine = StringBuffer('in ${_fmt(item.checkInAt)} / out ${_fmt(item.checkOutAt)}');
    if (item.overtimeMinutes > 0) timeLine.write(' (+${item.overtimeMinutes}m)');
    return AppListItem(
      title: item.employeeName,
      meta: [
        '${item.employeeCode} • ${item.date}',
        '$shiftLabel $shiftTime',
        timeLine.toString(),
      ],
      avatarIcon: Icons.person_rounded,
      onTap: () => context.push('/admin/reports/${item.id}'),
      badge: AppStatusChip.attendance(item.status, compact: true),
    );
  }
}
