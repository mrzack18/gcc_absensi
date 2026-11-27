import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:flutter_animate/flutter_animate.dart';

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
  late Future<TodayBundle> _todayFuture;

  @override
  void initState() {
    super.initState();
    _todayFuture = ref.read(attendanceRepositoryProvider).today();
  }

  void _reloadToday() {
    setState(() {
      _todayFuture = ref.read(attendanceRepositoryProvider).today();
    });
  }

  Future<void> _handleCheckResult(bool? ok) async {
    if (ok == true) _reloadToday();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == 0 ? 'Dashboard Pegawai' : 'Riwayat Absensi'),
        actions: [
          if (_tab == 0) ...[
            IconButton(
              icon: const Icon(Icons.person_rounded),
              tooltip: 'Profil',
              onPressed: () => context.push('/profile'),
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Logout',
              onPressed: () async {
                await ref.read(authControllerProvider.notifier).logout();
                if (context.mounted) context.go('/login');
              },
            ),
          ],
        ],
      ),
      body: _tab == 1
          ? const HistoryListView(padding: EdgeInsets.all(AppSpacing.s16))
          : _EmployeeHomeTab(future: _todayFuture, onReload: _reloadToday),
      bottomNavigationBar: _EmployeeBottomNav(
        tab: _tab,
        future: _todayFuture,
        onTabChanged: (i) => setState(() => _tab = i),
        onCheckIn: () async {
          final ok = await context.push<bool>('/employee/check-in');
          await _handleCheckResult(ok);
        },
        onCheckOut: () async {
          final ok = await context.push<bool>('/employee/check-out');
          await _handleCheckResult(ok);
        },
      ),
    );
  }
}

class _EmployeeBottomNav extends StatelessWidget {
  const _EmployeeBottomNav({
    required this.tab,
    required this.future,
    required this.onTabChanged,
    required this.onCheckIn,
    required this.onCheckOut,
  });

  final int tab;
  final Future<TodayBundle> future;
  final ValueChanged<int> onTabChanged;
  final Future<void> Function() onCheckIn;
  final Future<void> Function() onCheckOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        border: const Border(top: BorderSide(color: AppColors.outlineVariant)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s8),
          child: FutureBuilder<TodayBundle>(
            future: future,
            builder: (context, snap) {
              final hasData = snap.hasData && !snap.hasError;
              final s = hasData ? snap.data!.schedule : null;
              final att = hasData ? snap.data!.attendance : null;
              final canCheckIn = hasData &&
                  s != null &&
                  s.status == 'terjadwal' &&
                  s.shiftId != null &&
                  (att == null || !att.hasCheckedIn);
              final canCheckOut = hasData && att != null && att.hasCheckedIn && !att.hasCheckedOut;
              final noSchedule = hasData && s == null;
              final alreadyDone = hasData && att != null && att.hasCheckedIn && att.hasCheckedOut;
              final isBlocked = hasData && s != null && s.status != 'terjadwal';

              // Middle config
              late IconData midIcon;
              late String midLabel;
              late Color midBg;
              late Color midFg;
              bool midEnabled = false;
              VoidCallback? midAction;

              if (snap.connectionState == ConnectionState.waiting) {
                midIcon = Icons.hourglass_top_rounded;
                midLabel = 'Memuat';
                midBg = AppColors.surfaceVariant;
                midFg = AppColors.textTertiary;
              } else if (!hasData) {
                midIcon = Icons.refresh_rounded;
                midLabel = 'Error';
                midBg = AppColors.surfaceVariant;
                midFg = AppColors.textTertiary;
              } else if (noSchedule) {
                midIcon = Icons.event_busy_rounded;
                midLabel = 'Libur';
                midBg = AppColors.surfaceVariant;
                midFg = AppColors.textTertiary;
              } else if (alreadyDone) {
                midIcon = Icons.check_circle_rounded;
                midLabel = 'Selesai';
                midBg = AppColors.successBg;
                midFg = AppColors.success;
              } else if (canCheckIn) {
                midIcon = Icons.login_rounded;
                midLabel = 'Masuk';
                midBg = AppColors.primary;
                midFg = Colors.white;
                midEnabled = true;
                midAction = () => onCheckIn();
              } else if (canCheckOut) {
                midIcon = Icons.logout_rounded;
                midLabel = 'Pulang';
                midBg = const Color(0xFFB45309);
                midFg = Colors.white;
                midEnabled = true;
                midAction = () => onCheckOut();
              } else if (isBlocked) {
                midIcon = Icons.block_rounded;
                midLabel = 'Tutup';
                midBg = AppColors.surfaceVariant;
                midFg = AppColors.textTertiary;
              } else {
                midIcon = Icons.pending_rounded;
                midLabel = 'Absen';
                midBg = AppColors.surfaceVariant;
                midFg = AppColors.textTertiary;
              }

              return Row(
                children: [
                  _NavItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    label: 'Beranda',
                    selected: tab == 0,
                    onTap: () => onTabChanged(0),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s4),
                      child: _MiddleAction(
                        icon: midIcon,
                        label: midLabel,
                        bg: midBg,
                        fg: midFg,
                        enabled: midEnabled,
                        onTap: midAction,
                      ),
                    ),
                  ),
                  _NavItem(
                    icon: Icons.history_outlined,
                    selectedIcon: Icons.history_rounded,
                    label: 'Riwayat',
                    selected: tab == 1,
                    onTap: () => onTabChanged(1),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.selectedIcon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(selected ? selectedIcon : icon, size: 22, color: selected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppColors.primary : AppColors.textSecondary)),
          ]),
        ),
      ),
    );
  }
}

