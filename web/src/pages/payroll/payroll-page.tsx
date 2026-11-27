import { useMemo, useState } from 'react';
import { motion } from 'framer-motion';
import {
  CalendarClock,
  CalendarDays,
  CircleDollarSign,
  Coins,
  Pencil,
  RefreshCw,
  Settings as SettingsIcon,
  Timer,
  TrendingUp,
  Users,
} from 'lucide-react';
import { useEmployees } from '@/hooks/use-employees';
import {
  usePayrollSettings,
  usePayrollSettingsList,
  usePayrollSummary,
} from '@/hooks/use-payroll';
import { getErrorMessage } from '@/config/api';
import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card';
import { Skeleton } from '@/components/ui/skeleton';
import { HeaderActions } from '@/components/layout/header-actions';
import { EmptyState } from '@/components/shared/empty-state';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { Label } from '@/components/ui/label';
import type { Employee } from '@/types/employee';
import {
  avatarTone,
  formatRupiah,
  formatTanggalLong,
  initials,
} from '@/lib/format';
import { GlobalSettingsForm } from './global-settings-form';
import { EmployeeOverrideDialog } from './employee-override-dialog';

export function PayrollPage() {
  const globalQuery = usePayrollSettings(null);
  const listQuery = usePayrollSettingsList();
  const employeesQuery = useEmployees({ limit: 500 });
  const [editing, setEditing] = useState<Employee | null>(null);

  // Pilih pegawai untuk melihat pay period summary
  const firstEmpId = employeesQuery.data?.rows?.[0]?.id;
  const [summaryEmployeeId, setSummaryEmployeeId] = useState<number | null>(null);
  const targetSummaryId = summaryEmployeeId ?? firstEmpId ?? null;
  const summaryQuery = usePayrollSummary(targetSummaryId);

  const overrideByEmp = useMemo(() => {
    const map = new Map<number, ReturnType<typeof listQuery.data>['overrides'][number]>();
    for (const o of listQuery.data?.overrides ?? []) {
      map.set(o.employee_id!, o);
    }
    return map;
  }, [listQuery.data]);

  return (
    <div className="w-full min-w-0 space-y-4 sm:space-y-5">
      <HeaderActions>
        <Button
          variant="outline"
          size="sm"
          onClick={() => {
            globalQuery.refetch();
            listQuery.refetch();
            employeesQuery.refetch();
            summaryQuery.refetch();
          }}
          className="shrink-0"
        >
          <RefreshCw className={`h-4 w-4 ${globalQuery.isFetching ? 'animate-spin' : ''}`} />
          <span className="hidden sm:inline">Muat Ulang</span>
        </Button>
      </HeaderActions>

      <p className="text-sm text-muted-foreground">
        Konfigurasi gaji, hari & jam kerja, dan tanggal pembayaran. Nominal gaji dihitung
        otomatis per periode gaji tiap pegawai.
      </p>

      {/* Pengaturan Global */}
      <motion.div initial={{ opacity: 0, y: 8 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.3 }}>
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-base">
              <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-blue-100 text-blue-600">
                <SettingsIcon className="h-4 w-4" />
              </span>
              Pengaturan Global
            </CardTitle>
            <CardDescription>
              Berlaku untuk semua pegawai kecuali ada override per pegawai di bawah.
            </CardDescription>
          </CardHeader>
          <CardContent>
            {globalQuery.isLoading ? (
              <div className="space-y-3">
                {Array.from({ length: 7 }).map((_, i) => (
                  <Skeleton key={i} className="h-9" />
                ))}
              </div>
            ) : globalQuery.isError ? (
              <div className="rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
                {getErrorMessage(globalQuery.error)}
              </div>
            ) : (
              <GlobalSettingsForm initial={globalQuery.data} />
            )}
          </CardContent>
        </Card>
      </motion.div>

      {/* Pay Period Summary */}
      <motion.div
        initial={{ opacity: 0, y: 8 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.3, delay: 0.06 }}
      >
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-base">
              <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-amber-100 text-amber-600">
                <CalendarClock className="h-4 w-4" />
              </span>
              Periode Gaji Berjalan
            </CardTitle>
            <CardDescription>
              Hitung otomatis dari tanggal payday pegawai. Pilih pegawai untuk melihat
              periode & total gaji.
            </CardDescription>
          </CardHeader>
          <CardContent className="space-y-4">
            {employeesQuery.isLoading ? (
              <Skeleton className="h-10" />
            ) : (
              <div className="grid grid-cols-1 gap-3 sm:grid-cols-[200px_1fr] sm:items-center">
                <Label>Pegawai</Label>
                <Select
                  value={String(targetSummaryId ?? '')}
                  onValueChange={(v) => setSummaryEmployeeId(Number(v))}
                >
                  <SelectTrigger>
                    <SelectValue placeholder="Pilih pegawai" />
                  </SelectTrigger>
                  <SelectContent>
                    {(employeesQuery.data?.rows ?? []).map((e) => (
                      <SelectItem key={e.id} value={String(e.id)}>
                        {e.name} {e.payday ? `(tgl ${e.payday})` : '(payday belum diatur)'}
                      </SelectItem>
                    ))}
                  </SelectContent>
                </Select>
              </div>
            )}

            {summaryQuery.isLoading ? (
              <div className="space-y-3">
                {Array.from({ length: 3 }).map((_, i) => (
                  <Skeleton key={i} className="h-12" />
                ))}
              </div>
            ) : summaryQuery.isError ? (
              <div className="rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
                {getErrorMessage(summaryQuery.error)}
              </div>
            ) : summaryQuery.data ? (
              <PayPeriodBlock summary={summaryQuery.data} />
            ) : null}
          </CardContent>
        </Card>
      </motion.div>

      {/* Override per pegawai */}
      <motion.div
        initial={{ opacity: 0, y: 8 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.3, delay: 0.12 }}
      >
        <Card>
          <CardHeader>
            <CardTitle className="flex items-center gap-2 text-base">
              <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-violet-100 text-violet-600">
                <Users className="h-4 w-4" />
              </span>
              Override per Pegawai
              <Badge variant="secondary" className="ml-1">
                {(listQuery.data?.overrides ?? []).length}
              </Badge>
            </CardTitle>
            <CardDescription>
              Atur nilai khusus untuk pegawai tertentu (gaji, tarif, multiplier lembur).
            </CardDescription>
          </CardHeader>
          <CardContent className="p-0">
            {employeesQuery.isLoading ? (
              <div className="space-y-3 p-4">
                {Array.from({ length: 4 }).map((_, i) => (
                  <Skeleton key={i} className="h-14" />
                ))}
              </div>
            ) : employeesQuery.isError ? (
              <div className="m-4 rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
                {getErrorMessage(employeesQuery.error)}
              </div>
            ) : (employeesQuery.data?.rows ?? []).length === 0 ? (
              <EmptyState
                icon={Users}
                title="Belum ada pegawai"
                description="Tambahkan pegawai terlebih dahulu di menu Pegawai."
              />
            ) : (
              <ul className="divide-y">
                {(employeesQuery.data?.rows ?? []).map((emp) => {
                  const ov = overrideByEmp.get(emp.id);
                  return (
                    <li
                      key={emp.id}
                      className="flex items-center gap-3 px-4 py-3 hover:bg-muted/30"
                    >
                      <Avatar className="h-9 w-9 shrink-0">
                        <AvatarFallback className={`text-xs font-bold ${avatarTone(emp.name)}`}>
                          {initials(emp.name)}
                        </AvatarFallback>
                      </Avatar>
                      <div className="min-w-0 flex-1">
                        <p className="truncate text-sm font-semibold">{emp.name}</p>
                        <p className="truncate text-xs text-muted-foreground">
                          {emp.employee_code} • Gaji tgl {emp.payday ?? '-'} • Mulai kerja {emp.hire_date ?? '-'} • {ov
                            ? <>Override — {formatRupiah(ov.hourly_rate)}/jam · Lembur {ov.overtime_multiplier}x</>
                            : <>Global — {formatRupiah(globalQuery.data?.hourly_rate ?? 10000)}/jam · Lembur {globalQuery.data?.overtime_multiplier ?? 1.5}x</>}
                        </p>
                      </div>
                      {ov && <Badge variant="default" className="shrink-0">Custom</Badge>}
                      <Button
                        variant={ov ? 'default' : 'outline'}
                        size="sm"
                        className="shrink-0"
                        onClick={() => setEditing(emp)}
                      >
                        <Pencil className="h-4 w-4" />
                        <span className="hidden sm:inline">{ov ? 'Edit' : 'Atur'}</span>
                      </Button>
                    </li>
                  );
                })}
              </ul>
            )}
          </CardContent>
        </Card>
      </motion.div>

      {editing && (
        <EmployeeOverrideDialog
          open={!!editing}
          onOpenChange={(o) => !o && setEditing(null)}
          employeeId={editing.id}
          employeeName={editing.name}
          employeeCode={editing.employee_code}
          current={globalQuery.data ?? undefined}
        />
      )}
    </div>
  );
}

