import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/location_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_snackbar.dart';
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
        _error = e.toString();
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = _pos != null && _photo != null ? 1.0 : (_pos != null || _photo != null ? 0.5 : 0.2);
    return Scaffold(
      appBar: AppBar(title: const Text('Check-in')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12, AppSpacing.s16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: step,
                          minHeight: 4,
                          backgroundColor: AppColors.outlineVariant,
                          valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    Text('${(step * 100).toInt()}%', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: AppSpacing.s8),
                Text('1. Lokasi  •  2. Foto  •  3. Kirim',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              children: [
                _LocationCard(position: _pos, error: _error, onRetry: _loadLocation),
                const SizedBox(height: AppSpacing.s12),
                _PhotoCard(photo: _photo, onTake: _takePhoto),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.s12),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.s12),
                    decoration: BoxDecoration(
                      color: AppColors.errorBg,
                      borderRadius: BorderRadius.circular(AppSpacing.r12),
                      border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline, size: 18, color: AppColors.error),
                        const SizedBox(width: AppSpacing.s8),
                        Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.errorFg, fontSize: 13))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: FilledButton.icon(
                icon: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded, size: 18),
                label: Text(_busy ? 'Mengirim...' : 'Kirim Check-in'),
                onPressed: _busy ? null : _submit,
              ),
            ),
          ),
        ],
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
            Text(error!, style: const TextStyle(color: AppColors.error, fontSize: 13))
          else if (position == null)
            const Row(children: [
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: AppSpacing.s12),
              Text('Mengambil lokasi...', style: TextStyle(color: AppColors.textSecondary)),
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
                    style: TextStyle(
                      color: accuracyGood ? AppColors.successFg : AppColors.warningFg,
                      fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text('±${position!.accuracy.toStringAsFixed(0)} m',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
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
          SizedBox(width: 80, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]))),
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
                  borderRadius: BorderRadius.circular(AppSpacing.r12),
                  border: Border.all(color: AppColors.outlineVariant, style: BorderStyle.solid),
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
                    const Text('Belum ada foto', style: TextStyle(color: AppColors.textTertiary, fontSize: 13)),
                  ],
                ),
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.r12),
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
