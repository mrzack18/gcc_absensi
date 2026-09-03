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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSV tersimpan: ${file.path}'), duration: const Duration(seconds: 6)),
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export gagal: $e')));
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
                  label: const Text('Pegawai', style: TextStyle(fontSize: 11)),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() => _employeeId = null);
                    _reload();
                  },
                ),
              if (_shiftId != null)
                Chip(
                  label: const Text('Shift', style: TextStyle(fontSize: 11)),
                  deleteIcon: const Icon(Icons.close, size: 14),
                  onDeleted: () {
                    setState(() => _shiftId = null);
                    _reload();
                  },
                ),
              if (_status != null)
                Chip(
                  label: Text(_status!, style: const TextStyle(fontSize: 11)),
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
              if (snap.hasError) return AppErrorState(message: snap.error.toString(), onRetry: _reload);
              final list = snap.data ?? [];
              if (list.isEmpty) return const AppEmptyState(icon: Icons.assignment_outlined, title: 'Tidak ada data', subtitle: 'Tidak ada data pada rentang dan filter ini.');
              return RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async => _reload(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s16, 0, AppSpacing.s16, 80),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.s8),
                  itemBuilder: (_, i) => _ReportTile(item: list[i]),
                ),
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
    return Material(
      color: AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.r12), side: const BorderSide(color: AppColors.outlineVariant)),
      child: InkWell(
        onTap: () => context.push('/admin/reports/${item.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s12),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(AppSpacing.r12)),
              child: const Icon(Icons.person_rounded, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item.employeeName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                Text('${item.employeeCode} - ${item.date}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text('$shiftLabel $shiftTime', style: const TextStyle(fontSize: 11, color: AppColors.textTertiary)),
                const SizedBox(height: 6),
                Row(children: [
                  AppStatusChip.attendance(item.status, compact: true),
                  const SizedBox(width: AppSpacing.s8),
                  Text('in ${_fmt(item.checkInAt)} / out ${_fmt(item.checkOutAt)}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  if (item.overtimeMinutes > 0)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: AppColors.orangeBg, borderRadius: BorderRadius.circular(AppSpacing.rFull)),
                        child: Text('+${item.overtimeMinutes}m', style: const TextStyle(fontSize: 10, color: AppColors.orangeFg, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