class _MiddleAction extends StatelessWidget {
  const _MiddleAction({required this.icon, required this.label, required this.bg, required this.fg, required this.enabled, this.onTap});
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final bool enabled;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final isPrimary = enabled && (bg == AppColors.primary || bg == const Color(0xFFB45309));
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(AppSpacing.r16),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: isPrimary ? bg : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppSpacing.r16),
          border: Border.all(color: isPrimary ? Colors.transparent : AppColors.outlineVariant),
          boxShadow: isPrimary
              ? [BoxShadow(color: bg.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 22, color: isPrimary ? Colors.white : fg),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: isPrimary ? Colors.white : fg)),
        ]),
      ),
    );
  }
}

class _EmployeeHomeTab extends StatelessWidget {
  const _EmployeeHomeTab({required this.future, required this.onReload});
  final Future<TodayBundle> future;
  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    // Access user via Consumer
    return Consumer(
      builder: (context, ref, _) {
        final user = ref.watch(authControllerProvider).user;
        return RefreshIndicator(
          onRefresh: () async => onReload(),
          color: AppColors.primary,
          child: FutureBuilder<TodayBundle>(
            future: future,
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const AppListSkeleton();
              }
              if (snap.hasError) {
                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.s16),
                  children: [
                    AppErrorState(message: snap.error.toString(), onRetry: onReload),
                  ],
                );
              }
              final bundle = snap.data!;
              return ListView(
                padding: const EdgeInsets.all(AppSpacing.s16),
                children: [
                  _Greeting(name: user?.name ?? 'Pegawai', code: user?.employeeCode),
                  const SizedBox(height: AppSpacing.s16),
                  _CountdownCard(bundle: bundle),
                  _ScheduleCard(bundle: bundle),
                  const SizedBox(height: AppSpacing.s12),
                  _AttendanceStatusCard(bundle: bundle),
                  if (bundle.upcomingSchedule.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.s24),
                    _UpcomingSection(items: bundle.upcomingSchedule),
                  ],
                  // beri jarak bawah agar tidak tertutup bottom bar
                  const SizedBox(height: AppSpacing.s16),
                ],
              );
            },
          ),
        );
      },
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
    ).animate().fade(duration: 400.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad);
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
    ).animate().fade(delay: 100.ms, duration: 400.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad);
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
    ).animate().fade(delay: 200.ms, duration: 400.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad);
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

class _UpcomingSection extends StatelessWidget {
  const _UpcomingSection({required this.items});
  final List<UpcomingScheduleItem> items;

  String _dayLabel(String dateStr) {
    try {
      final d = DateTime.parse(dateStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final that = DateTime(d.year, d.month, d.day);
      final diff = that.difference(today).inDays;
      if (diff == 1) return 'Besok';
      return DateFormat('EEE, d MMM', 'id_ID').format(d);
    } catch (_) {
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.calendar_month_rounded, color: AppColors.primary, size: 18),
            const SizedBox(width: AppSpacing.s8),
            Text('Jadwal 7 Hari Kedepan',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            Text('${items.length} hari', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        ...items.map((it) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s8),
              child: _UpcomingCard(item: it, dayLabel: _dayLabel(it.date)),
            )),
      ],
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.item, required this.dayLabel});
  final UpcomingScheduleItem item;
  final String dayLabel;

  Color _statusColor() {
    switch (item.status) {
      case 'libur':
        return AppColors.textSecondary;
      case 'cuti':
        return AppColors.warning;
      case 'tidak_masuk':
        return AppColors.error;
      default:
        return AppColors.success;
    }
  }

  String _statusLabel() {
    switch (item.status) {
      case 'libur':
        return 'Libur';
      case 'cuti':
        return 'Cuti';
      case 'tidak_masuk':
        return 'Tidak masuk';
      case 'terjadwal':
        return item.shiftName ?? 'Terjadwal';
      default:
        return item.status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _statusColor();
    final hasShift = item.startTime != null && item.endTime != null;
    return Material(
      color: AppColors.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        side: const BorderSide(color: AppColors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.r12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayLabel.split(',')[0].trim(),
                    style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    (int.tryParse(item.date.split('-').last) ?? 0).toString(),
                    style: TextStyle(fontSize: 16, color: color, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_statusLabel(),
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    hasShift ? '${item.startTime} – ${item.endTime}' : '—',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            if (item.status == 'terjadwal' && hasShift)
              const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary, size: 18),
          ],
        ),
      ),
    );
  }
}

