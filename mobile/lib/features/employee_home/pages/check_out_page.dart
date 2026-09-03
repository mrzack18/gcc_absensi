import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
  final _reportCtl = TextEditingController();
  Position? _pos;
  XFile? _photo;
  bool _busy = false;
  String? _error;
  int _step = 0;

  static const _labels = ['Checklist', 'Lokasi', 'Foto', 'Konfirmasi'];

  @override
  void initState() {
    super.initState();
    _bundle = ref.read(attendanceRepositoryProvider).today();
  }

  @override
  void dispose() {
    _reportCtl.dispose();
    super.dispose();
  }

  Future<void> _loadLocation() async {
    setState(() => _error = null);
    try {
      final p = await _location.getCurrent();
      setState(() => _pos = p);
    } catch (e) {
      setState(() => _error = AppErrors.message(e));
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
      setState(() => _error = 'Gagal membuka kamera: ${AppErrors.message(e)}');
    }
  }

  Future<void> _submit(TodayBundle bundle) async {
    if (_pos == null) {
      setState(() => _error = 'Lokasi belum tersedia. Tekan refresh.');
      return;
    }
    if (_photo == null) {
      setState(() => _error = 'Ambil foto dulu.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(attendanceRepositoryProvider).checkOut(
            photoPath: _photo!.path,
            lat: _pos!.latitude,
            lng: _pos!.longitude,
            checkedItemIds: bundle.activeChecklists
                .where((it) => _checked[it.id] == true)
                .map((it) => it.id)
                .toList(),
            workReport: _reportCtl.text.trim().isNotEmpty ? _reportCtl.text.trim() : null,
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

  void _nextStep(TodayBundle bundle) {
    setState(() => _error = null);

    // Step 0: Checklist — validasi semua tercentang
    if (_step == 0) {
      final missing = bundle.activeChecklists
          .where((it) => _checked[it.id] != true)
          .length;
      if (missing > 0) {
        setState(() =>
            _error = '$missing item checklist belum dicentang. Selesaikan semua terlebih dahulu.');
        return;
      }
      // Mulai ambil lokasi di background saat pindah ke step 1
      if (_pos == null) _loadLocation();
    }

    // Step 1: Lokasi — validasi lokasi sudah ada
    if (_step == 1 && _pos == null) {
      setState(() =>
          _error = 'Tunggu hingga lokasi berhasil diambil, atau tekan refresh.');
      return;
    }

    // Step 2: Foto — validasi foto sudah diambil
    if (_step == 2 && _photo == null) {
      setState(() => _error = 'Ambil foto selfie terlebih dahulu.');
      return;
    }

    setState(() => _step = (_step + 1).clamp(0, 3));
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
            return AppErrorState(
              message: snap.error.toString(),
              onRetry: () => setState(
                  () => _bundle = ref.read(attendanceRepositoryProvider).today()),
            );
          }
          final bundle = snap.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding, AppSpacing.s12, AppSpacing.pagePadding, 0),
                child: AppStepper(labels: _labels, current: _step),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween(
                      begin: const Offset(0.08, 0),
                      end: Offset.zero,
                    ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutQuad)),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _buildStep(bundle),
                  ),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.pagePadding),
                  child: _buildNavBar(bundle),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStep(TodayBundle bundle) {
    switch (_step) {
      case 0:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _ChecklistStep(
              items: bundle.activeChecklists,
              checked: _checked,
              onChanged: (id, v) => setState(() => _checked[id] = v ?? false),
            ),
            const SizedBox(height: AppSpacing.s12),
            _WorkReportCard(controller: _reportCtl),
            _errorBox(),
          ],
        );
      case 1:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _LocationStep(
                position: _pos, error: _error, onRetry: _loadLocation),
            _errorBox(),
          ],
        );
      case 2:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _PhotoStep(photo: _photo, onTake: _takePhoto),
            _errorBox(),
          ],
        );
      default:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _ConfirmStep(
              bundle: bundle,
              checked: _checked,
              photo: _photo,
              position: _pos,
              workReport: _reportCtl.text.trim(),
              onRefreshLocation: _loadLocation,
            ),
            _errorBox(),
          ],
        );
    }
  }

  Widget _errorBox() {
    if (_error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.s16),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(AppSpacing.r16),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 18, color: AppColors.error),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.errorFg,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ).animate().shake(duration: 400.ms, hz: 3),
    );
  }

  Widget _buildNavBar(TodayBundle bundle) {
    final isLast = _step == 3;
    return Row(
      children: [
        if (_step > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _step--;
                        _error = null;
                      }),
              child: const Text('Kembali'),
            ),
          ),
        if (_step > 0) const SizedBox(width: AppSpacing.s12),
        Expanded(
          flex: 2,
          child: isLast
              ? FilledButton.icon(
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.logout_rounded, size: 18),
                  label: Text(_busy ? 'Mengirim...' : 'Kirim Check-out'),
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.orange),
                  onPressed: _busy ? null : () => _submit(bundle),
                )
              : FilledButton(
                  onPressed: () => _nextStep(bundle),
                  style: FilledButton.styleFrom(
                      backgroundColor: AppColors.orange),
                  child: const Text('Lanjut'),
                ),
        ),
      ],
    );
  }
}

