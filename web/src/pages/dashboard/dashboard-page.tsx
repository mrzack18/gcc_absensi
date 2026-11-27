import { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  ArrowRight,
  Briefcase,
  CalendarDays,
  CheckCircle2,
  Clock3,
  Hourglass,
  LogOut,
  RefreshCw,
  Timer,
  UserX,
  Users,
} from 'lucide-react';
import { useAuth } from '@/context/auth-context';
import { useDashboard } from '@/hooks/use-dashboard';
import { useEmployeeOptions } from '@/hooks/use-employees';
import { getErrorMessage } from '@/config/api';
import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table';
import { StatCard } from '@/components/shared/stat-card';
import { StatusBadge } from '@/components/shared/status-badge';
import { EmptyState } from '@/components/shared/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { ActiveFilterHint, FilterDrawer } from '@/components/shared/filter-drawer';
import {
  AttendanceDonut,
  CheckinHistogram,
  ShiftBar,
  TopOvertime,
} from '@/components/charts/dashboard-charts';
import {
  avatarTone,
  formatJam,
  formatOvertime,
  formatRupiah,
  formatTanggalLong,
  formatWorkMinutes,
  initials,
  todayISO,
} from '@/lib/format';

export function DashboardPage() {
  const { user } = useAuth();
  const [date, setDate] = useState(todayISO());
  const [employeeId, setEmployeeId] = useState<string>('semua');
  const [shiftId, setShiftId] = useState<string>('semua');

  const dashboardQuery = useDashboard({
    date,
    employee_id: employeeId !== 'semua' ? Number(employeeId) : undefined,
    shift_id: shiftId !== 'semua' ? Number(shiftId) : undefined,
  });
  const employeeOptions = useEmployeeOptions();

  const summary = dashboardQuery.data;

  /** Opsi shift diturunkan dari baris dashboard. */
  const shiftOptions = useMemo(() => {
    const map = new Map<number, string>();
    for (const r of summary?.rows ?? []) {
      if (r.shift_id && r.shift_name && !map.has(r.shift_id)) map.set(r.shift_id, r.shift_name);
    }
    return [...map.entries()].map(([id, name]) => ({ id, name }));
  }, [summary]);

  const resetFilter = () => {
    setDate(todayISO());
    setEmployeeId('semua');
    setShiftId('semua');
  };

  const activeFilterCount =
    (date !== todayISO() ? 1 : 0) + (employeeId !== 'semua' ? 1 : 0) + (shiftId !== 'semua' ? 1 : 0);

  const employeeName = employeeOptions.data?.find((e) => String(e.id) === employeeId)?.name;
  const shiftName = shiftOptions.find((s) => String(s.id) === shiftId)?.name;
  const filterHint =
    activeFilterCount === 0
      ? null
      : [
          date !== todayISO() ? formatTanggalLong(date) : null,
          employeeId !== 'semua' ? (employeeName ?? 'Pegawai') : null,
          shiftId !== 'semua' ? (shiftName ?? 'Shift') : null,
        ]
          .filter(Boolean)
          .join(' • ');

  const counts = summary?.counts;

  return (
    <div className="w-full min-w-0 space-y-3 sm:space-y-5">
      {/* Banner sapaan */}
      <motion.div
        initial={{ opacity: 0, y: -12 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.4 }}
        className="relative overflow-hidden rounded-2xl bg-gradient-to-br from-[#2563EB] to-[#1D4ED8] p-4 text-white shadow-lg sm:p-5"
      >
        <div className="pointer-events-none absolute -right-10 -top-14 h-48 w-48 rounded-full bg-white/10" />
        <div className="pointer-events-none absolute -bottom-16 right-24 h-40 w-40 rounded-full bg-white/10" />
        <div className="relative flex flex-wrap items-center gap-3 sm:gap-4">
          <Avatar className="h-10 w-10 shrink-0 sm:h-12 sm:w-12">
            <AvatarFallback className="bg-white/20 text-base font-bold text-white sm:text-lg">
              {initials(user?.name)}
            </AvatarFallback>
          </Avatar>
          <div className="min-w-0 flex-1 basis-40">
            <p className="truncate text-base font-bold sm:text-xl">Halo, {user?.name ?? 'Owner'}</p>
            <p className="mt-0.5 flex min-w-0 items-center gap-1.5 truncate text-xs text-white/85 sm:text-sm">
              <CalendarDays className="h-3.5 w-3.5 shrink-0" />
              <span className="truncate">{formatTanggalLong(summary?.date ?? date)}</span>
            </p>
          </div>
          <Button
            variant="secondary"
            size="sm"
            onClick={() => dashboardQuery.refetch()}
            className="shrink-0 bg-white/15 text-white hover:bg-white/25 hover:text-white"
          >
            <RefreshCw className={`h-4 w-4 ${dashboardQuery.isFetching ? 'animate-spin' : ''}`} />
            <span className="hidden sm:inline">Muat Ulang</span>
          </Button>
        </div>
      </motion.div>

      {/* Filter */}
      <motion.div
        initial={{ opacity: 0, y: 8 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.3, delay: 0.05 }}
        className="flex items-start justify-end gap-2"
      >
        <div className="min-w-0 flex-1">
          <ActiveFilterHint text={filterHint ? `Filter: ${filterHint}` : null} />
        </div>
        <FilterDrawer activeCount={activeFilterCount} title="Filter Dashboard" onReset={resetFilter}>
          <div className="space-y-1.5">
            <Label htmlFor="filter-date">Tanggal</Label>
            <Input
              id="filter-date"
              type="date"
              value={date}
              max={todayISO()}
              onChange={(e) => e.target.value && setDate(e.target.value)}
            />
          </div>
          <div className="space-y-1.5">
            <Label>Pegawai</Label>
            <Select value={employeeId} onValueChange={setEmployeeId}>
              <SelectTrigger>
                <SelectValue placeholder="Semua pegawai" />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="semua">Semua pegawai</SelectItem>
                {(employeeOptions.data ?? []).map((e) => (
                  <SelectItem key={e.id} value={String(e.id)}>
                    {e.name} ({e.employee_code})
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label>Shift</Label>
            <Select value={shiftId} onValueChange={setShiftId}>
              <SelectTrigger>
                <SelectValue placeholder="Semua shift" />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="semua">Semua shift</SelectItem>
                {shiftOptions.map((s) => (
                  <SelectItem key={s.id} value={String(s.id)}>
                    {s.name}
                  </SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
        </FilterDrawer>
      </motion.div>

      {/* Ringkasan */}
      {dashboardQuery.isLoading ? (
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 sm:gap-4 xl:grid-cols-6">
          {Array.from({ length: 6 }).map((_, i) => (
            <Skeleton key={i} className="h-16 sm:h-[72px]" />
          ))}
        </div>
      ) : dashboardQuery.isError ? (
        <Card>
          <CardContent className="flex flex-col items-center gap-3 p-8 text-center">
            <p className="font-semibold text-destructive">Gagal memuat dashboard</p>
            <p className="text-sm text-muted-foreground">{getErrorMessage(dashboardQuery.error)}</p>
            <Button variant="outline" size="sm" onClick={() => dashboardQuery.refetch()}>
              <RefreshCw className="h-4 w-4" /> Coba Lagi
            </Button>
          </CardContent>
        </Card>
      ) : (
        counts && (
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 sm:gap-4 xl:grid-cols-6">
            <StatCard title="Total Pegawai" value={counts.total_employees} icon={Users} tone="blue" index={0} />
            <StatCard title="Hadir" value={counts.hadir} icon={CheckCircle2} tone="green" index={1} />
            <StatCard title="Terlambat" value={counts.terlambat} icon={Clock3} tone="amber" index={2} />
            <StatCard title="Belum Hadir" value={counts.belum_hadir} icon={UserX} tone="red" index={3} />
            <StatCard title="Sedang Kerja" value={counts.sedang_kerja} icon={Briefcase} tone="sky" index={4} />
            <StatCard title="Sudah Checkout" value={counts.sudah_checkout} icon={LogOut} tone="teal" index={5} />
          </div>
        )
      )}

      {/* Ringkasan jam kerja & lembur (tanpa nominal gaji) */}
      {summary?.payroll && counts && (
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-2 sm:gap-4">
          <StatCard
            title="Jam Kerja Normal"
            value={formatWorkMinutes(summary.payroll.total_normal_minutes)}
            subtitle={`${summary.payroll.total_normal_hours.toFixed(2)} jam`}
            icon={Hourglass}
            tone="emerald"
            index={0}
          />
          <StatCard
            title="Lembur"
            value={formatOvertime(summary.payroll.total_overtime_minutes)}
            subtitle="Total menit lembur"
            icon={Timer}
            tone="violet"
            index={1}
          />
        </div>
      )}

      {/* Visualisasi */}
      {dashboardQuery.isLoading ? (
        <div className="grid grid-cols-1 gap-3 sm:gap-4 lg:grid-cols-2">
          {Array.from({ length: 4 }).map((_, i) => (
            <Skeleton key={i} className="h-60 sm:h-64" />
          ))}
        </div>
      ) : (
        counts &&
        summary && (
          <div>
            <div className="mb-3 flex flex-wrap items-center gap-2">
              <h2 className="min-w-0 flex-1 truncate text-base font-bold sm:text-lg">
                Visualisasi
              </h2>
            </div>
            <div className="grid grid-cols-1 gap-3 sm:gap-4 lg:grid-cols-2">
              <AttendanceDonut counts={counts} />
              <ShiftBar rows={summary.rows} />
              <CheckinHistogram rows={summary.rows} />
              <TopOvertime rows={summary.rows} />
            </div>
          </div>
        )
      )}

      {/* Rincian pegawai */}
      <div className="min-w-0">
        <div className="mb-3 flex flex-wrap items-center gap-2">
          <h2 className="min-w-0 flex-1 truncate text-base font-bold sm:text-lg">
            Rincian Pegawai{' '}
            <span className="whitespace-nowrap text-sm font-medium text-muted-foreground">
              — {summary?.rows.length ?? 0} orang
            </span>
          </h2>
        </div>

        <Card className="overflow-hidden">
          <CardContent className="p-0">
            {dashboardQuery.isLoading ? (
              <div className="space-y-3 p-4">
                {Array.from({ length: 5 }).map((_, i) => (
                  <Skeleton key={i} className="h-12" />
                ))}
              </div>
            ) : !summary || summary.rows.length === 0 ? (
              <EmptyState
                icon={Users}
                title="Belum ada data"
                description="Tidak ada pegawai yang cocok dengan filter tanggal ini."
              />
            ) : (
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Pegawai</TableHead>
                    <TableHead className="hidden w-36 md:table-cell">Shift / Jadwal</TableHead>
                    <TableHead className="hidden w-24 sm:table-cell">Masuk</TableHead>
                    <TableHead className="hidden w-24 sm:table-cell">Pulang</TableHead>
                    <TableHead className="hidden w-24 lg:table-cell">Jam Kerja</TableHead>
                    <TableHead className="hidden w-24 lg:table-cell">Lembur</TableHead>
                    <TableHead className="w-[104px] text-right">Status</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {summary.rows.map((row, i) => (
                    <motion.tr
                      key={row.employee_id}
                      initial={{ opacity: 0, y: 8 }}
                      animate={{ opacity: 1, y: 0 }}
                      transition={{ duration: 0.25, delay: Math.min(i * 0.03, 0.5) }}
                      className="border-b transition-colors hover:bg-muted/50"
                    >
                      <TableCell>
                        <div className="flex items-center gap-3">
                          <Avatar className="h-8 w-8 shrink-0">
                            <AvatarFallback className={`text-xs font-bold ${avatarTone(row.employee_name)}`}>
                              {initials(row.employee_name)}
                            </AvatarFallback>
                          </Avatar>
                          <div className="min-w-0 flex-1">
                            <p className="truncate text-sm font-semibold">{row.employee_name}</p>
                            <p className="truncate text-xs text-muted-foreground">
                              {row.employee_code}
                              {row.overtime_minutes ? ` • Lembur ${formatOvertime(row.overtime_minutes)}` : ''}
                            </p>
                            <p className="truncate text-xs text-muted-foreground md:hidden">
                              {row.shift_name ?? scheduleLabel(row.schedule_status)}
                            </p>
                          </div>
                        </div>
                      </TableCell>
                      <TableCell className="hidden md:table-cell">
                        {row.shift_name ? (
                          <div>
                            <p className="text-sm font-medium">{row.shift_name}</p>
                            <p className="text-xs text-muted-foreground">
                              {row.shift_start}–{row.shift_end}
                            </p>
                          </div>
                        ) : (
                          <span className="text-sm text-muted-foreground">
                            {scheduleLabel(row.schedule_status)}
                          </span>
                        )}
                      </TableCell>
                      <TableCell className="hidden whitespace-nowrap tabular-nums sm:table-cell">
                        {formatJam(row.check_in_at)}
                      </TableCell>
                      <TableCell className="hidden whitespace-nowrap tabular-nums sm:table-cell">
                        {formatJam(row.check_out_at)}
                      </TableCell>
                      <TableCell className="hidden whitespace-nowrap tabular-nums lg:table-cell">
                        {formatWorkMinutes(row.normal_work_minutes)}
                      </TableCell>
                      <TableCell className="hidden whitespace-nowrap tabular-nums lg:table-cell">
                        {formatOvertime(row.overtime_minutes)}
                      </TableCell>
                      <TableCell className="text-right">
                        <div className="flex justify-end">
                          <StatusBadge status={row.attendance_status} />
                        </div>
                      </TableCell>
                    </motion.tr>
                  ))}
                </TableBody>
              </Table>
            )}
          </CardContent>
        </Card>

        <div className="mt-4 flex flex-col gap-2 sm:flex-row sm:justify-end">
          <Button variant="outline" asChild className="w-full sm:w-auto">
            <Link to="/reports">
              Buka Laporan Lengkap
              <ArrowRight className="h-4 w-4" />
            </Link>
          </Button>
        </div>
      </div>
    </div>
  );
}

function scheduleLabel(status?: string | null): string {
  switch (status) {
    case 'libur':
      return 'Libur';
    case 'cuti':
      return 'Cuti';
    case 'tidak_masuk':
      return 'Tidak masuk';
    case 'terjadwal':
      return 'Terjadwal';
    default:
      return 'Tidak terjadwal';
  }
}
