import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_states.dart';
import '../../../data/repositories/shift_repository.dart';
import '../widgets/admin_drawer.dart';

class ShiftListPage extends ConsumerStatefulWidget {
  const ShiftListPage({super.key});
  @override
  ConsumerState<ShiftListPage> createState() => _ShiftListPageState();
}

class _ShiftListPageState extends ConsumerState<ShiftListPage> {
  late Future<List<dynamic>> _future;
  int _version = 0;
  @override
  void initState() { super.initState(); _future = _load(); }
  Future<List<dynamic>> _load() => ref.read(shiftRepositoryProvider).list();
  void _reload() { _version++; final f = _load(); setState((){ _future = f; }); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AdminDrawer(),
      appBar: AppBar(
        title: const Text('Kelola Shift'),
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _reload)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context).then((c) { if (c == true) _reload(); }),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Shift'),
      ),
      body: FutureBuilder(
        key: ValueKey(_version),
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) return const AppListSkeleton();
          if (snap.hasError) return AppErrorState(message: snap.error.toString(), onRetry: _reload);
          final list = snap.data as List;
          if (list.isEmpty) {
            return AppEmptyState(
              icon: Icons.schedule_rounded,
              title: 'Belum ada shift',
              subtitle: 'Tambahkan shift kerja untuk penjadwalan pegawai.',
              actionLabel: 'Tambah Shift',
              onAction: () => _openForm(context).then((c) { if (c == true) _reload(); }),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            color: AppColors.primary,
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.s16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.s12),
              itemBuilder: (_, i) {
                final s = list[i];
                final isActive = s.isActive as bool;
                return Material(
                  color: AppColors.surfaceContainer,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.r12), side: const BorderSide(color: AppColors.outlineVariant)),
                  child: InkWell(
                    onTap: () => _openForm(context, existing: s).then((c){ if(c==true) _reload();}),
                    borderRadius: BorderRadius.circular(AppSpacing.r12),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.s12),
                      child: Row(children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(color: isActive ? AppColors.primaryContainer : AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.r12)),
                          child: Icon(Icons.schedule_rounded, color: isActive ? AppColors.primary : AppColors.textTertiary, size: 22),
                        ),
                        const SizedBox(width: AppSpacing.s12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(s.name as String, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                          const SizedBox(height: 2),
                          Text('${s.startTime} – ${s.endTime} • toleransi ${s.lateToleranceMin}m', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ])),
                        const SizedBox(width: AppSpacing.s8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: isActive ? AppColors.successBg : AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.rFull), border: Border.all(color: isActive ? AppColors.success.withValues(alpha: 0.2) : AppColors.outlineVariant)),
                          child: Text(isActive ? 'Aktif' : 'Nonaktif', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isActive ? AppColors.successFg : AppColors.textSecondary)),
                        ),
                      ]),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

Future<bool?> _openForm(BuildContext context, {dynamic existing}) => showDialog<bool>(context: context, builder: (_) => _ShiftFormDialog(existing: existing));

class _ShiftFormDialog extends ConsumerStatefulWidget {
  const _ShiftFormDialog({this.existing});
  final dynamic existing;
  @override
  ConsumerState<_ShiftFormDialog> createState() => _ShiftFormDialogState();
}

class _ShiftFormDialogState extends ConsumerState<_ShiftFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 16, minute: 0);
  int _tolerance = 15;
  bool _active = true;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _name = TextEditingController(text: e?.name ?? '');
    if (e != null) { _start = _parse(e.startTime as String); _end = _parse(e.endTime as String); _tolerance = e.lateToleranceMin as int; _active = e.isActive as bool; }
  }
  @override void dispose() { _name.dispose(); super.dispose(); }
  TimeOfDay _parse(String hhmm) { final p = hhmm.split(':'); return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1])); }
  String _fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2,'0')}:${t.minute.toString().padLeft(2,'0')}';
  Future<void> _pick(bool start) async {
    final picked = await showTimePicker(context: context, initialTime: start ? _start : _end);
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final body = {'name': _name.text.trim(), 'start_time': _fmt(_start), 'end_time': _fmt(_end), 'late_tolerance_min': _tolerance, 'is_active': _active};
    try {
      final repo = ref.read(shiftRepositoryProvider);
      if (widget.existing == null) await repo.create(body); else await repo.update(widget.existing.id as int, body);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'))); } finally { if (mounted) setState(()=>_saving=false); }
  }
  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Shift' : 'Tambah Shift'),
      content: Form(key: _formKey, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Nama shift', hintText: 'Contoh: Shift Pagi'), validator: (v)=>(v==null||v.trim().length<2)?'Minimal 2 karakter':null),
        const SizedBox(height: AppSpacing.s12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.login_rounded, size: 16), label: Text('Masuk ${_fmt(_start)}'), onPressed: ()=>_pick(true))),
          const SizedBox(width: AppSpacing.s8),
          Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.logout_rounded, size: 16), label: Text('Pulang ${_fmt(_end)}'), onPressed: ()=>_pick(false))),
        ]),
        const SizedBox(height: AppSpacing.s12),
        Row(children: [const Text('Toleransi:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(width: AppSpacing.s12), Expanded(child: Slider(value: _tolerance.toDouble(), min: 0, max: 60, divisions: 12, label: '$_tolerance m', activeColor: AppColors.primary, onChanged: (v)=>setState(()=>_tolerance=v.toInt()))), Text('${_tolerance}m', style: const TextStyle(fontWeight: FontWeight.w700))]),
        SwitchListTile(value: _active, onChanged: (v)=>setState(()=>_active=v), title: const Text('Aktif', style: TextStyle(fontWeight: FontWeight.w600)), contentPadding: EdgeInsets.zero, activeThumbColor: AppColors.primary),
      ]))),
      actions: [
        TextButton(onPressed: _saving?null:()=>Navigator.of(context).pop(false), child: const Text('Batal')),
        FilledButton(onPressed: _saving?null:_save, child: _saving?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2,color: Colors.white)):const Text('Simpan')),
      ],
    );
  }
}
