import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/admin/pages/admin_dashboard_page.dart';
import '../../features/admin/shifts/shift_list_page.dart';
import '../../features/admin/locations/location_list_page.dart';
import '../../features/admin/checklists/checklist_list_page.dart';
import '../../features/admin/employees/employee_list_page.dart';
import '../../features/admin/owners/owner_list_page.dart';
import '../../features/admin/schedules/schedule_list_page.dart';
import '../../features/admin/reports/reports_page.dart';
import '../../features/admin/reports/report_detail_page.dart';
import '../../features/employee_home/pages/employee_dashboard_page.dart';
import '../../features/employee_home/pages/check_in_page.dart';
import '../../features/employee_home/pages/check_out_page.dart';
import '../../features/employee_home/pages/history_page.dart';
import '../../features/employee_home/pages/attendance_detail_page.dart';
import '../../features/profile/pages/profile_page.dart';

/// Splash minimal: tunggu bootstrap lalu redirect sesuai state.
class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    // Meminta izin lokasi dan kamera saat aplikasi baru dibuka (di splash screen)
    await [
      Permission.camera,
      Permission.location,
    ].request();

    await ref.read(authControllerProvider.notifier).bootstrap();
    if (!mounted) return;
    final state = ref.read(authControllerProvider);
    if (state.user == null) {
      context.go('/login');
    } else {
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full gradient background (matches login)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E40AF), Color(0xFF2563EB), Color(0xFF0EA5E9)],
                stops: [0.0, 0.55, 1.0],
              ),
            ),
          ),
          // Floating circles
          Positioned(
            top: -60, right: -50,
            child: _SplashCircle(size: 240, opacity: 0.10)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 1.0, end: 1.08, duration: 4.seconds, curve: Curves.easeInOutSine),
          ),
          Positioned(
            bottom: -80, left: -60,
            child: _SplashCircle(size: 260, opacity: 0.08)
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scaleXY(begin: 1.0, end: 1.06, duration: 5.seconds, curve: Curves.easeInOutSine),
          ),
          Positioned(
            top: 160, left: -20,
            child: _SplashRing(size: 130, opacity: 0.09)
                .animate(onPlay: (c) => c.repeat())
                .rotate(begin: 0, end: 1, duration: 12.seconds, curve: Curves.linear),
          ),
          Positioned(
            bottom: 180, right: -10,
            child: _SplashRing(size: 90, opacity: 0.07)
                .animate(onPlay: (c) => c.repeat())
                .rotate(begin: 1, end: 0, duration: 8.seconds, curve: Curves.linear),
          ),
          // Center content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing rings + logo
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 130, height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scaleXY(begin: 1.0, end: 1.12, duration: 2.seconds, curve: Curves.easeInOutSine)
                        .fade(begin: 0.8, end: 0.2, duration: 2.seconds),
                    Container(
                      width: 108, height: 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .scaleXY(begin: 1.0, end: 1.06, duration: 1500.ms, curve: Curves.easeInOutSine),
                    Container(
                      width: 88, height: 88,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 40, offset: const Offset(0, 16)),
                          BoxShadow(color: Colors.white.withValues(alpha: 0.2), blurRadius: 0, spreadRadius: 2),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Image.asset('assets/images/gcc_logo.png'),
                      ),
                    )
                        .animate()
                        .scale(begin: const Offset(0.5, 0.5), duration: 700.ms, curve: Curves.easeOutBack)
                        .fade(duration: 500.ms),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'GCC Absensi',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5),
                )
                    .animate()
                    .fade(delay: 300.ms, duration: 500.ms)
                    .slideY(begin: 0.3, end: 0, delay: 300.ms, duration: 500.ms, curve: Curves.easeOutQuad),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: const Text(
                    'Sistem Absensi Pegawai',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.3),
                  ),
                )
                    .animate()
                    .fade(delay: 450.ms, duration: 500.ms)
                    .slideY(begin: 0.2, end: 0, delay: 450.ms, duration: 500.ms),
                const SizedBox(height: 56),
                const _LoadingDots()
                    .animate()
                    .fade(delay: 600.ms, duration: 400.ms),
              ],
            ),
          ),
          // Bottom version
          Positioned(
            bottom: 36, left: 0, right: 0,
            child: Text(
              '© 2025 GCC Absensi',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.45), fontSize: 11),
            ).animate().fade(delay: 800.ms, duration: 400.ms),
          ),
        ],
      ),
    );
  }
}

class _LoadingDots extends StatefulWidget {
  const _LoadingDots();
  @override
  State<_LoadingDots> createState() => _LoadingDotsState();
}

class _LoadingDotsState extends State<_LoadingDots> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }
  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final delay = i / 3;
            final t = (_ctrl.value - delay).clamp(0.0, 1.0);
            final bounce = math.sin(t * math.pi);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: 8, height: 8,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.4 + bounce * 0.6),
                shape: BoxShape.circle,
              ),
              transform: Matrix4.translationValues(0, -bounce * 8, 0),
            );
          }),
        );
      },
    );
  }
}

class _SplashCircle extends StatelessWidget {
  const _SplashCircle({required this.size, required this.opacity});
  final double size;
  final double opacity;
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: opacity)),
      );
}

class _SplashRing extends StatelessWidget {
  const _SplashRing({required this.size, required this.opacity});
  final double size;
  final double opacity;
  @override
  Widget build(BuildContext context) => Container(
        width: size, height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: opacity), width: 16),
        ),
      );
}

class HomeRedirectPage extends ConsumerWidget {
  const HomeRedirectPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    return user == null
        ? const LoginPage()
        : (user.isAdmin ? const AdminDashboardPage() : const EmployeeDashboardPage());
  }
}

GoRouter buildRouter(Ref ref) {
  // Fitur khusus admin — owner tidak boleh buka walau via deep-link.
  const ownerBlocked = [
    '/admin/shifts',
    '/admin/locations',
    '/admin/schedules',
    '/admin/owners',
  ];
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final isLoginRoute = state.matchedLocation == '/login';
      final isSplash = state.matchedLocation == '/';

      if (auth.user == null && !isLoginRoute && !isSplash) {
        return '/login';
      }
      if (auth.user?.isOwner == true &&
          ownerBlocked.any((r) => state.matchedLocation.startsWith(r))) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/home', builder: (_, _) => const HomeRedirectPage()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(path: '/admin/shifts', builder: (_, _) => const ShiftListPage()),
      GoRoute(path: '/admin/locations', builder: (_, _) => const LocationListPage()),
      GoRoute(path: '/admin/checklists', builder: (_, _) => const ChecklistListPage()),
      GoRoute(path: '/admin/employees', builder: (_, _) => const EmployeeListPage()),
      GoRoute(path: '/admin/owners', builder: (_, _) => const OwnerListPage()),
      GoRoute(path: '/admin/schedules', builder: (_, _) => const ScheduleListPage()),
      GoRoute(path: '/admin/reports', builder: (_, _) => const ReportsPage()),
      GoRoute(
        path: '/admin/reports/:id',
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return ReportDetailPage(id: id);
        },
      ),
      GoRoute(path: '/employee/check-in', builder: (_, _) => const CheckInPage()),
      GoRoute(path: '/employee/check-out', builder: (_, _) => const CheckOutPage()),
      GoRoute(path: '/employee/history', builder: (_, _) => const HistoryPage()),
      GoRoute(
        path: '/employee/history/:id',
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
          return AttendanceDetailPage(id: id);
        },
      ),
    ],
  );
}

final routerProvider = Provider<GoRouter>(buildRouter);
