import { NavLink } from 'react-router-dom';
import {
  CalendarDays,
  ClipboardList,
  Coins,
  LayoutDashboard,
  ListChecks,
  Store,
  Users,
  UserRound,
  X,
} from 'lucide-react';
import { cn } from '@/lib/utils';

interface NavItem {
  to: string;
  label: string;
  icon: typeof LayoutDashboard;
  end?: boolean;
}

const ABSENSI_ITEMS: NavItem[] = [
  { to: '/', label: 'Dashboard', icon: LayoutDashboard, end: true },
  { to: '/reports', label: 'Laporan', icon: ClipboardList, end: false },
  { to: '/schedules', label: 'Jadwal', icon: CalendarDays, end: false },
  { to: '/locations', label: 'Lokasi', icon: Store, end: false },
  { to: '/employees', label: 'Pegawai', icon: Users, end: false },
  { to: '/checklists', label: 'Checklist', icon: ListChecks, end: false },
];

const PENGGAJIAN_ITEMS: NavItem[] = [
  { to: '/payroll', label: 'Pengaturan Gaji', icon: Coins, end: false },
];

const ACCOUNT_ITEMS: NavItem[] = [
  { to: '/profile', label: 'Profil', icon: UserRound, end: false },
];

interface AppSidebarProps {
  collapsed: boolean;
  mobileOpen: boolean;
  onCloseMobile: () => void;
}

export function AppSidebar({ collapsed, mobileOpen, onCloseMobile }: AppSidebarProps) {
  return (
    <>
      {/* Backdrop mobile */}
      {mobileOpen && (
        <div
          className="fixed inset-0 z-40 bg-black/40 backdrop-blur-sm lg:hidden"
          onClick={onCloseMobile}
        />
      )}

      {/*
        Mobile: selalu lebar penuh (w-64), tampil sebagai drawer overlay.
        Desktop (lg): menempel (sticky) dan bisa collapse ke 76px.
        Lebar murni via CSS agar tidak bocor antar breakpoint.
      */}
      <aside
        className={cn(
          'fixed inset-y-0 left-0 z-50 flex w-64 flex-col border-r bg-card transition-[width,transform] duration-200',
          'lg:sticky lg:top-0 lg:h-screen lg:shrink-0 lg:translate-x-0',
          collapsed && 'lg:w-[76px]',
          mobileOpen ? 'translate-x-0' : '-translate-x-full',
        )}
      >
        {/* Logo */}
        <div
          className={cn(
            'flex h-16 shrink-0 items-center gap-3 border-b px-4',
            collapsed && 'lg:justify-center lg:gap-0 lg:px-2',
          )}
        >
          <img
            src="/gcc_logo.png"
            alt="GCC"
            className="h-9 w-9 shrink-0 rounded-lg object-contain"
          />
          {/* Judul: selalu tampil di mobile, disembunyikan saat collapse di desktop */}
          <div className={cn('min-w-0 flex-1', collapsed && 'lg:hidden')}>
            <p className="truncate text-sm font-bold leading-tight">GCC Absensi</p>
            <p className="truncate text-xs text-muted-foreground">Panel Owner</p>
          </div>
          <button
            onClick={onCloseMobile}
            className="ml-auto shrink-0 rounded-md p-1.5 text-muted-foreground hover:bg-accent lg:hidden"
            aria-label="Tutup menu"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        {/* Navigasi */}
        <nav className="flex-1 space-y-4 overflow-y-auto overflow-x-hidden p-3">
          <NavSection label="Absensi" items={ABSENSI_ITEMS} collapsed={collapsed} onCloseMobile={onCloseMobile} />
          <NavSection label="Penggajian" items={PENGGAJIAN_ITEMS} collapsed={collapsed} onCloseMobile={onCloseMobile} />
          <NavSection label="Akun" items={ACCOUNT_ITEMS} collapsed={collapsed} onCloseMobile={onCloseMobile} />
        </nav>

        {/* Footer */}
        <div className={cn('shrink-0', collapsed ? 'lg:p-0 lg:border-t-0' : 'border-t p-3')}>
          <div
            className={cn(
              'truncate rounded-lg bg-muted/60 px-3 py-2 text-center text-[11px] text-muted-foreground',
              collapsed && 'lg:hidden',
            )}
          >
            GCC Absensi v0.1
          </div>
        </div>
      </aside>
    </>
  );
}

function NavSection({
  label, items, collapsed, onCloseMobile,
}: {
  label: string;
  items: NavItem[];
  collapsed: boolean;
  onCloseMobile: () => void;
}) {
  if (items.length === 0) return null;
  return (
    <div className="space-y-1">
      <p
        className={cn(
          'truncate px-3 pb-1 text-[11px] font-semibold uppercase tracking-wider text-muted-foreground',
          collapsed && 'lg:hidden',
        )}
      >
        {label}
      </p>
      {items.map((item) => (
        <NavLink
          key={item.to}
          to={item.to}
          end={item.end}
          onClick={onCloseMobile}
          title={item.label}
          className={({ isActive }) =>
            cn(
              'flex items-center gap-3 overflow-hidden rounded-lg px-3 py-2.5 text-sm font-medium transition-colors',
              collapsed && 'lg:justify-center lg:px-0',
              isActive
                ? 'bg-primary/10 text-primary'
                : 'text-muted-foreground hover:bg-accent hover:text-accent-foreground',
            )
          }
        >
          <item.icon className="h-5 w-5 shrink-0" />
          <span className={cn('truncate', collapsed && 'lg:hidden')}>{item.label}</span>
        </NavLink>
      ))}
    </div>
  );
}
