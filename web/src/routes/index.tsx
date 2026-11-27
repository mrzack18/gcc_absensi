import { Navigate, Route, Routes, useLocation } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { useAuth } from '@/context/auth-context';
import { AppLayout } from '@/components/layout/app-layout';
import { LoginPage } from '@/pages/login/login-page';
import { DashboardPage } from '@/pages/dashboard/dashboard-page';
import { ReportsPage } from '@/pages/reports/reports-page';
import { ReportDetailPage } from '@/pages/reports/report-detail-page';
import { SchedulesPage } from '@/pages/schedules/schedules-page';
import { LocationsPage } from '@/pages/locations/locations-page';
import { EmployeesPage } from '@/pages/employees/employees-page';
import { ChecklistsPage } from '@/pages/checklists/checklists-page';
import { ProfilePage } from '@/pages/profile/profile-page';
import { PayrollPage } from '@/pages/payroll/payroll-page';
import { Button } from '@/components/ui/button';

function Splash() {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center gap-4 bg-gradient-to-br from-[#1E40AF] via-[#2563EB] to-[#0EA5E9]">
      <motion.img
        src="/gcc_logo.png"
        alt="GCC"
        className="h-20 w-20 rounded-2xl bg-white p-2 shadow-xl"
        animate={{ scale: [1, 1.06, 1] }}
        transition={{ duration: 1.6, repeat: Infinity, ease: 'easeInOut' }}
      />
      <p className="text-sm font-medium text-white/90">Memuat GCC Absensi...</p>
    </div>
  );
}

function NotFound() {
  return (
    <div className="flex flex-col items-center justify-center gap-3 px-4 py-12 text-center sm:py-20">
      <p className="text-4xl font-extrabold text-muted-foreground/50 sm:text-5xl">404</p>
      <p className="font-semibold">Halaman tidak ditemukan</p>
      <p className="max-w-sm text-sm text-muted-foreground">Periksa kembali alamat yang dituju.</p>
      <Button asChild>
        <a href="/">Kembali ke Dashboard</a>
      </Button>
    </div>
  );
}

function ProtectedRoutes() {
  const { user, bootstrapping } = useAuth();
  const location = useLocation();

  if (bootstrapping) return <Splash />;
  if (!user) return <Navigate to="/login" replace state={{ from: location.pathname }} />;

  return (
    <AnimatePresence mode="wait">
      <motion.div
        key={location.pathname}
        initial={{ opacity: 0, y: 8 }}
        animate={{ opacity: 1, y: 0 }}
        exit={{ opacity: 0, y: -8 }}
        transition={{ duration: 0.18 }}
      >
        <Routes location={location}>
          <Route element={<AppLayout />}>
            <Route index element={<DashboardPage />} />
            <Route path="reports" element={<ReportsPage />} />
            <Route path="reports/:id" element={<ReportDetailPage />} />
            <Route path="schedules" element={<SchedulesPage />} />
            <Route path="locations" element={<LocationsPage />} />
            <Route path="employees" element={<EmployeesPage />} />
            <Route path="checklists" element={<ChecklistsPage />} />
            <Route path="profile" element={<ProfilePage />} />
            <Route path="payroll" element={<PayrollPage />} />
            <Route path="*" element={<NotFound />} />
          </Route>
        </Routes>
      </motion.div>
    </AnimatePresence>
  );
}

function LoginRoute() {
  const { user, bootstrapping } = useAuth();
  if (bootstrapping) return <Splash />;
  if (user) return <Navigate to="/" replace />;
  return <LoginPage />;
}

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginRoute />} />
      <Route path="/*" element={<ProtectedRoutes />} />
    </Routes>
  );
}
