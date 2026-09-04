import { useMemo, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { motion } from 'framer-motion';
import {
  CheckCircle2,
  ClipboardList,
  Clock3,
  Download,
  Loader2,
  LogOut,
  RefreshCw,
  RotateCcw,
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
import { PageHeader } from '@/components/shared/page-header';
import { StatCard } from '@/components/shared/stat-card';
import { StatusBadge, STATUS_OPTIONS } from '@/components/shared/status-badge';
import { EmptyState } from '@/components/shared/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import type { ReportFilters } from '@/types/report';
import type { AttendanceStatus } from '@/types/dashboard';
import {
  avatarTone,
  formatJam,
  formatOvertime,
  formatTanggalShort,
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
    for (const r of rows) {
      if (r.status === 'hadir') hadir += 1;
      else if (r.status === 'terlambat') terlambat += 1;
      else if (r.status === 'belum_checkout') belumCheckout += 1;
    }
    return { hadir, terlambat, belumCheckout, total: rows.length };
  }, [rows]);

  const hasFilter =
    employeeId !== 'semua' || shiftId !== 'semua' || status !== 'semua' ||
    dateFrom !== DEFAULT_RANGE.from || dateTo !== DEFAULT_RANGE.to;

  const resetFilter = () => {
    setDateFrom(DEFAULT_RANGE.from);
    setDateTo(DEFAULT_RANGE.to);
    setEmployeeId('semua');
    setShiftId('semua');
    setStatus('semua');
  };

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
      <PageHeader
        title="Laporan Absensi"
        description="Riwayat kehadiran pegawai beserta detail check-in dan check-out."
        actions={
          <>
            <Button variant="outline" size="sm" onClick={() => reportsQuery.refetch()} className="shrink-0">
              <RefreshCw className={`h-4 w-4 ${reportsQuery.isFetching ? 'animate-spin' : ''}`} />
              <span className="hidden sm:inline">Muat Ulang</span>
            </Button>
            <Button size="sm" onClick={handleExport} disabled={exporting || rows.length === 0} className="shrink-0">
              {exporting ? <Loader2 className="h-4 w-4 animate-spin" /> : <Download className="h-4 w-4" />}
              <span className="sm:hidden">Export</span>
              <span className="hidden sm:inline">Export CSV</span>
            </Button>
          </>
        }
      />

      {exportError && (
        <div className="mb-4 rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
          {exportError}
        </div>
      )}

      {/* Filter */}
      <Card className="mb-4 sm:mb-5">
        <CardContent className="grid grid-cols-1 gap-3 p-4 sm:grid-cols-2 sm:p-5 lg:grid-cols-3 xl:grid-cols-[1fr_1fr_1fr_1fr_1fr_auto] xl:items-end">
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
          <div className="flex items-end sm:col-span-2 lg:col-span-3 xl:col-span-1">
            <Button variant="outline" onClick={resetFilter} disabled={!hasFilter} className="w-full xl:w-auto xl:whitespace-nowrap">
              <RotateCcw className="h-4 w-4" />
              Reset
            </Button>
          </div>
        </CardContent>
      </Card>

      {/* Ringkasan */}
      <div className="mb-4 grid grid-cols-2 gap-3 sm:mb-5 sm:gap-4 md:grid-cols-4">
        <StatCard title="Total Data" value={summary.total} icon={ClipboardList} tone="blue" index={0} />
        <StatCard title="Hadir" value={summary.hadir} icon={CheckCircle2} tone="green" index={1} />
        <StatCard title="Terlambat" value={summary.terlambat} icon={Clock3} tone="amber" index={2} />
        <StatCard title="Blm Checkout" value={summary.belumCheckout} icon={LogOut} tone="sky" index={3} />
      </div>

      {/* Tabel */}
      <Card className="overflow-hidden">
        <CardContent className="p-0">
          {reportsQuery.isLoading ? (
            <div className="space-y-3 p-4">
              {Array.from({ length: 6 }).map((_, i) => (
                <Skeleton key={i} className="h-14" />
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
                  <TableHead className="min-w-[220px]">Pegawai</TableHead>
                  <TableHead className="hidden w-28 md:table-cell">Tanggal</TableHead>
                  <TableHead className="hidden w-36 lg:table-cell">Shift</TableHead>
                  <TableHead className="hidden w-24 sm:table-cell">Masuk</TableHead>
                  <TableHead className="hidden w-24 sm:table-cell">Pulang</TableHead>
                  <TableHead className="w-[124px] text-right">Status</TableHead>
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
                        <Avatar className="h-9 w-9 shrink-0">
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
                    <TableCell className="text-right">
                      <div className="flex justify-end">
                        <StatusBadge status={r.status} />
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
