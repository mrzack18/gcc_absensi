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
import '../../../core/widgets/app_stepper.dart';
import '../../../data/repositories/attendance_repository.dart';

class CheckInPage extends ConsumerStatefulWidget {
  const CheckInPage({super.key});

  @override
  ConsumerState<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends ConsumerState<CheckInPage> {
  final _location = LocationService();
  final _picker = ImagePicker();

  Position? _pos;
  XFile? _photo;
  bool _busy = false;
  String? _error;
  int _step = 0;

  static const _labels = ['Lokasi', 'Foto', 'Konfirmasi'];

  @override
  void initState() {
    super.initState();
    _loadLocation();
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

  Future<void> _submit() async {
    if (_pos == null) {
      setState(() => _error = 'Lokasi belum tersedia. Tekan "Coba lagi".');
      return;
    }
    if (_photo == null) {
      setState(() => _error = 'Ambil foto dulu.');
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(attendanceRepositoryProvider).checkIn(
            photoPath: _photo!.path,
            lat: _pos!.latitude,
            lng: _pos!.longitude,
          );
      if (!mounted) return;
      AppSnackbar.success(context, 'Check-in berhasil');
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
      appBar: AppBar(title: const Text('Check-in')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.pagePadding, AppSpacing.s12, AppSpacing.pagePadding, 0),
            child: AppStepper(
              labels: _labels,
              current: _step,
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) => SlideTransition(
                position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              ),
              child: KeyedSubtree(
                key: ValueKey(_step),
                child: _buildStep(),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.pagePadding),
              child: _buildNavBar(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _LocationCard(position: _pos, error: _error, onRetry: _loadLocation),
            _errorBox(),
          ],
        );
      case 1:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _PhotoCard(photo: _photo, onTake: _takePhoto),
            _errorBox(),
          ],
        );
      default:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            AppSectionCard(
              title: 'Ringkasan',
              icon: Icons.fact_check_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _summaryRow('Lokasi',
                      '${_pos!.latitude.toStringAsFixed(6)}, ${_pos!.longitude.toStringAsFixed(6)}'),
                  _summaryRow('Akurasi', '±${_pos!.accuracy.toStringAsFixed(0)} m'),
                  const SizedBox(height: AppSpacing.s12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.r16),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.file(File(_photo!.path), fit: BoxFit.cover),
                    ),
                  ),
                ],
              ),
            ),
            _errorBox(),
          ],
        );
    }
  }

  Widget _summaryRow(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 80, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
            Expanded(child: Text(value, style: Theme.of(context).textTheme.titleSmall)),
          ],
        ),
      );

  Widget _errorBox() {
    if (_error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s12),
      child: Container(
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
    );
  }

  Widget _buildNavBar() {
    if (_step == 2) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _busy ? null : () => setState(() => _step = 1),
              child: const Text('Kembali'),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            flex: 2,
            child: FilledButton.icon(
              icon: _busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_busy ? 'Mengirim...' : 'Kirim Check-in'),
              onPressed: _busy ? null : _submit,
            ),
          ),
        ],
      );
    }
    final canNext = _step == 0 ? _pos != null : _photo != null;
    return Row(
      children: [
        if (_step > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: () => setState(() => _step = _step - 1),
              child: const Text('Kembali'),
            ),
          ),
        if (_step > 0) const SizedBox(width: AppSpacing.s12),
        Expanded(
          flex: 2,
          child: FilledButton(
            onPressed: canNext ? () => setState(() => _step = _step + 1) : null,
            child: const Text('Lanjut'),
          ),
        ),
      ],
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
    final accuracyGood = position != null && position!.accuracy <= 30;
    return AppSectionCard(
      title: 'Lokasi Anda',
      icon: Icons.location_on_rounded,
      trailing: IconButton(
        icon: const Icon(Icons.refresh_rounded, size: 18),
        onPressed: onRetry,
        tooltip: 'Muat ulang lokasi',
        style: IconButton.styleFrom(backgroundColor: AppColors.surfaceVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null && position == null)
            Text(error!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.error))
          else if (position == null)
            Row(children: [
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: AppSpacing.s12),
              Text('Mengambil lokasi...', style: Theme.of(context).textTheme.bodyMedium),
            ])
          else ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: accuracyGood ? AppColors.successBg : AppColors.warningBg,
                    borderRadius: BorderRadius.circular(AppSpacing.rFull),
                  ),
                  child: Text(
                    accuracyGood ? 'Akurasi baik' : 'Akurasi rendah',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: accuracyGood ? AppColors.successFg : AppColors.warningFg,
                      fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text('±${position!.accuracy.toStringAsFixed(0)} m',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: AppSpacing.s12),
            _locRow('Latitude', position!.latitude.toStringAsFixed(6)),
            const SizedBox(height: AppSpacing.s8),
            _locRow('Longitude', position!.longitude.toStringAsFixed(6)),
          ],
        ],
      ),
    );
  }

  Widget _locRow(String label, String value) => Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()]))),
        ],
      );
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Ambil foto selfie langsung dari kamera. Foto dari galeri tidak akan diterima.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.s12),
          if (photo == null)
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppSpacing.r16),
                  border: Border.all(color: AppColors.border, style: BorderStyle.solid),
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
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: Image.file(File(photo!.path), fit: BoxFit.cover),
              ),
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
