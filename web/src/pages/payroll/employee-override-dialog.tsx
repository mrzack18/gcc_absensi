import { useEffect, useState, type FormEvent } from 'react';
import { Loader2, Save } from 'lucide-react';
import {
  useDeleteEmployeePayroll,
  usePayrollSettings,
  useUpdateEmployeePayroll,
} from '@/hooks/use-payroll';
import { getErrorMessage } from '@/config/api';
import type { PayrollSettings, PayrollSettingsPayload } from '@/types/payroll';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog';

interface EmployeeOverrideDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  employeeId: number;
  employeeName: string;
  employeeCode: string;
  current?: PayrollSettings | null;
}

const NUM_FIELDS: Array<{ key: keyof PayrollSettingsPayload; label: string; suffix?: string; step?: string }> = [
  { key: 'monthly_salary', label: 'Gaji Bulanan', suffix: 'Rp' },
  { key: 'work_days_per_week', label: 'Hari Kerja per Minggu' },
  { key: 'work_hours_per_day', label: 'Jam Kerja per Hari', step: '0.5' },
  { key: 'break_minutes', label: 'Istirahat (menit per hari)' },
  { key: 'weeks_per_month', label: 'Minggu per Bulan' },
  { key: 'hourly_rate', label: 'Nilai Kerja', suffix: 'Rp/jam' },
  { key: 'overtime_multiplier', label: 'Pengali Lembur', suffix: '×', step: '0.1' },
];

export function EmployeeOverrideDialog({
  open, onOpenChange, employeeId, employeeName, employeeCode,
  current,
}: EmployeeOverrideDialogProps) {
  const settingsQuery = usePayrollSettings(employeeId);
  const updateMutation = useUpdateEmployeePayroll(employeeId);
  const deleteMutation = useDeleteEmployeePayroll();
  const [form, setForm] = useState<PayrollSettingsPayload>({
    monthly_salary: 1200000,
    work_days_per_week: 5,
    work_hours_per_day: 6,
    break_minutes: 60,
    weeks_per_month: 4,
    hourly_rate: 10000,
    overtime_multiplier: 1.5,
    is_active: true,
    notes: '',
  });
  const [msg, setMsg] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  const effective = settingsQuery.data ?? current;

  useEffect(() => {
    if (open && effective) {
      setForm((prev) => ({
        ...prev,
        monthly_salary: effective.monthly_salary,
        work_days_per_week: effective.work_days_per_week,
        work_hours_per_day: effective.work_hours_per_day,
        break_minutes: effective.break_minutes,
        weeks_per_month: effective.weeks_per_month,
        hourly_rate: effective.hourly_rate,
        overtime_multiplier: effective.overtime_multiplier ?? prev.overtime_multiplier,
      }));
    }
  }, [open, effective]);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setMsg(null);
    try {
      await updateMutation.mutateAsync(form);
      setMsg({ type: 'ok', text: 'Pengaturan pegawai berhasil disimpan.' });
      setTimeout(() => onOpenChange(false), 800);
    } catch (err) {
      setMsg({ type: 'err', text: getErrorMessage(err, 'Gagal menyimpan pengaturan') });
    }
  };

  const handleRemove = async () => {
    if (!confirm(`Hapus override untuk ${employeeName} dan kembali ke pengaturan global?`)) return;
    setMsg(null);
    try {
      await deleteMutation.mutateAsync(employeeId);
      onOpenChange(false);
    } catch (err) {
      setMsg({ type: 'err', text: getErrorMessage(err, 'Gagal menghapus override') });
    }
  };

  const set = (key: keyof PayrollSettingsPayload) => (v: string) => {
    const num = Number(v);
    setForm((prev) => ({ ...prev, [key]: Number.isFinite(num) ? num : 0 }));
  };

  const hasOverride = effective?.scope === 'employee';

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-2xl">
        <DialogHeader>
          <DialogTitle>Pengaturan Gaji — {employeeName}</DialogTitle>
          <DialogDescription>
            {employeeCode} • Override per pegawai (jika dikosongkan akan mengikuti global).
          </DialogDescription>
        </DialogHeader>

        {msg && (
          <div
            className={`rounded-lg border px-3 py-2.5 text-sm ${msg.type === 'ok'
              ? 'border-green-200 bg-green-50 text-green-700'
              : 'border-red-200 bg-red-50 text-red-700'}`}
          >
            {msg.text}
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
            {NUM_FIELDS.map(({ key, label, suffix, step }) => (
              <div key={key} className="space-y-1.5">
                <Label htmlFor={`e-${employeeId}-${key}`}>{label}{suffix ? ` (${suffix})` : ''}</Label>
                <Input
                  id={`e-${employeeId}-${key}`}
                  type="number"
                  min="0"
                  step={step ?? (key === 'hourly_rate' || key === 'monthly_salary' ? 'any' : '1')}
                  value={form[key] as number}
                  onChange={(e) => set(key)(e.target.value)}
                />
              </div>
            ))}
          </div>

          <div className="space-y-1.5">
            <Label htmlFor={`e-${employeeId}-notes`}>Catatan (opsional)</Label>
            <Input
              id={`e-${employeeId}-notes`}
              value={form.notes ?? ''}
              onChange={(e) => setForm((p) => ({ ...p, notes: e.target.value }))}
              placeholder="cth: Diskon khusus manajer"
            />
          </div>

          <DialogFooter className="flex-col-reverse gap-2 sm:flex-row sm:justify-between">
            <div className="flex gap-2">
              {hasOverride && (
                <Button
                  type="button"
                  variant="outline"
                  onClick={handleRemove}
                  disabled={deleteMutation.isPending}
                >
                  Hapus Override
                </Button>
              )}
            </div>
            <div className="flex gap-2">
              <Button type="button" variant="outline" onClick={() => onOpenChange(false)}>
                Batal
              </Button>
              <Button type="submit" disabled={updateMutation.isPending}>
                {updateMutation.isPending ? <Loader2 className="h-4 w-4 animate-spin" /> : <Save className="h-4 w-4" />}
                Simpan
              </Button>
            </div>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
