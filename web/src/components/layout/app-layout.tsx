import { useState } from 'react';
import { Outlet, useLocation } from 'react-router-dom';
import { AppSidebar } from './app-sidebar';
import { AppHeader } from './app-header';

const TITLE_MAP: { prefix: string; title: string }[] = [
  { prefix: '/reports', title: 'Laporan Absensi' },
  { prefix: '/schedules', title: 'Jadwal Pegawai' },
  { prefix: '/locations', title: 'Lokasi Toko' },
  { prefix: '/employees', title: 'Kelola Pegawai' },
  { prefix: '/checklists', title: 'Checklist Checkout' },
  { prefix: '/payroll', title: 'Pengaturan Gaji' },
  { prefix: '/profile', title: 'Profil Saya' },
  { prefix: '/', title: 'Dashboard' },
];

function resolveTitle(pathname: string): string {
  for (const item of TITLE_MAP) {
    if (item.prefix === '/') {
      if (pathname === '/') return item.title;
    } else if (pathname.startsWith(item.prefix)) {
      return item.title;
    }
  }
  return 'GCC Absensi';
}

export function AppLayout() {
  const [collapsed, setCollapsed] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const location = useLocation();

  return (
    <div className="flex min-h-screen overflow-x-clip bg-background">
      <AppSidebar
        collapsed={collapsed}
        mobileOpen={mobileOpen}
        onCloseMobile={() => setMobileOpen(false)}
      />
      <div className="flex min-w-0 min-h-screen flex-1 flex-col">
        <AppHeader
          collapsed={collapsed}
          onToggleCollapse={() => setCollapsed((v) => !v)}
          onOpenMobile={() => setMobileOpen(true)}
          title={resolveTitle(location.pathname)}
        />
        <main className="mx-auto w-full max-w-7xl flex-1 px-4 py-4 sm:px-6 sm:py-6 lg:px-8">
          <Outlet />
        </main>
        <footer className="border-t px-4 py-3 text-center text-xs text-muted-foreground">
          GCC Absensi — Panel Owner v0.1
        </footer>
      </div>
    </div>
  );
}
