import { useEffect, useMemo, useState } from 'react';
import { motion } from 'framer-motion';
import {
  CalendarDays,
  CalendarCheck2,
  Palmtree,
  RefreshCw,
  Umbrella,
} from 'lucide-react';
import { useSchedules } from '@/hooks/use-schedules';
import { useEmployeeOptions } from '@/hooks/use-employees';
import { getErrorMessage } from '@/config/api';
import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Badge } from '@/components/ui/badge';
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
import { EmptyState } from '@/components/shared/empty-state';
import { Pagination } from '@/components/shared/pagination';
import { Skeleton } from '@/components/ui/skeleton';
import { ActiveFilterHint, FilterDrawer } from '@/components/shared/filter-drawer';
import { HeaderActions } from '@/components/layout/header-actions';
import type { ScheduleFilters, ScheduleStatus } from '@/types/schedule';
import { SCHEDULE_STATUS_OPTIONS } from '@/types/schedule';
import {
  avatarTone,
  formatTanggalShort,
  initials,
} from '@/lib/format';

const PAGE_SIZE = 10;

function next7DaysISO(): { from: string; to: string } {
  const from = new Date();
  const to = new Date();
  to.setDate(to.getDate() + 7);
  const fmt = (d: Date) =>
    `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  return { from: fmt(from), to: fmt(to) };
}

const DEFAULT_RANGE = next7DaysISO();

const STATUS_BADGE: Record<ScheduleStatus, { label: string; variant: 'success' | 'warning' | 'danger' | 'muted' | 'info' }> = {
  terjadwal: { label: 'Terjadwal', variant: 'success' },
  libur: { label: 'Libur', variant: 'muted' },
  cuti: { label: 'Cuti', variant: 'warning' },
  tidak_masuk: { label: 'Tidak Masuk', variant: 'danger' },
};

export function SchedulesPage() {
  const [dateFrom, setDateFrom] = useState(DEFAULT_RANGE.from);
  const [dateTo, setDateTo] = useState(DEFAULT_RANGE.to);
  const [employeeId, setEmployeeId] = useState('semua');
  const [shiftId, setShiftId] = useState('semua');
  const [status, setStatus] = useState('semua');
  const [page, setPage] = useState(1);

  const filters: ScheduleFilters = {
    date_from: dateFrom || undefined,
    date_to: dateTo || undefined,
    employee_id: employeeId !== 'semua' ? Number(employeeId) : undefined,
    shift_id: shiftId !== 'semua' ? Number(shiftId) : undefined,
    status: status !== 'semua' ? (status as ScheduleStatus) : undefined,
  };

  const schedulesQuery = useSchedules(filters);
  const employeeOptions = useEmployeeOptions();
  const rows = useMemo(() => schedulesQuery.data ?? [], [schedulesQuery.data]);

  useEffect(() => {
    setPage(1);
  }, [dateFrom, dateTo, employeeId, shiftId, status]);

  const shiftOptions = useMemo(() => {
    const map = new Map<number, string>();
    for (const r of rows) {
      if (r.shift_id && r.shift_name && !map.has(r.shift_id)) map.set(r.shift_id, r.shift_name);
    }
    return [...map.entries()].map(([id, name]) => ({ id, name }));
  }, [rows]);

  const summary = useMemo(() => {
    let terjadwal = 0;
    let libur = 0;
    let cuti = 0;
    for (const r of rows) {
      if (r.status === 'terjadwal') terjadwal += 1;
      else if (r.status === 'libur') libur += 1;
      else if (r.status === 'cuti' || r.status === 'tidak_masuk') cuti += 1;
    }
    return { terjadwal, libur, cuti, total: rows.length };
  }, [rows]);

  const resetFilter = () => {
    setDateFrom(DEFAULT_RANGE.from);
    setDateTo(DEFAULT_RANGE.to);
    setEmployeeId('semua');
    setShiftId('semua');
    setStatus('semua');
    setPage(1);
  };

  const activeFilterCount =
    (dateFrom !== DEFAULT_RANGE.from || dateTo !== DEFAULT_RANGE.to ? 1 : 0) +
    (employeeId !== 'semua' ? 1 : 0) +
    (shiftId !== 'semua' ? 1 : 0) +
    (status !== 'semua' ? 1 : 0);

  const employeeName = employeeOptions.data?.find((e) => String(e.id) === employeeId)?.name;
  const shiftName = shiftOptions.find((s) => String(s.id) === shiftId)?.name;
  const statusLabel = SCHEDULE_STATUS_OPTIONS.find((s) => s.value === status)?.label;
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

  const totalPages = Math.max(1, Math.ceil(rows.length / PAGE_SIZE));
  const safePage = Math.min(page, totalPages);
  const pagedRows = rows.slice((safePage - 1) * PAGE_SIZE, safePage * PAGE_SIZE);

  return (
    <div className="w-full min-w-0">
      <HeaderActions>
        <Button variant="outline" size="sm" onClick={() => schedulesQuery.refetch()} className="shrink-0">
          <RefreshCw className={`h-4 w-4 ${schedulesQuery.isFetching ? 'animate-spin' : ''}`} />
          <span className="hidden sm:inline">Muat Ulang</span>
        </Button>
      </HeaderActions>
      <p className="mb-4 text-sm text-muted-foreground sm:mb-5">
        Jadwal kerja pegawai.
      </p>

      {/* Filter */}
      <div className="mb-4 flex items-start justify-end gap-2 sm:mb-5">
        <div className="min-w-0 flex-1">
          <ActiveFilterHint text={filterHint ? `Filter: ${filterHint}` : null} />
        </div>
        <FilterDrawer activeCount={activeFilterCount} title="Filter Jadwal" onReset={resetFilter}>
          <div className="space-y-1.5">
            <Label htmlFor="sch-from">Dari Tanggal</Label>
            <Input
              id="sch-from"
              type="date"
              value={dateFrom}
              onChange={(e) => {
                setDateFrom(e.target.value);
                setPage(1);
              }}
            />
          </div>
          <div className="space-y-1.5">
            <Label htmlFor="sch-to">Sampai Tanggal</Label>
            <Input
              id="sch-to"
              type="date"
              value={dateTo}
              min={dateFrom}
              onChange={(e) => {
                setDateTo(e.target.value);
                setPage(1);
              }}
            />
          </div>
          <div className="space-y-1.5">
            <Label>Pegawai</Label>
            <Select
              value={employeeId}
              onValueChange={(v) => {
                setEmployeeId(v);
                setPage(1);
              }}
            >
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
            <Select
              value={shiftId}
              onValueChange={(v) => {
                setShiftId(v);
                setPage(1);
              }}
            >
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
            <Select
              value={status}
              onValueChange={(v) => {
                setStatus(v);
                setPage(1);
              }}
            >
              <SelectTrigger><SelectValue placeholder="Semua status" /></SelectTrigger>
              <SelectContent>
                <SelectItem value="semua">Semua status</SelectItem>
                {SCHEDULE_STATUS_OPTIONS.map((s) => (
                  <SelectItem key={s.value} value={s.value}>{s.label}</SelectItem>
                ))}
              </SelectContent>
            </Select>
          </div>
        </FilterDrawer>
      </div>

      {/* Ringkasan */}
      <div className="mb-4 grid grid-cols-2 gap-3 sm:mb-5 sm:gap-4 md:grid-cols-4">
        <StatCard title="Total Jadwal" value={summary.total} icon={CalendarDays} tone="blue" index={0} />
        <StatCard title="Terjadwal" value={summary.terjadwal} icon={CalendarCheck2} tone="green" index={1} />
        <StatCard title="Libur" value={summary.libur} icon={Palmtree} tone="slate" index={2} />
        <StatCard title="Cuti / Alfa" value={summary.cuti} icon={Umbrella} tone="amber" index={3} />
      </div>

      {/* Tabel */}
      <Card className="overflow-hidden">
        <CardContent className="p-0">
          {schedulesQuery.isLoading ? (
            <div className="space-y-3 p-4">
              {Array.from({ length: 6 }).map((_, i) => (
                <Skeleton key={i} className="h-12" />
              ))}
            </div>
          ) : schedulesQuery.isError ? (
            <div className="flex flex-col items-center gap-3 p-8 text-center">
              <p className="font-semibold text-destructive">Gagal memuat jadwal</p>
              <p className="max-w-md text-sm text-muted-foreground">{getErrorMessage(schedulesQuery.error)}</p>
              <Button variant="outline" size="sm" onClick={() => schedulesQuery.refetch()}>
                <RefreshCw className="h-4 w-4" /> Coba Lagi
              </Button>
            </div>
          ) : rows.length === 0 ? (
            <EmptyState
              icon={CalendarDays}
              title="Belum ada jadwal"
              description="Tidak ada jadwal pada rentang tanggal dan filter ini."
            />
          ) : (
            <>
              <Table>
                <TableHeader>
                  <TableRow>
                    <TableHead>Pegawai</TableHead>
                    <TableHead className="hidden w-32 md:table-cell">Tanggal</TableHead>
                    <TableHead className="hidden min-w-[140px] lg:table-cell">Shift</TableHead>
                    <TableHead className="w-[104px] text-right">Status</TableHead>
                  </TableRow>
                </TableHeader>
                <TableBody>
                  {pagedRows.map((r, i) => {
                    const meta = STATUS_BADGE[r.status] ?? { label: r.status, variant: 'muted' as const };
                    return (
                      <motion.tr
                        key={r.id}
                        initial={{ opacity: 0 }}
                        animate={{ opacity: 1 }}
                        transition={{ duration: 0.2, delay: Math.min(i * 0.02, 0.4) }}
                        className="border-b transition-colors hover:bg-muted/50"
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
                              </p>
                            </div>
                          </div>
                        </TableCell>
                        <TableCell className="hidden whitespace-nowrap tabular-nums md:table-cell">
                          {formatTanggalShort(r.date)}
                        </TableCell>
                        <TableCell className="hidden lg:table-cell">
                          {r.shift_name ? (
                            <div className="min-w-0">
                              <p className="truncate text-sm font-medium">{r.shift_name}</p>
                              <p className="whitespace-nowrap text-xs tabular-nums text-muted-foreground">
                                {r.shift_start}–{r.shift_end}
                              </p>
                            </div>
                          ) : (
                            <span className="text-sm text-muted-foreground">-</span>
                          )}
                        </TableCell>
                        <TableCell className="text-right">
                          <div className="flex justify-end">
                            <Badge variant={meta.variant} className="shrink-0 whitespace-nowrap">
                              {meta.label}
                            </Badge>
                          </div>
                        </TableCell>
                      </motion.tr>
                    );
                  })}
                </TableBody>
              </Table>
              <Pagination page={safePage} total={rows.length} limit={PAGE_SIZE} onPageChange={setPage} />
            </>
          )}
        </CardContent>
      </Card>
      <p className="mt-3 text-xs text-muted-foreground">
        Maksimal 500 data ditampilkan.
      </p>
    </div>
  );
}