function PayPeriodBlock({ summary }: { summary: ReturnType<typeof usePayrollSummary>['data'] }) {
  if (!summary) return null;
  const { employee, pay_period, settings, totals, message } = summary;

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center gap-3 rounded-lg bg-muted/40 px-3 py-2.5">
        <Avatar className="h-9 w-9 shrink-0">
          <AvatarFallback className={`text-xs font-bold ${avatarTone(employee.name)}`}>
            {initials(employee.name)}
          </AvatarFallback>
        </Avatar>
        <div className="min-w-0 flex-1">
          <p className="truncate text-sm font-semibold">{employee.name}</p>
          <p className="truncate text-xs text-muted-foreground">
            {employee.employee_code} • Payday: <span className="font-semibold">tanggal {employee.payday ?? '?'} setiap bulan</span>
          </p>
        </div>
      </div>

      {message && (
        <div className="rounded-lg border border-amber-200 bg-amber-50 px-3 py-2.5 text-sm text-amber-700">
          {message}
        </div>
      )}

      {pay_period && totals && (
        <>
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
            <div className="rounded-lg border bg-card p-3">
              <p className="flex items-center gap-1.5 text-xs text-muted-foreground">
                <CalendarDays className="h-3.5 w-3.5" /> Periode berjalan
              </p>
              <p className="mt-1 text-sm font-semibold tabular-nums">
                {formatTanggalLong(pay_period.from)} → {formatTanggalLong(pay_period.to)}
              </p>
              <p className="text-xs text-muted-foreground">{pay_period.days_in_period} hari</p>
            </div>
            <div className="rounded-lg border bg-card p-3">
              <p className="flex items-center gap-1.5 text-xs text-muted-foreground">
                <TrendingUp className="h-3.5 w-3.5" /> Pembayaran berikutnya
              </p>
              <p className="mt-1 text-sm font-semibold tabular-nums">
                {formatTanggalLong(pay_period.next_payday)}
              </p>
              <p className="text-xs text-muted-foreground">
                {pay_period.days_until_payday} hari lagi
              </p>
            </div>
            <div className="rounded-lg border bg-card p-3">
              <p className="flex items-center gap-1.5 text-xs text-muted-foreground">
                <Coins className="h-3.5 w-3.5" /> Hari kerja tercatat
              </p>
              <p className="mt-1 text-2xl font-bold tabular-nums">{totals.workdays_count}</p>
              <p className="text-xs text-muted-foreground">dari {pay_period.days_in_period} hari</p>
            </div>
          </div>

          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div className="rounded-lg border border-emerald-200 bg-emerald-50/60 p-3">
              <p className="flex items-center gap-1.5 text-xs font-medium text-emerald-700">
                <CircleDollarSign className="h-3.5 w-3.5" /> Gaji Bulanan (flat)
              </p>
              <p className="mt-1 text-2xl font-bold tabular-nums text-emerald-700">
                {formatRupiah(totals.work_value)}
              </p>
              <p className="text-xs text-muted-foreground">
                Tidak dipotong meskipun ada hari tidak hadir/cuti (aturan flat bulanan).
              </p>
            </div>
            <div className="rounded-lg border border-violet-200 bg-violet-50/60 p-3">
              <p className="flex items-center gap-1.5 text-xs font-medium text-violet-700">
                <Timer className="h-3.5 w-3.5" /> Lembur ({settings.overtime_multiplier}x)
              </p>
              <p className="mt-1 text-2xl font-bold tabular-nums text-violet-700">
                {formatRupiah(totals.overtime_value)}
              </p>
              <p className="text-xs text-muted-foreground">
                {totals.overtime_hours.toFixed(2)} jam × {formatRupiah(settings.overtime_rate)}/jam
                <br />
                (Tarif lembur = {formatRupiah(settings.hourly_rate)}/jam × {settings.overtime_multiplier})
              </p>
            </div>
          </div>

          <div className="overflow-hidden rounded-lg border border-blue-300 bg-gradient-to-br from-blue-50 via-white to-sky-50">
            <div className="flex items-center gap-4 p-4 sm:p-5">
              <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-xl bg-blue-600 text-white shadow-md sm:h-14 sm:w-14">
                <Coins className="h-6 w-6 sm:h-7 sm:w-7" />
              </div>
              <div className="min-w-0 flex-1">
                <p className="text-xs font-medium text-muted-foreground">
                  Total yang harus dibayar owner ({formatTanggalLong(pay_period.from)} → {formatTanggalLong(pay_period.to)})
                </p>
                <p className="text-2xl font-bold tabular-nums text-blue-700 sm:text-3xl">
                  {formatRupiah(totals.total_payable)}
                </p>
                <p className="mt-1 text-xs text-muted-foreground">
                  Gaji <span className="font-semibold text-emerald-700">{formatRupiah(totals.work_value)}</span>
                  {' + '}
                  Lembur <span className="font-semibold text-violet-700">{formatRupiah(totals.overtime_value)}</span>
                </p>
              </div>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
