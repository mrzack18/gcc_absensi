import { useEffect, useState, type FormEvent } from 'react';
import { Loader2 } from 'lucide-react';
import {
  useCreateEmployee,
  useUpdateEmployee,
} from '@/hooks/use-employees';
import { getErrorMessage } from '@/config/api';
import { Button } from '@/components/ui/button';
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import type { Employee, EmployeeStatus } from '@/types/employee';

interface EmployeeFormDialogProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  employee: Employee | null;
  onSuccess: () => void;
}

export function EmployeeFormDialog({ open, onOpenChange, employee, onSuccess }: EmployeeFormDialogProps) {
  const isEdit = employee !== null;
  const createMutation = useCreateEmployee();
  const updateMutation = useUpdateEmployee();

  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [code, setCode] = useState('');
  const [phone, setPhone] = useState('');
  const [position, setPosition] = useState('');
  const [payday, setPayday] = useState<string>('');
  const [hireDate, setHireDate] = useState<string>('');
  const [status, setStatus] = useState<EmployeeStatus>('aktif');
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (open) {
      setError(null);
      createMutation.reset();
      updateMutation.reset();
      setName(employee?.name ?? '');
      setEmail(employee?.email ?? '');
      setPassword('');
      setCode(employee?.employee_code ?? '');
      setPhone(employee?.phone ?? '');
      setPosition(employee?.position ?? '');
      setPayday(employee?.payday != null ? String(employee.payday) : '');
      setHireDate(employee?.hire_date ?? '');
      setStatus(employee?.status ?? 'aktif');
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open, employee?.id]);

  const loading = createMutation.isPending || updateMutation.isPending;

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setError(null);

    if (name.trim().length < 2) {
      setError('Nama minimal 2 karakter.');
      return;
    }
    if (!isEdit) {
      if (!email.includes('@')) {
        setError('Email tidak valid.');
        return;
      }
      if (password.length < 6) {
        setError('Password minimal 6 karakter.');
        return;
      }
      if (!code.trim()) {
        setError('Kode pegawai wajib diisi.');
        return;
      }
    }

    try {
      if (isEdit && employee) {
        await updateMutation.mutateAsync({
          id: employee.id,
          payload: {
            name: name.trim(),
            phone: phone.trim() || null,
            position: position.trim() || null,
            payday: payday ? Number(payday) : null,
            hire_date: hireDate || null,
            status,
          },
        });
      } else {
        await createMutation.mutateAsync({
          name: name.trim(),
          email: email.trim(),
          password,
          employee_code: code.trim(),
          phone: phone.trim() || undefined,
          position: position.trim() || undefined,
          status,
        });
      }
      onOpenChange(false);
      onSuccess();
    } catch (err) {
      setError(getErrorMessage(err, 'Gagal menyimpan pegawai'));
    }
  };

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-lg">
        <DialogHeader>
          <DialogTitle>{isEdit ? 'Ubah Pegawai' : 'Tambah Pegawai'}</DialogTitle>
          <DialogDescription>
            {isEdit
              ? 'Ubah nama, kontak, jabatan, atau status pegawai.'
              : 'Buat akun pegawai baru beserta kode pegawainya.'}
          </DialogDescription>
        </DialogHeader>

        {error && (
          <div className="rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
            {error}
          </div>
        )}

        <form onSubmit={handleSubmit} className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div className="space-y-2 sm:col-span-2">
            <Label htmlFor="emp-name">Nama Lengkap</Label>
            <Input id="emp-name" value={name} onChange={(e) => setName(e.target.value)} placeholder="Nama pegawai" required />
          </div>

          {!isEdit && (
            <>
              <div className="space-y-2">
                <Label htmlFor="emp-email">Email</Label>
                <Input id="emp-email" type="email" value={email} onChange={(e) => setEmail(e.target.value)} placeholder="nama@email.com" required />
              </div>
              <div className="space-y-2">
                <Label htmlFor="emp-password">Password</Label>
                <Input id="emp-password" type="password" value={password} onChange={(e) => setPassword(e.target.value)} placeholder="Min. 6 karakter" required />
              </div>
              <div className="space-y-2 sm:col-span-2">
                <Label htmlFor="emp-code">Kode Pegawai</Label>
                <Input id="emp-code" value={code} onChange={(e) => setCode(e.target.value)} placeholder="cth: GCC-001" required />
              </div>
            </>
          )}

          {isEdit && (
            <div className="space-y-2 sm:col-span-2">
              <Label>Email / Kode</Label>
              <Input value={`${employee?.email ?? ''} • ${employee?.employee_code ?? ''}`} disabled />
            </div>
          )}

          <div className="space-y-2">
            <Label htmlFor="emp-phone">Telepon (opsional)</Label>
            <Input id="emp-phone" value={phone} onChange={(e) => setPhone(e.target.value)} placeholder="08xx..." />
          </div>
          <div className="space-y-2">
            <Label htmlFor="emp-position">Jabatan (opsional)</Label>
            <Input id="emp-position" value={position} onChange={(e) => setPosition(e.target.value)} placeholder="cth: Kasir" />
          </div>

          {isEdit && (
            <>
              <div className="space-y-2 sm:col-span-2">
                <Label htmlFor="emp-payday">Tanggal Gaji per Bulan</Label>
                <Input
                  id="emp-payday"
                  type="number"
                  min="1"
                  max="31"
                  value={payday}
                  onChange={(e) => setPayday(e.target.value)}
                  placeholder="cth: 9 (setiap tanggal 9)"
                />
                <p className="text-xs text-muted-foreground">
                  1-28 untuk semua bulan. 29-31: jika bulan tidak punya tanggal tersebut, gaji dibayar di akhir bulan.
                </p>
              </div>
              <div className="space-y-2 sm:col-span-2">
                <Label htmlFor="emp-hire-date">Tanggal Mulai Kerja</Label>
                <Input
                  id="emp-hire-date"
                  type="date"
                  value={hireDate}
                  onChange={(e) => setHireDate(e.target.value)}
                />
                <p className="text-xs text-muted-foreground">
                  Periode gaji pertama dihitung dari tanggal ini, berakhir di tanggal payday berikutnya.
                </p>
              </div>
            </>
          )}

          <div className="flex items-center justify-between gap-3 rounded-lg border px-3 py-2.5 sm:col-span-2">
            <div className="min-w-0 flex-1">
              <p className="text-sm font-medium">Status Aktif</p>
              <p className="text-xs text-muted-foreground">
                Pegawai nonaktif tidak dihitung di dashboard.
              </p>
            </div>
            <Switch checked={status === 'aktif'} onCheckedChange={(v) => setStatus(v ? 'aktif' : 'nonaktif')} />
          </div>

          <DialogFooter className="sm:col-span-2 [&>button]:w-full sm:[&>button]:w-auto">
            <Button type="button" variant="outline" onClick={() => onOpenChange(false)} disabled={loading}>
              Batal
            </Button>
            <Button type="submit" disabled={loading}>
              {loading && <Loader2 className="h-4 w-4 animate-spin" />}
              {isEdit ? 'Simpan Perubahan' : 'Tambah Pegawai'}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