class _CountdownCard extends StatefulWidget {
  const _CountdownCard({required this.bundle});
  final TodayBundle bundle;
  @override
  State<_CountdownCard> createState() => _CountdownCardState();
}

class _CountdownCardState extends State<_CountdownCard> {
  DateTime? _targetTime;
  String _mode = ''; // 'shift', 'work', ''
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _calculateTarget();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }
  
  @override
  void didUpdateWidget(covariant _CountdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _calculateTarget();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _calculateTarget() {
    final b = widget.bundle;
    final a = b.attendance;
    final s = b.schedule;
    
    // 1. Sedang bekerja (sudah check-in, belum check-out)
    if (a != null && a.checkInAt != null && a.checkOutAt == null) {
      final inTime = DateTime.tryParse(a.checkInAt!);
      if (inTime != null) {
        _targetTime = inTime.add(const Duration(hours: 5));
        _mode = 'work';
        return;
      }
    }
    
    // 2. Belum check-in hari ini, tapi ada jadwal hari ini
    if ((a == null || a.checkInAt == null) && s != null && s.startTime != null && s.status == 'terjadwal') {
      final parts = s.startTime!.split(':');
      if (parts.length >= 2) {
        final now = DateTime.now();
        _targetTime = DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
        _mode = 'shift';
        return;
      }
    }
    
    // 3. Sudah check-out hari ini ATAU hari ini libur -> cari jadwal berikutnya di upcoming
    for (final up in b.upcomingSchedule) {
      if (up.status == 'terjadwal' && up.startTime != null) {
        final parts = up.startTime!.split(':');
        final d = DateTime.tryParse(up.date);
        if (d != null && parts.length >= 2) {
          _targetTime = DateTime(d.year, d.month, d.day, int.parse(parts[0]), int.parse(parts[1]));
          _mode = 'shift';
          return;
        }
      }
    }
    
    _targetTime = null;
    _mode = '';
  }

  @override
  Widget build(BuildContext context) {
    if (_targetTime == null) return const SizedBox.shrink();
    
    final now = DateTime.now();
    Duration diff = _targetTime!.difference(now);
    
    if (diff.isNegative) {
      diff = diff.abs(); 
    }

    String twoDigits(int n) => n.toString().padLeft(2, "0");
    final h = twoDigits(diff.inHours);
    final m = twoDigits(diff.inMinutes.remainder(60));
    final s = twoDigits(diff.inSeconds.remainder(60));
    
    String title = '';
    String timeStr = "$h:$m:$s";
    Color bgColor = AppColors.primaryContainer;
    Color fgColor = AppColors.primaryDark;
    IconData icon = Icons.timer_rounded;
    
    if (_mode == 'work') {
      if (_targetTime!.isBefore(now)) {
        title = 'Waktu Kerja Terpenuhi';
        timeStr = "+$h:$m:$s";
        bgColor = AppColors.successBg;
        fgColor = AppColors.success;
        icon = Icons.check_circle_rounded;
      } else {
        title = 'Sisa Waktu Kerja (Target 5 Jam)';
      }
    } else { // shift
      if (_targetTime!.isBefore(now)) {
        title = 'Waktu Masuk Shift (Terlewat)';
        timeStr = "-$h:$m:$s";
        bgColor = AppColors.errorBg;
        fgColor = AppColors.errorFg;
        icon = Icons.warning_rounded;
      } else {
        title = 'Menuju Shift Berikutnya';
        icon = Icons.schedule_rounded;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s12),
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppSpacing.r12),
        border: Border.all(color: fgColor.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(icon, color: fgColor, size: 28),
          const SizedBox(width: AppSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: fgColor, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(timeStr, style: TextStyle(color: fgColor, fontSize: 24, fontWeight: FontWeight.w800, fontFeatures: const [FontFeature.tabularFigures()])),
              ],
            ),
          ),
        ],
      ),
    ).animate().fade().slideY(begin: 0.05, end: 0, curve: Curves.easeOutQuad);
  }
}
