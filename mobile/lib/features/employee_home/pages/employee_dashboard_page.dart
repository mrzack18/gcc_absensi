import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/app_status_chip.dart';
import '../../../data/models/attendance.dart';
import '../../../data/repositories/attendance_repository.dart';
import '../../auth/controllers/auth_controller.dart';
import 'history_page.dart';

class EmployeeDashboardPage extends ConsumerStatefulWidget {
  const EmployeeDashboardPage({super.key});

  @override
  ConsumerState<EmployeeDashboardPage> createState() => _EmployeeDashboardPageState();
}

class _EmployeeDashboardPageState extends ConsumerState<EmployeeDashboardPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Dashboard Pegawai' : 'Riwayat Absensi'),
        actions: [
          if (_tab == 0)
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: () async {
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
            ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [
          _EmployeeHomeTab(),
          HistoryListView(padding: EdgeInsets.all(AppSpacing.s16)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'Riwayat',
          ),
        ],
      ),
    );
  }
}

class _EmployeeHomeTab extends ConsumerStatefulWidget {
  const _EmployeeHomeTab();
  @override
  ConsumerState<_EmployeeHomeTab> createState() => _EmployeeHomeTabState();
}

class _EmployeeHomeTabState extends ConsumerState<_EmployeeHomeTab> {
  late Future<TodayBundle> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _future = ref.read(attendanceRepositoryProvider).today();
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      color: AppColors.primary,
      child: FutureBuilder<TodayBundle>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const AppListSkeleton();
          }
          if (snap.hasError) {
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.s16),
              children: [
                AppErrorState(message: snap.error.toString(), onRetry: _reload),
              ],
            );
          }
          final bundle = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.s16),
            children: [
              _Greeting(name: user?.name ?? 'Pegawai', code: user?.employeeCode),
              const SizedBox(height: AppSpacing.s16),
              _ScheduleCard(bundle: bundle),
              const SizedBox(height: AppSpacing.s12),
              _AttendanceStatusCard(bundle: bundle),
              const SizedBox(height: AppSpacing.s16),
              _ActionButtons(bundle: bundle, onChanged: _reload),
            ],
          );
        },
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.name, this.code});
  final String name;
  final String? code;
  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 11
        ? 'Selamat pagi'
        : hour < 15
            ? 'Selamat siang'
            : hour < 18
                ? 'Selamat sore'
                : 'Selamat malam';
    final date = DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(DateTime.now());
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.r16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppSpacing.r12),
            ),
            child: Center(
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'P',
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$greeting,',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                Text(name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                if (code != null)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppSpacing.rFull),
                    ),
                    child: Text(code!,
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                const SizedBox(height: 4),
                Text(date,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({required this.bundle});
  final TodayBundle bundle;
  @override
  Widget build(BuildContext context) {
    final s = bundle.schedule;
    return AppSectionCard(
      title: 'Jadwal Hari Ini',
      icon: Icons.calendar_today_rounded,
      child: s == null
          ? Row(
              children: [
                const Icon(Icons.event_busy_outlined, color: AppColors.textTertiary),
                const SizedBox(width: AppSpacing.s8),
                Expanded(
                    child: Text('Tidak ada jadwal untuk hari ini.',
                        style: Theme.of(context).textTheme.bodyMedium)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (s.shiftName != null)
                  Text(s.shiftName!,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 18)),
                if (s.startTime != null && s.endTime != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.s4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(AppSpacing.r8),
                            border: Border.all(color: AppColors.outlineVariant),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.schedule_rounded, size: 14, color: AppColors.textSecondary),
                              const SizedBox(width: 4),
                              Text('${s.startTime} – ${s.endTime}',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.s8),
                AppStatusChip.schedule(s.status),
              ],
            ),
    );
  }
}

class _AttendanceStatusCard extends StatelessWidget {
  const _AttendanceStatusCard({required this.bundle});
  final TodayBundle bundle;
  @override
  Widget build(BuildContext context) {
    final a = bundle.attendance;
    return AppSectionCard(
      title: 'Status Absensi',
      icon: Icons.access_time_rounded,
      child: a == null
          ? Row(
              children: [
                const Icon(Icons.hourglass_empty_rounded, color: AppColors.textTertiary),
                const SizedBox(width: AppSpacing.s8),
                Text('Belum ada aktivitas absensi.',
                    style: Theme.of(context).textTheme.bodyMedium),
              ],
            )
          : Column(
              children: [
                _kv('Status', AppStatusChip.attendance(a.status)),
                _kv('Check-in', Text(a.checkInAt != null ? _fmt(a.checkInAt!) : '—',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                _kv('Check-out', Text(a.checkOutAt != null ? _fmt(a.checkOutAt!) : '—',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                if (a.checkOutAt != null)
                  _kv('Lembur',
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.orangeBg,
                          borderRadius: BorderRadius.circular(AppSpacing.rFull),
                        ),
                        child: Text('+${a.overtimeMinutes} menit',
                            style: const TextStyle(color: AppColors.orangeFg, fontSize: 11, fontWeight: FontWeight.w700)),
                      )),
              ],
            ),
    );
  }

  Widget _kv(String k, Widget v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(width: 90, child: Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
            Expanded(child: v),
          ],
        ),
      );

  String _fmt(String iso) {
    try {
      return DateFormat('HH:mm').format(DateTime.parse(iso).toLocal());
    } catch (_) {
      return iso;
    }
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({required this.bundle, required this.onChanged});
  final TodayBundle bundle;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final canCheckIn = bundle.schedule != null &&
        bundle.schedule!.status == 'terjadwal' &&
        bundle.schedule!.shiftId != null &&
        (bundle.attendance == null || !bundle.attendance!.hasCheckedIn);

    final canCheckOut = bundle.attendance != null &&
        bundle.attendance!.hasCheckedIn &&
        !bundle.attendance!.hasCheckedOut;

    final noSchedule = bundle.schedule == null;
    final alreadyDone =
        bundle.attendance != null && bundle.attendance!.hasCheckedIn && bundle.attendance!.hasCheckedOut;

    if (noSchedule) {
      return AppCard(
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(AppSpacing.r8)),
              child: const Icon(Icons.info_outline_rounded, size: 20, color: AppColors.textSecondary),
            ),
            const SizedBox(width: AppSpacing.s12),
            const Expanded(child: Text('Tidak ada jadwal hari ini. Anda tidak dapat check-in.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary))),
          ],
        ),
      );
    }

    if (canCheckIn) {
      return FilledButton.icon(
        icon: const Icon(Icons.login_rounded, size: 20),
        label: const Text('Check-in Sekarang'),
        onPressed: () async {
          final ok = await context.push<bool>('/employee/check-in');
          if (ok == true) onChanged();
        },
      );
    }
    if (canCheckOut) {
      return FilledButton.icon(
        icon: const Icon(Icons.logout_rounded, size: 20),
        label: const Text('Check-out Sekarang'),
        style: FilledButton.styleFrom(backgroundColor: AppColors.warningFg),
        onPressed: () async {
          final ok = await context.push<bool>('/employee/check-out');
          if (ok == true) onChanged();
        },
      );
    }
    if (alreadyDone) {
      return AppCard(
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: AppColors.successBg, borderRadius: BorderRadius.circular(AppSpacing.r8)),
              child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
            ),
            const SizedBox(width: AppSpacing.s12),
            const Expanded(child: Text('Anda sudah menyelesaikan absensi hari ini.',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.successFg))),
          ],
        ),
      );
    }
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(AppSpacing.r8)),
            child: const Icon(Icons.warning_amber_rounded, color: AppColors.warningFg, size: 20),
          ),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Text(
              bundle.attendance == null
                  ? 'Jadwal bukan "terjadwal" — tidak bisa check-in.'
                  : 'Status jadwal: ${bundle.schedule!.status}',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