// ─── Step 0: Checklist ────────────────────────────────────────────────────────

class _ChecklistStep extends StatelessWidget {
  const _ChecklistStep({
    required this.items,
    required this.checked,
    required this.onChanged,
  });
  final List<ChecklistItemLite> items;
  final Map<int, bool> checked;
  final void Function(int id, bool? value) onChanged;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final doneCount = checked.values.where((v) => v).length;
    final total = items.length;
    final allDone = total > 0 && doneCount == total;

    return AppSectionCard(
      title: 'Checklist Wajib',
      icon: Icons.checklist_rounded,
      trailing: AnimatedContainer(
        duration: 300.ms,
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: allDone ? AppColors.successBg : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppSpacing.rFull),
        ),
        child: Text(
          '$doneCount/$total',
          style: tt.labelMedium?.copyWith(
            color: allDone
                ? AppColors.successFg
                : AppColors.textSecondary,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: items.isEmpty
          ? Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s8),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(AppSpacing.r8),
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 18),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text('Tidak ada checklist untuk shift ini.',
                      style: tt.bodyMedium),
                ),
              ],
            )
          : Column(
              children: items.asMap().entries.map((entry) {
                final i = entry.key;
                final it = entry.value;
                final isChecked = checked[it.id] ?? false;
                return Padding(
                  padding: EdgeInsets.only(
                      bottom: i < items.length - 1 ? AppSpacing.s8 : 0),
                  child: AnimatedContainer(
                    duration: 200.ms,
                    decoration: BoxDecoration(
                      color: isChecked
                          ? AppColors.successBg
                          : AppColors.surfaceVariant,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.r12),
                      border: Border.all(
                        color: isChecked
                            ? AppColors.success.withValues(alpha: 0.3)
                            : AppColors.outlineVariant,
                        width: 0.8,
                      ),
                    ),
                    child: CheckboxListTile(
                      dense: true,
                      value: isChecked,
                      activeColor: AppColors.success,
                      checkColor: Colors.white,
                      title: Text(
                        it.title,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: isChecked
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isChecked
                              ? AppColors.successFg
                              : AppColors.textPrimary,
                          decoration:
                              isChecked ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.success,
                        ),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.s12),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.r12)),
                      onChanged: (v) => onChanged(it.id, v),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

// ─── Step 1: Lokasi ───────────────────────────────────────────────────────────

class _LocationStep extends StatelessWidget {
  const _LocationStep({this.position, this.error, required this.onRetry});
  final Position? position;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final accuracyGood = position != null && position!.accuracy <= 30;

    return AppSectionCard(
      title: 'Lokasi Anda',
      icon: Icons.location_on_rounded,
      trailing: IconButton(
        icon: const Icon(Icons.refresh_rounded, size: 18),
        onPressed: onRetry,
        tooltip: 'Muat ulang lokasi',
        style: IconButton.styleFrom(
            backgroundColor: AppColors.surfaceVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null && position == null)
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s8),
                  decoration: BoxDecoration(
                    color: AppColors.errorBg,
                    borderRadius: BorderRadius.circular(AppSpacing.r8),
                  ),
                  child: const Icon(Icons.location_off_rounded,
                      color: AppColors.error, size: 18),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(error!,
                      style: tt.bodySmall
                          ?.copyWith(color: AppColors.error)),
                ),
              ],
            )
          else if (position == null)
            Row(children: [
              const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: AppSpacing.s12),
              Text('Mengambil lokasi GPS...', style: tt.bodyMedium),
            ])
          else ...[
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accuracyGood
                    ? AppColors.successBg
                    : AppColors.warningBg,
                borderRadius: BorderRadius.circular(AppSpacing.rFull),
              ),
              child: Text(
                accuracyGood
                    ? '✓ Akurasi baik  ±${position!.accuracy.toStringAsFixed(0)} m'
                    : '⚠ Akurasi rendah  ±${position!.accuracy.toStringAsFixed(0)} m',
                style: tt.labelSmall?.copyWith(
                  color: accuracyGood
                      ? AppColors.successFg
                      : AppColors.warningFg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s16),
            _locRow(context, 'Latitude',
                position!.latitude.toStringAsFixed(6)),
            const SizedBox(height: AppSpacing.s8),
            _locRow(context, 'Longitude',
                position!.longitude.toStringAsFixed(6)),
          ],
        ],
      ),
    );
  }

  Widget _locRow(BuildContext ctx, String label, String value) {
    final tt = Theme.of(ctx).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label,
              style:
                  tt.bodySmall?.copyWith(color: AppColors.textSecondary)),
        ),
        Expanded(
          child: Text(
            value,
            style: tt.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }
}

