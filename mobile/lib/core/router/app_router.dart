import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      backgroundColor: const Color(0xFFF8FAFC),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 16, offset: const Offset(0, 6)),
                ],
              ),
              child: const Icon(Icons.fingerprint_rounded, size: 36, color: Color(0xFF1A73E8)),
            ),
            const SizedBox(height: 16),
            Text('GCC Absensi', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Memuat...', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 24),
            const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
          ],
        ),
      ),
    );
  }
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
