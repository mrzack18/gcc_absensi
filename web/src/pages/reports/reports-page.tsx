import { useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  CheckCircle2,
  ClipboardList,
  Clock3,
  Download,
  Eye,
  Loader2,
  LogOut,
  RefreshCw,
} from 'lucide-react';
import {
  Hourglass,
  Timer,
} from 'lucide-react';
import { exportReportsCsv, useReports } from '@/hooks/use-reports';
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
import { StatusBadge, STATUS_OPTIONS } from '@/components/shared/status-badge';
import { EmptyState } from '@/components/shared/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { HeaderActions } from '@/components/layout/header-actions';
import { ActiveFilterHint, FilterDrawer } from '@/components/shared/filter-drawer';
import type { ReportFilters } from '@/types/report';
import type { AttendanceStatus } from '@/types/dashboard';
import {
  avatarTone,
  formatJam,
  formatOvertime,
  formatRupiah,
  formatTanggalShort,
  formatWorkMinutes,
  initials,
  last7DaysISO,
} from '@/lib/format';

const DEFAULT_RANGE = last7DaysISO();

export function ReportsPage() {
  const navigate = useNavigate();
  const [dateFrom, setDateFrom] = useState(DEFAULT_RANGE.from);
  const [dateTo, setDateTo] = useState(DEFAULT_RANGE.to);
  const [employeeId, setEmployeeId] = useState('semua');
  const [shiftId, setShiftId] = useState('semua');
  const [status, setStatus] = useState('semua');
  const [exporting, setExporting] = useState(false);
  const [exportError, setExportError] = useState<string | null>(null);

  const filters: ReportFilters = {
    date_from: dateFrom || undefined,
    date_to: dateTo || undefined,
    employee_id: employeeId !== 'semua' ? Number(employeeId) : undefined,
    shift_id: shiftId !== 'semua' ? Number(shiftId) : undefined,
    status: status !== 'semua' ? (status as AttendanceStatus) : undefined,
  };

  const reportsQuery = useReports(filters);
  const employeeOptions = useEmployeeOptions();
  const rows = reportsQuery.data ?? [];

  const shiftOptions = useMemo(() => {
    const map = new Map<number, string>();
    for (const r of rows) {
      if (r.shift_id && r.shift_name && !map.has(r.shift_id)) map.set(r.shift_id, r.shift_name);
    }
    return [...map.entries()].map(([id, name]) => ({ id, name }));
  }, [rows]);

  const summary = useMemo(() => {
    let hadir = 0;
    let terlambat = 0;
    let belumCheckout = 0;
    let totalWorkMinutes = 0;
    let totalOvertime = 0;
    for (const r of rows) {
      if (r.status === 'hadir') hadir += 1;
      else if (r.status === 'terlambat') terlambat += 1;
      else if (r.status === 'belum_checkout') belumCheckout += 1;
      totalWorkMinutes += r.normal_work_minutes || 0;
      totalOvertime += r.overtime_minutes || 0;
    }
    return {
      hadir, terlambat, belumCheckout, total: rows.length,
      totalWorkMinutes, totalOvertime,
    };
  }, [rows]);

  const resetFilter = () => {
    setDateFrom(DEFAULT_RANGE.from);
    setDateTo(DEFAULT_RANGE.to);
    setEmployeeId('semua');
    setShiftId('semua');
    setStatus('semua');
  };

  const activeFilterCount =
    (dateFrom !== DEFAULT_RANGE.from || dateTo !== DEFAULT_RANGE.to ? 1 : 0) +
    (employeeId !== 'semua' ? 1 : 0) +
    (shiftId !== 'semua' ? 1 : 0) +
    (status !== 'semua' ? 1 : 0);

  const employeeName = employeeOptions.data?.find((e) => String(e.id) === employeeId)?.name;
  const shiftName = shiftOptions.find((s) => String(s.id) === shiftId)?.name;
  const statusLabel = STATUS_OPTIONS.find((s) => s.value === status)?.label;
  const filterHint =
    activeFilterCount === 0
      ? null
      : [
          dateFrom !== DEFAULT_RANGE.from || dateTo !== DEFAULT_RANGE.to
            ? `${formatTanggalShort(dateFrom)} – ${formatTanggalShort(dateTo)}`
            : null,
          employeeId !== 'semua' ? (employeeName ?? 'Pegawai') : null,
          shiftId !== 'semua' ? (shiftName ?? 'Shift') : null,
          status !== 'semua' ? (statusLabel ?? 'Status') : null,
        ]
          .filter(Boolean)
          .join(' • ');

  const handleExport = async () => {
    setExporting(true);
    setExportError(null);
    try {
      await exportReportsCsv(filters);
    } catch (err) {
      setExportError(getErrorMessage(err, 'Gagal mengekspor CSV'));
    } finally {
      setExporting(false);
    }
  };

  return (
    <div className="w-full min-w-0">
      <HeaderActions>
        <Button variant="outline" size="sm" onClick={() => reportsQuery.refetch()} className="shrink-0">
          <RefreshCw className={`h-4 w-4 ${reportsQuery.isFetching ? 'animate-spin' : ''}`} />
          <span className="hidden sm:inline">Muat Ulang</span>
        </Button>
        <Button size="sm" onClick={handleExport} disabled={exporting || rows.length === 0} className="shrink-0">
          {exporting ? <Loader2 className="h-4 w-4 animate-spin" /> : <Download className="h-4 w-4" />}
          <span className="hidden sm:inline">Export CSV</span>
        </Button>
      </HeaderActions>
      <p className="mb-4 text-sm text-muted-foreground sm:mb-5">
        Riwayat kehadiran pegawai beserta detail check-in dan check-out.
      </p>

      {exportError && (
        <div className="mb-4 rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
          {exportError}
        </div>
      )}

      {/* Filter */}
      <div className="mb-4 flex items-start justify-end gap-2 sm:mb-5">
        <div className="min-w-0 flex-1">
          <ActiveFilterHint text={filterHint ? `Filter: ${filterHint}` : null} />
        </div>
        <FilterDrawer activeCount={activeFilterCount} title="Filter Laporan" onReset={resetFilter}>
          <div className="space-y-1.5">
            <Label htmlFor="rep-from">Dari Tanggal</Label>
            <Input id="rep-from" type="date" value={dateFrom} onChange={(e) => setDateFrom(e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="rep-to">Sampai Tanggal</Label>
            <Input id="rep-to" type="date" value={dateTo} min={dateFrom} onChange={(e) => setDateTo(e.target.value)} />
          </div>
          <div className="space-y-1.5">
            <Label>Pegawai</Label>
            <Select value={employeeId} onValueChange={setEmployeeId}>
              <SelectTrigger><SelectValue placeholder="Semua pegawai" /></SelectTrigger>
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
              <SelectTrigger><SelectValue placeholder="Semua shift" /></SelectTrigger>
              <SelectContent>
                <SelectItem value="semua">Semua shift</SelectItem>
                {shiftOptions.map((s) => (
                  <SelectItem key={s.id} value={String(s.id)}>{s.name}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
          <div className="space-y-1.5">
            <Label>Status</Label>
            <Select value={status} onValueChange={setStatus}>
              <SelectTrigger><SelectValue placeholder="Semua status" /></SelectTrigger>
              <SelectContent>
                <SelectItem value="semua">Semua status</SelectItem>
                {STATUS_OPTIONS.map((s) => (
                  <SelectItem key={s.value} value={s.value}>{s.label}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
        </FilterDrawer>
      </div>

      {/* Ringkasan */}
      <div className="mb-3 grid grid-cols-2 gap-3 sm:mb-4 sm:gap-4 md:grid-cols-4">
        <StatCard title="Total Data" value={summary.total} icon={ClipboardList} tone="blue" index={0} />
        <StatCard title="Hadir" value={summary.hadir} icon={CheckCircle2} tone="green" index={1} />
        <StatCard title="Terlambat" value={summary.terlambat} icon={Clock3} tone="amber" index={2} />
        <StatCard title="Blm Checkout" value={summary.belumCheckout} icon={LogOut} tone="sky" index={3} />
      </div>
      <div className="mb-4 grid grid-cols-2 gap-3 sm:mb-5 sm:gap-4 md:grid-cols-2">
        <StatCard
          title="Total Jam Kerja Normal"
          value={formatWorkMinutes(summary.totalWorkMinutes)}
          subtitle={`${(summary.totalWorkMinutes / 60).toFixed(2)} jam`}
          icon={Hourglass}
          tone="emerald"
          index={0}
        />
        <StatCard
          title="Total Lembur"
          value={formatOvertime(summary.totalOvertime)}
          subtitle="Total menit lembur"
          icon={Timer}
          tone="violet"
          index={1}
        />
      </div>
      <p className="mb-4 -mt-2 text-xs text-muted-foreground sm:mb-5">
        Nominal gaji & lembur tersedia di menu{' '}
        <span className="font-semibold">Penggajian → Pengaturan Gaji</span> berdasarkan periode gaji tiap pegawai.
      </p>

      {/* Tabel */}
      <Card className="overflow-hidden">
        <CardContent className="p-0">
          {reportsQuery.isLoading ? (
            <div className="space-y-3 p-4">
              {Array.from({ length: 6 }).map((_, i) => (
                <Skeleton key={i} className="h-12" />
              ))}
            </div>
          ) : reportsQuery.isError ? (
            <div className="flex flex-col items-center gap-3 p-8 text-center">
              <p className="font-semibold text-destructive">Gagal memuat laporan</p>
              <p className="text-sm text-muted-foreground">{getErrorMessage(reportsQuery.error)}</p>
              <Button variant="outline" size="sm" onClick={() => reportsQuery.refetch()}>
                <RefreshCw className="h-4 w-4" /> Coba Lagi
              </Button>
            </div>
          ) : rows.length === 0 ? (
            <EmptyState
              icon={ClipboardList}
              title="Belum ada laporan"
              description="Tidak ada data absensi pada rentang tanggal dan filter ini."
            />
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Pegawai</TableHead>
                  <TableHead className="hidden w-28 md:table-cell">Tanggal</TableHead>
                  <TableHead className="hidden w-36 lg:table-cell">Shift</TableHead>
                  <TableHead className="hidden w-24 sm:table-cell">Masuk</TableHead>
                  <TableHead className="hidden w-24 sm:table-cell">Pulang</TableHead>
                  <TableHead className="hidden w-24 lg:table-cell">Jam Kerja</TableHead>
                  <TableHead className="hidden w-20 lg:table-cell">Lembur</TableHead>
                  <TableHead className="w-[104px] text-right">Status</TableHead>
                  <TableHead className="w-[56px] text-right">
                    <span className="sr-only">Aksi</span>
                  </TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {rows.map((r, i) => (
                  <motion.tr
                    key={r.id}
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 0.2, delay: Math.min(i * 0.02, 0.4) }}
                    onClick={() => navigate(`/reports/${r.id}`)}
                    className="cursor-pointer border-b transition-colors hover:bg-muted/50"
                  >
                    <TableCell>
                      <div className="flex items-center gap-3">
                        <Avatar className="h-8 w-8 shrink-0">
                          <AvatarFallback className={`text-xs font-bold ${avatarTone(r.employee_name)}`}>
                            {initials(r.employee_name)}
                          </AvatarFallback>
                        </Avatar>
                        <div className="min-w-0 flex-1">
                          <p className="truncate text-sm font-semibold">{r.employee_name}</p>
                          <p className="truncate text-xs text-muted-foreground">
                            {r.employee_code} • {formatTanggalShort(r.date)}
                            {r.overtime_minutes ? ` • Lembur ${formatOvertime(r.overtime_minutes)}` : ''}
                          </p>
                        </div>
                      </div>
                    </TableCell>
                    <TableCell className="hidden whitespace-nowrap md:table-cell">
                      {formatTanggalShort(r.date)}
                    </TableCell>
                    <TableCell className="hidden lg:table-cell">
                      {r.shift_name ? (
                        <div>
                          <p className="text-sm font-medium">{r.shift_name}</p>
                          <p className="text-xs text-muted-foreground">{r.shift_start}–{r.shift_end}</p>
                        </div>
                      ) : (
                        <span className="text-sm text-muted-foreground">-</span>
                      )}
                    </TableCell>
                    <TableCell className="hidden whitespace-nowrap tabular-nums sm:table-cell">{formatJam(r.check_in_at)}</TableCell>
                    <TableCell className="hidden whitespace-nowrap tabular-nums sm:table-cell">{formatJam(r.check_out_at)}</TableCell>
                    <TableCell className="hidden whitespace-nowrap tabular-nums lg:table-cell">{formatWorkMinutes(r.normal_work_minutes)}</TableCell>
                    <TableCell className="hidden whitespace-nowrap tabular-nums lg:table-cell">{formatOvertime(r.overtime_minutes)}</TableCell>
                    <TableCell className="text-right">
                      <div className="flex justify-end">
                        <StatusBadge status={r.status} />
                      </div>
                    </TableCell>
                    <TableCell className="text-right">
                      <div className="flex justify-end">
                        <Button
                          variant="ghost"
                          size="icon"
                          title="Lihat detail"
                          aria-label={`Lihat detail ${r.employee_name}`}
                          className="h-8 w-8 sm:h-9 sm:w-9"
                          onClick={(e) => {
                            e.stopPropagation();
                            navigate(`/reports/${r.id}`);
                          }}
                        >
                          <Eye className="h-4 w-4" />
                        </Button>
                      </div>
                    </TableCell>
                  </motion.tr>
                ))}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>
      <p className="mt-3 text-xs text-muted-foreground">
        Klik baris untuk melihat detail. Maksimal 500 data terbaru ditampilkan — gunakan Export CSV untuk data lengkap.
      </p>
    </div>
  );
}
