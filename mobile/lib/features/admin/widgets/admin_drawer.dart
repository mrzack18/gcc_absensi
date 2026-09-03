import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/controllers/auth_controller.dart';

class AdminDrawer extends ConsumerWidget {
  const AdminDrawer({super.key});

  static const _ops = <_NavItem>[
    _NavItem(icon: Icons.dashboard_rounded, title: 'Dashboard', route: '/home'),
    _NavItem(icon: Icons.bar_chart_rounded, title: 'Laporan', route: '/admin/reports'),
  ];
  // Full admin: semua master data.
  static const _masterAdmin = <_NavItem>[
    _NavItem(icon: Icons.people_alt_rounded, title: 'Pegawai', route: '/admin/employees'),
    _NavItem(icon: Icons.verified_user_rounded, title: 'Owner', route: '/admin/owners'),
    _NavItem(icon: Icons.calendar_month_rounded, title: 'Jadwal', route: '/admin/schedules'),
    _NavItem(icon: Icons.schedule_rounded, title: 'Shift', route: '/admin/shifts'),
    _NavItem(icon: Icons.location_on_rounded, title: 'Lokasi Kantor', route: '/admin/locations'),
    _NavItem(icon: Icons.checklist_rounded, title: 'Checklist Checkout', route: '/admin/checklists'),
  ];
  // Owner: hanya Pegawai + Checklist Checkout (sisanya fitur admin).
  static const _masterOwner = <_NavItem>[
    _NavItem(icon: Icons.people_alt_rounded, title: 'Pegawai', route: '/admin/employees'),
    _NavItem(icon: Icons.checklist_rounded, title: 'Checklist Checkout', route: '/admin/checklists'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final currentRoute = GoRouterState.of(context).matchedLocation;
    final isOwner = user?.isOwner == true;
    final masterItems = isOwner ? _masterOwner : _masterAdmin;

    return Drawer(
      backgroundColor: AppColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(AppSpacing.r16)),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(AppSpacing.pagePadding, 48, AppSpacing.pagePadding, AppSpacing.pagePadding),
            decoration: const BoxDecoration(
              gradient: AppColors.gradientPrimary,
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
                      (user?.name.isNotEmpty ?? false) ? user!.name[0].toUpperCase() : 'A',
                      style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 20),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?.name ?? 'Admin',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                      Text(user?.email ?? '',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 11),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppSpacing.rFull),
                        ),
                        child: Text(user?.isOwner == true ? 'Owner' : 'Administrator',
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s8),
          _sectionLabel('OPERASIONAL'),
          ..._ops.map((e) => _tile(context, e, currentRoute)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding, vertical: AppSpacing.s8),
            child: Divider(height: 1),
          ),
          _sectionLabel('MASTER DATA'),
          ...masterItems.map((e) => _tile(context, e, currentRoute)),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding, vertical: AppSpacing.s8),
            child: Divider(height: 1),
          ),
          _sectionLabel('AKUN'),
          _tileRaw(
            context,
            icon: Icons.person_rounded,
            title: 'Profil',
            selected: false,
            onTap: () {
              Navigator.of(context).pop();
              context.push('/profile');
            },
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding, vertical: AppSpacing.s8),
            child: Divider(height: 1),
          ),
          _tileRaw(
            context,
            icon: Icons.logout_rounded,
            title: 'Logout',
            selected: false,
            onTap: () async {
              Navigator.of(context).pop();
              await ref.read(authControllerProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: AppSpacing.s8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.pagePadding),
            child: Text('GCC Absensi v0.1',
                style: TextStyle(fontSize: 11, color: AppColors.textTertiary, fontWeight: FontWeight.w500)),
          ),
          const SizedBox(height: AppSpacing.s16),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) => Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s8, AppSpacing.s16, AppSpacing.s4),
        child: Text(label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textTertiary, letterSpacing: 0.8)),
      );

  Widget _tile(BuildContext context, _NavItem item, String current) {
    final selected = current == item.route;
    return _tileRaw(
      context,
      icon: item.icon,
      title: item.title,
      selected: selected,
      onTap: () {
        Navigator.of(context).pop();
        if (!selected) context.go(item.route);
      },
    );
  }

  Widget _tileRaw(BuildContext context,
      {required IconData icon, required String title, required bool selected, required VoidCallback onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: 2),
      child: Material(
        color: selected ? AppColors.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.r16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.r16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s12, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(AppSpacing.r8),
                  ),
                  child: Icon(icon, size: 18, color: selected ? AppColors.primary : AppColors.textSecondary),
                ),
                const SizedBox(width: AppSpacing.s12),
                Expanded(
                  child: Text(title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? AppColors.primary : AppColors.textPrimary,
                          )),
                ),
                if (selected) const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.icon, required this.title, required this.route});
  final IconData icon;
  final String title;
  final String route;
}
