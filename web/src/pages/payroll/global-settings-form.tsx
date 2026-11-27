import { useEffect, useState, type FormEvent } from 'react';
import { Loader2, Save } from 'lucide-react';
import { useUpdateGlobalPayroll } from '@/hooks/use-payroll';
import { getErrorMessage } from '@/config/api';
import type { PayrollSettings, PayrollSettingsPayload } from '@/types/payroll';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';

interface GlobalSettingsFormProps {
  initial: PayrollSettings | undefined;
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

export function GlobalSettingsForm({ initial }: GlobalSettingsFormProps) {
  const mutation = useUpdateGlobalPayroll();
  const [form, setForm] = useState<PayrollSettingsPayload>({
    monthly_salary: initial?.monthly_salary ?? 1200000,
    work_days_per_week: initial?.work_days_per_week ?? 5,
    work_hours_per_day: initial?.work_hours_per_day ?? 6,
    break_minutes: initial?.break_minutes ?? 60,
    weeks_per_month: initial?.weeks_per_month ?? 4,
    hourly_rate: initial?.hourly_rate ?? 10000,
    overtime_multiplier: initial?.overtime_multiplier ?? 1.5,
    is_active: true,
    notes: '',
  });
  const [msg, setMsg] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  useEffect(() => {
    if (initial) {
      setForm((prev) => ({
        ...prev,
        monthly_salary: initial.monthly_salary,
        work_days_per_week: initial.work_days_per_week,
        work_hours_per_day: initial.work_hours_per_day,
        break_minutes: initial.break_minutes,
        weeks_per_month: initial.weeks_per_month,
        hourly_rate: initial.hourly_rate,
        overtime_multiplier: initial.overtime_multiplier ?? prev.overtime_multiplier,
      }));
    }
  }, [initial]);

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setMsg(null);
    try {
      await mutation.mutateAsync(form);
      setMsg({ type: 'ok', text: 'Pengaturan global berhasil disimpan.' });
    } catch (err) {
      setMsg({ type: 'err', text: getErrorMessage(err, 'Gagal menyimpan pengaturan global') });
    }
  };

  const set = (key: keyof PayrollSettingsPayload) => (v: string) => {
    const num = Number(v);
    setForm((prev) => ({ ...prev, [key]: Number.isFinite(num) ? num : 0 }));
  };

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      {msg && (
        <div
          className={`rounded-lg border px-3 py-2.5 text-sm ${msg.type === 'ok'
            ? 'border-green-200 bg-green-50 text-green-700'
            : 'border-red-200 bg-red-50 text-red-700'}`}
        >
          {msg.text}
        </div>
      )}

      <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
        {NUM_FIELDS.map(({ key, label, suffix, step }) => (
          <div key={key} className="space-y-1.5">
            <Label htmlFor={`g-${key}`}>{label}{suffix ? ` (${suffix})` : ''}</Label>
            <Input
              id={`g-${key}`}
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
        <Label htmlFor="g-notes">Catatan (opsional)</Label>
        <Input
          id="g-notes"
          value={form.notes ?? ''}
          onChange={(e) => setForm((p) => ({ ...p, notes: e.target.value }))}
          placeholder="cth: Berlaku sejak September 2026"
        />
      </div>

      <Button type="submit" disabled={mutation.isPending}>
        {mutation.isPending ? <Loader2 className="h-4 w-4 animate-spin" /> : <Save className="h-4 w-4" />}
        Simpan Pengaturan Global
      </Button>
    </form>
  );
}
