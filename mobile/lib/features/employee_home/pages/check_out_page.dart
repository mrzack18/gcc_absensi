import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_errors.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_stepper.dart';
import '../../../data/models/attendance.dart';
import '../../../data/repositories/attendance_repository.dart';

class CheckOutPage extends ConsumerStatefulWidget {
  const CheckOutPage({super.key});

  @override
  ConsumerState<CheckOutPage> createState() => _CheckOutPageState();
}

class _CheckOutPageState extends ConsumerState<CheckOutPage> {
  final _location = LocationService();
  final _picker = ImagePicker();

  late Future<TodayBundle> _bundle;
  final Map<int, bool> _checked = {};
  Position? _pos;
  XFile? _photo;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bundle = ref.read(attendanceRepositoryProvider).today();
    _loadLocation();
  }

  Future<void> _loadLocation() async {
    setState(() => _error = null);
    try {
      final p = await _location.getCurrent();
      setState(() => _pos = p);
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  Future<void> _takePhoto() async {
    setState(() => _error = null);
    try {
      final x = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.rear,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (x != null) setState(() => _photo = x);
    } catch (e) {
      setState(() => _error = 'Gagal membuka kamera: $e');
    }
  }

  Future<void> _submit(TodayBundle bundle) async {
    if (_pos == null) {
      setState(() => _error = 'Lokasi belum tersedia.');
      return;
    }
    if (_photo == null) {
      setState(() => _error = 'Ambil foto dulu.');
      return;
    }
    final missing = bundle.activeChecklists.where((it) => _checked[it.id] != true).toList();
    if (missing.isNotEmpty) {
      setState(() => _error = 'Centang semua checklist dulu (${missing.length} belum dicentang).');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(attendanceRepositoryProvider).checkOut(
            photoPath: _photo!.path,
            lat: _pos!.latitude,
            lng: _pos!.longitude,
            checkedItemIds: bundle.activeChecklists.where((it) => _checked[it.id] == true).map((it) => it.id).toList(),
          );
      if (!mounted) return;
      AppSnackbar.success(context, 'Check-out berhasil');
      Navigator.of(context).pop(true);
    } catch (e) {
      setState(() {
        _error = AppErrors.message(e);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check-out')),
      body: FutureBuilder<TodayBundle>(
        future: _bundle,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const AppLoadingCenter();
          }
          if (snap.hasError) {
            return AppErrorState(message: snap.error.toString(), onRetry: () => setState(() => _bundle = ref.read(attendanceRepositoryProvider).today()));
          }
          final bundle = snap.data!;
          final done = bundle.activeChecklists.isEmpty ? true : bundle.activeChecklists.every((e) => _checked[e.id] == true);
          final checkedCount = _checked.values.where((v) => v).length;
          final currentStep = !done ? 0 : (_pos == null ? 1 : (_photo == null ? 2 : 3));

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.s12, AppSpacing.pagePadding, 0),
                child: AppStepper(
                  labels: const ['Checklist', 'Lokasi', 'Foto', 'Kirim'],
                  current: currentStep,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.pagePadding),
                  children: [
                    _ChecklistCard(
                      items: bundle.activeChecklists,
                      checked: _checked,
                      onChanged: (id, v) => setState(() => _checked[id] = v ?? false),
                    ),
                    const SizedBox(height: AppSpacing.s12),
                    _LocationCard(position: _pos, error: null, onRetry: _loadLocation),
                    const SizedBox(height: AppSpacing.s12),
                    _PhotoCard(photo: _photo, onTake: _takePhoto),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.s12),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.cardPadding),
                        decoration: BoxDecoration(
                          color: AppColors.errorBg,
                          borderRadius: BorderRadius.circular(AppSpacing.r16),
                          border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline, size: 18, color: AppColors.error),
                            const SizedBox(width: AppSpacing.s8),
                            Expanded(child: Text(_error!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.errorFg, fontWeight: FontWeight.w500))),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.s8),
                    // Checklist completion hint
                    if (!done && bundle.activeChecklists.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: AppSpacing.s8),
                        decoration: BoxDecoration(
                          color: AppColors.warningBg,
                          borderRadius: BorderRadius.circular(AppSpacing.r12),
                        ),
                        child: Text(
                          '$checkedCount/${bundle.activeChecklists.length} checklist selesai — selesaikan semua untuk check-out',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.warningFg, fontWeight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.pagePadding),
                  child: FilledButton.icon(
                    icon: _busy
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.logout_rounded, size: 18),
                    label: Text(_busy ? 'Mengirim...' : 'Kirim Check-out'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.orange),
                    onPressed: _busy ? null : () => _submit(bundle),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  const _ChecklistCard({required this.items, required this.checked, required this.onChanged});
  final List<ChecklistItemLite> items;
  final Map<int, bool> checked;
  final void Function(int id, bool? value) onChanged;

  @override
  Widget build(BuildContext context) {
    final done = checked.values.where((v) => v).length;
    return AppSectionCard(
      title: 'Checklist Wajib',
      icon: Icons.checklist_rounded,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: done == items.length && items.isNotEmpty ? AppColors.successBg : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppSpacing.rFull),
          border: Border.all(color: done == items.length && items.isNotEmpty ? AppColors.success.withValues(alpha: 0.2) : AppColors.border),
        ),
        child: Text('$done/${items.length}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: done == items.length && items.isNotEmpty ? AppColors.successFg : AppColors.textSecondary,
                fontWeight: FontWeight.w700)),
      ),
      child: items.isEmpty
          ? Text('Tidak ada checklist aktif.', style: Theme.of(context).textTheme.bodyMedium)
          : Column(
              children: items.map((it) {
                final isChecked = checked[it.id] ?? false;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s8),
                  child: Material(
                    color: isChecked ? AppColors.successBg.withValues(alpha: 0.6) : AppColors.surfaceVariant,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppSpacing.r16),
                      side: BorderSide(color: isChecked ? AppColors.success.withValues(alpha: 0.2) : AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CheckboxListTile(
                      dense: true,
                      value: isChecked,
                      activeColor: AppColors.success,
                      title: Text(it.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: isChecked ? FontWeight.w600 : FontWeight.w400, decoration: isChecked ? null : TextDecoration.none)),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                      onChanged: (v) => onChanged(it.id, v),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({this.position, this.error, required this.onRetry});
  final Position? position;
  final String? error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Lokasi Anda',
      icon: Icons.location_on_rounded,
      trailing: IconButton(
        icon: const Icon(Icons.refresh_rounded, size: 18),
        onPressed: onRetry,
        style: IconButton.styleFrom(backgroundColor: AppColors.surfaceVariant),
      ),
      child: error != null && position == null
          ? Text(error!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.error))
          : position == null
              ? Row(children: [
                  const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: AppSpacing.s12),
                  Text('Mengambil lokasi...', style: Theme.of(context).textTheme.bodyMedium),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Lat ${position!.latitude.toStringAsFixed(6)}', style: Theme.of(context).textTheme.titleSmall),
                    Text('Lng ${position!.longitude.toStringAsFixed(6)}', style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 4),
                    Text('Akurasi ±${position!.accuracy.toStringAsFixed(0)} m',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({this.photo, required this.onTake});
  final XFile? photo;
  final VoidCallback onTake;
  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Foto Selfie',
      icon: Icons.photo_camera_rounded,
      child: Column(
        children: [
          if (photo == null)
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.r16),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppSpacing.rFull)),
                      child: const Icon(Icons.image_outlined, size: 28, color: AppColors.textTertiary),
                    ),
                    const SizedBox(height: AppSpacing.s8),
                    Text('Belum ada foto', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.r16),
              child: AspectRatio(aspectRatio: 4 / 3, child: Image.file(File(photo!.path), fit: BoxFit.cover)),
            ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: Icon(photo == null ? Icons.camera_alt_rounded : Icons.cameraswitch_rounded, size: 18),
              label: Text(photo == null ? 'Ambil Foto' : 'Ambil Ulang'),
              onPressed: onTake,
            ),
          ),
        ],
      ),
    );
  }
}
