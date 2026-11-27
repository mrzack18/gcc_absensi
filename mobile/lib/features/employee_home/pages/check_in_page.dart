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

class CheckInPage extends ConsumerStatefulWidget {
  const CheckInPage({super.key});

  @override
  ConsumerState<CheckInPage> createState() => _CheckInPageState();
}

class _CheckInPageState extends ConsumerState<CheckInPage> {
  final _location = LocationService();
  final _picker = ImagePicker();

  late Future<TodayBundle> _bundle;
  Position? _pos;
  XFile? _photo;
  bool _busy = false;
  String? _error;
  int _step = 0;

  static const _labels = ['Info', 'Lokasi', 'Foto', 'Konfirmasi'];

  @override
  void initState() {
    super.initState();
    _bundle = ref.read(attendanceRepositoryProvider).today();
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
      setState(() => _error = 'Lokasi belum tersedia.');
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

  void _nextStep() {
    setState(() => _error = null);
    
    if (_step == 0) {
      // Otomatis load lokasi saat masuk ke step 1
      if (_pos == null) _loadLocation();
    }
    
    if (_step == 1 && _pos == null) {
      setState(() => _error = 'Tunggu hingga lokasi berhasil diambil, atau tekan refresh.');
      return;
    }
    if (_step == 2 && _photo == null) {
      setState(() => _error = 'Ambil foto selfie terlebih dahulu.');
      return;
    }
    
    setState(() => _step = (_step + 1).clamp(0, 3));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Check-in')),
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
                  child: _buildNavBar(),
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
            _InfoStep(bundle: bundle),
            _errorBox(),
          ],
        );
      case 1:
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            _LocationStep(position: _pos, error: _error, onRetry: _loadLocation),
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
              photo: _photo,
              position: _pos,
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
            const Icon(Icons.error_outline_rounded, size: 18, color: AppColors.error),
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

  Widget _buildNavBar() {
    final isLast = _step == 3;
    return Row(
      children: [
        if (_step > 0)
          Expanded(
            child: OutlinedButton(
              onPressed: _busy ? null : () => setState(() {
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
                      : const Icon(Icons.send_rounded, size: 18),
                  label: Text(_busy ? 'Mengirim...' : 'Kirim Check-in'),
                  onPressed: _busy ? null : _submit,
                )
              : FilledButton(
                  onPressed: _nextStep,
                  child: const Text('Lanjut'),
                ),
        ),
      ],
    );
  }
}

// ─── Step 0: Info Shift ───────────────────────────────────────────────────────

class _InfoStep extends StatelessWidget {
  const _InfoStep({required this.bundle});
  final TodayBundle bundle;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final shift = bundle.schedule;

    return Column(
      children: [
        // Ilustrasi welcome
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.r20),
          ),
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.fingerprint_rounded,
                    size: 38, color: Colors.white),
              ),
              const SizedBox(height: AppSpacing.s12),
              Text('Selamat Datang!',
                  style: tt.titleLarge?.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w800)),
              const SizedBox(height: AppSpacing.s4),
              Text('Pastikan informasi shift Anda benar',
                  style: tt.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85))),
            ],
          ),
        ).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0),
        const SizedBox(height: AppSpacing.s16),
        AppSectionCard(
          title: 'Jadwal Hari Ini',
          icon: Icons.calendar_today_rounded,
          child: shift == null
              ? Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.s8),
                      decoration: BoxDecoration(
                        color: AppColors.warningBg,
                        borderRadius: BorderRadius.circular(AppSpacing.r8),
                      ),
                      child: const Icon(Icons.warning_amber_rounded,
                          color: AppColors.warning, size: 18),
                    ),
                    const SizedBox(width: AppSpacing.s12),
                    Expanded(
                      child: Text('Tidak ada jadwal shift hari ini.',
                          style: tt.bodyMedium),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _infoRow(context, Icons.work_outline_rounded, 'Shift',
                        shift.shiftName ?? '-'),
                    const SizedBox(height: AppSpacing.s12),
                    _infoRow(context, Icons.schedule_rounded, 'Jam Kerja',
                        shift.startTime != null && shift.endTime != null
                            ? '${shift.startTime} – ${shift.endTime}'
                            : '-'),
                    const SizedBox(height: AppSpacing.s12),
                    _infoRow(context, Icons.today_rounded, 'Status',
                        shift.status),
                  ],
                ),
        ).animate().fade(delay: 100.ms, duration: 400.ms).slideY(begin: 0.05, end: 0),
        const SizedBox(height: AppSpacing.s12),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s16),
          decoration: BoxDecoration(
            color: AppColors.infoBg,
            borderRadius: BorderRadius.circular(AppSpacing.r16),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppColors.info, size: 20),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Text(
                  'Langkah berikutnya: verifikasi lokasi GPS Anda secara otomatis.',
                  style: tt.bodySmall?.copyWith(color: AppColors.infoFg),
                ),
              ),
            ],
          ),
        ).animate().fade(delay: 200.ms, duration: 400.ms),
      ],
    );
  }

  Widget _infoRow(
      BuildContext ctx, IconData icon, String label, String value) {
    final tt = Theme.of(ctx).textTheme;
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryContainer,
            borderRadius: BorderRadius.circular(AppSpacing.r8),
          ),
          child: Icon(icon, color: AppColors.primary, size: 18),
        ),
        const SizedBox(width: AppSpacing.s12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: tt.labelSmall
                    ?.copyWith(color: AppColors.textSecondary)),
            Text(value,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      ],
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
        style: IconButton.styleFrom(backgroundColor: AppColors.surfaceVariant),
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
                      style:
                          tt.bodySmall?.copyWith(color: AppColors.error)),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: accuracyGood ? AppColors.successBg : AppColors.warningBg,
                borderRadius: BorderRadius.circular(AppSpacing.rFull),
              ),
              child: Text(
                accuracyGood
                    ? '✓ Akurasi baik  ±${position!.accuracy.toStringAsFixed(0)} m'
                    : '⚠ Akurasi rendah  ±${position!.accuracy.toStringAsFixed(0)} m',
                style: tt.labelSmall?.copyWith(
                  color: accuracyGood ? AppColors.successFg : AppColors.warningFg,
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
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded,
                            size: 30, color: AppColors.primary),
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
                    child: Image.file(File(photo!.path), fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  top: AppSpacing.s8,
                  right: AppSpacing.s8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(AppSpacing.r8),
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
              label: Text(photo == null ? 'Buka Kamera' : 'Ambil Ulang'),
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
    required this.photo,
    required this.position,
    required this.onRefreshLocation,
  });
  final XFile? photo;
  final Position? position;
  final VoidCallback onRefreshLocation;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final accuracyGood = position != null && position!.accuracy <= 30;

    return Column(
      children: [
        AppSectionCard(
          title: 'Foto',
          icon: Icons.photo_camera_rounded,
          child: photo != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.r12),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: Image.file(File(photo!.path), fit: BoxFit.cover),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.s12),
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
              style: tt.bodySmall?.copyWith(color: AppColors.textSecondary)),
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