// ─── Step 2: Foto ─────────────────────────────────────────────────────────────

class _PhotoStep extends StatelessWidget {
  const _PhotoStep({this.photo, required this.onTake});
  final XFile? photo;
  final VoidCallback onTake;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return AppSectionCard(
      title: 'Foto Selfie',
      icon: Icons.photo_camera_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ambil foto selfie langsung dari kamera. Foto dari galeri tidak diterima.',
            style: tt.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s16),
          if (photo == null)
            GestureDetector(
              onTap: onTake,
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppSpacing.r16),
                    border: Border.all(color: AppColors.outlineVariant),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: AppColors.orange.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            size: 30, color: AppColors.orange),
                      ),
                      const SizedBox(height: AppSpacing.s12),
                      Text('Ketuk untuk membuka kamera',
                          style: tt.bodySmall?.copyWith(
                              color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ),
            )
          else
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.r16),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child:
                        Image.file(File(photo!.path), fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  top: AppSpacing.s8,
                  right: AppSpacing.s8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.r8),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.cameraswitch_rounded,
                          color: Colors.white, size: 20),
                      onPressed: onTake,
                      tooltip: 'Ambil ulang',
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: AppSpacing.s12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: Icon(
                  photo == null
                      ? Icons.camera_alt_rounded
                      : Icons.cameraswitch_rounded,
                  size: 18),
              label:
                  Text(photo == null ? 'Buka Kamera' : 'Ambil Ulang'),
              onPressed: onTake,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Step 3: Konfirmasi ───────────────────────────────────────────────────────

class _ConfirmStep extends StatelessWidget {
  const _ConfirmStep({
    required this.bundle,
    required this.checked,
    required this.photo,
    required this.position,
    required this.workReport,
    required this.onRefreshLocation,
  });
  final TodayBundle bundle;
  final Map<int, bool> checked;
  final XFile? photo;
  final Position? position;
  final String workReport;
  final VoidCallback onRefreshLocation;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final doneCount = checked.values.where((v) => v).length;
    final total = bundle.activeChecklists.length;
    final accuracyGood = position != null && position!.accuracy <= 30;

    return Column(
      children: [
        // Foto
        AppSectionCard(
          title: 'Foto',
          icon: Icons.photo_camera_rounded,
          child: photo != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.r12),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child:
                        Image.file(File(photo!.path), fit: BoxFit.cover),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.s12),
        // Checklist summary
        if (total > 0) ...[
          AppSectionCard(
            title: 'Checklist',
            icon: Icons.checklist_rounded,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.s8),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(AppSpacing.r8),
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: AppColors.success, size: 18),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(
                    '$doneCount dari $total item selesai',
                    style: tt.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
        // Laporan Kerja
        if (workReport.isNotEmpty) ...[
          AppSectionCard(
            title: 'Laporan Kerja',
            icon: Icons.edit_note_rounded,
            child: Text(
              workReport,
              style: tt.bodyMedium?.copyWith(height: 1.6),
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
        ],
        // Lokasi
        AppSectionCard(
          title: 'Lokasi',
          icon: Icons.location_on_rounded,
          trailing: IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 18),
            onPressed: onRefreshLocation,
            style: IconButton.styleFrom(
                backgroundColor: AppColors.surfaceVariant),
          ),
          child: position == null
              ? Row(children: [
                  const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: AppSpacing.s12),
                  Text('Mengambil lokasi...', style: tt.bodyMedium),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row(context, 'Latitude',
                        position!.latitude.toStringAsFixed(6)),
                    const SizedBox(height: AppSpacing.s8),
                    _row(context, 'Longitude',
                        position!.longitude.toStringAsFixed(6)),
                    const SizedBox(height: AppSpacing.s8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: accuracyGood
                            ? AppColors.successBg
                            : AppColors.warningBg,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.rFull),
                      ),
                      child: Text(
                        accuracyGood
                            ? '✓ Akurasi baik  ±${position!.accuracy.toStringAsFixed(0)} m'
                            : '⚠ Akurasi rendah  ±${position!.accuracy.toStringAsFixed(0)} m',
                        style: tt.labelSmall?.copyWith(
                          color: accuracyGood
                              ? AppColors.successFg
                              : AppColors.warningFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _row(BuildContext ctx, String label, String value) {
    final tt = Theme.of(ctx).textTheme;
    return Row(
      children: [
        SizedBox(
          width: 72,
          child: Text(label,
              style: tt.bodySmall
                  ?.copyWith(color: AppColors.textSecondary)),
        ),
        Expanded(
          child: Text(
            value,
            style: tt.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ),
      ],
    );
  }
}

// ─── Work Report Card ──────────────────────────────────────────────────────────

class _WorkReportCard extends StatelessWidget {
  const _WorkReportCard({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return AppSectionCard(
      title: 'Laporan Kerja',
      icon: Icons.edit_note_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tuliskan ringkasan pekerjaan yang Anda selesaikan hari ini.',
            style: tt.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s12),
          TextFormField(
            controller: controller,
            maxLines: 5,
            minLines: 3,
            textInputAction: TextInputAction.newline,
            keyboardType: TextInputType.multiline,
            decoration: InputDecoration(
              hintText: 'Contoh: Menyelesaikan laporan bulanan, rapat tim, input data pelanggan...',
              hintStyle: tt.bodySmall?.copyWith(color: AppColors.textTertiary),
              alignLabelWithHint: true,
              contentPadding: const EdgeInsets.all(AppSpacing.s16),
            ),
          ),
        ],
      ),
    );
  }
}
