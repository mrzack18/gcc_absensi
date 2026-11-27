import { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { Pencil, Plus, RefreshCw, Search, Trash2, Users } from 'lucide-react';
import {
  useDeleteEmployee,
  useEmployees,
} from '@/hooks/use-employees';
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
import { ConfirmDialog } from '@/components/shared/confirm-dialog';
import { EmptyState } from '@/components/shared/empty-state';
import { Pagination } from '@/components/shared/pagination';
import { Skeleton } from '@/components/ui/skeleton';
import { HeaderActions } from '@/components/layout/header-actions';
import { ActiveFilterHint, FilterDrawer } from '@/components/shared/filter-drawer';
import type { Employee } from '@/types/employee';
import { avatarTone, initials } from '@/lib/format';
import { EmployeeFormDialog } from './employee-form-dialog';

const PAGE_SIZE = 10;

export function EmployeesPage() {
  const [search, setSearch] = useState('');
  const [debounced, setDebounced] = useState('');
  const [status, setStatus] = useState('semua');
  const [page, setPage] = useState(1);
  const [dialogOpen, setDialogOpen] = useState(false);
  const [editing, setEditing] = useState<Employee | null>(null);
  const [deleting, setDeleting] = useState<Employee | null>(null);
  const [toast, setToast] = useState<string | null>(null);

  useEffect(() => {
    const t = setTimeout(() => {
      setDebounced(search.trim());
      setPage(1);
    }, 400);
    return () => clearTimeout(t);
  }, [search]);

  const listQuery = useEmployees({
    q: debounced || undefined,
    status: status !== 'semua' ? (status as 'aktif' | 'nonaktif') : undefined,
    page,
    limit: PAGE_SIZE,
  });
  const deleteMutation = useDeleteEmployee();

  const rows = listQuery.data?.rows ?? [];
  const total = listQuery.data?.total ?? 0;

  const openCreate = () => {
    setEditing(null);
    setDialogOpen(true);
  };
  const openEdit = (emp: Employee) => {
    setEditing(emp);
    setDialogOpen(true);
  };

  const handleDelete = async () => {
    if (!deleting) return;
    try {
      await deleteMutation.mutateAsync(deleting.id);
      setDeleting(null);
      setToast(`Pegawai "${deleting.name}" dihapus.`);
      setTimeout(() => setToast(null), 3000);
    } catch {
      // error ditampilkan di dialog
    }
  };

  return (
    <div className="w-full min-w-0">
      <HeaderActions>
        <Button variant="outline" size="sm" onClick={() => listQuery.refetch()} className="shrink-0">
          <RefreshCw className={`h-4 w-4 ${listQuery.isFetching ? 'animate-spin' : ''}`} />
          <span className="hidden sm:inline">Muat Ulang</span>
        </Button>
        <Button size="sm" onClick={openCreate} className="shrink-0">
          <Plus className="h-4 w-4" />
          <span className="hidden sm:inline">Tambah Pegawai</span>
        </Button>
      </HeaderActions>
      <p className="mb-4 text-sm text-muted-foreground">
        Tambah, ubah, dan nonaktifkan akun pegawai.
      </p>

      {toast && (
        <motion.div
          initial={{ opacity: 0, y: -8 }}
          animate={{ opacity: 1, y: 0 }}
          className="mb-4 rounded-lg border border-green-200 bg-green-50 px-3 py-2.5 text-sm text-green-800"
        >
          {toast}
        </motion.div>
      )}

      {/* Search + filter */}
      <div className="mb-4 flex items-start gap-2">
        <div className="relative min-w-0 flex-1">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            placeholder="Cari nama / email / kode..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full pl-9"
          />
        </div>
        <FilterDrawer
          activeCount={status !== 'semua' ? 1 : 0}
          title="Filter Pegawai"
          onReset={() => {
            setStatus('semua');
            setPage(1);
          }}
        >
          <div className="space-y-1.5">
            <Label>Status</Label>
            <Select
              value={status}
              onValueChange={(v) => {
                setStatus(v);
                setPage(1);
              }}
            >
              <SelectTrigger>
                <SelectValue placeholder="Status" />
              </SelectTrigger>
              <SelectContent>
                <SelectItem value="semua">Semua status</SelectItem>
                <SelectItem value="aktif">Aktif</SelectItem>
                <SelectItem value="nonaktif">Nonaktif</SelectItem>
              </SelectContent>
            </Select>
          </div>
        </FilterDrawer>
      </div>
      <ActiveFilterHint
        text={
          debounced
            ? `Pencarian: "${debounced}"${status !== 'semua' ? ` • Status: ${status === 'aktif' ? 'Aktif' : 'Nonaktif'}` : ''}`
            : status !== 'semua'
              ? `Filter: Status ${status === 'aktif' ? 'Aktif' : 'Nonaktif'}`
              : null
        }
      />

      {/* Tabel */}
      <Card className="overflow-hidden">
        <CardContent className="p-0">
          {listQuery.isLoading ? (
            <div className="space-y-3 p-4">
              {Array.from({ length: 5 }).map((_, i) => (
                <Skeleton key={i} className="h-12" />
              ))}
            </div>
          ) : listQuery.isError ? (
            <div className="flex flex-col items-center gap-3 p-8 text-center">
              <p className="font-semibold text-destructive">Gagal memuat pegawai</p>
              <p className="text-sm text-muted-foreground">{getErrorMessage(listQuery.error)}</p>
              <Button variant="outline" size="sm" onClick={() => listQuery.refetch()}>
                <RefreshCw className="h-4 w-4" /> Coba Lagi
              </Button>
            </div>
          ) : rows.length === 0 ? (
            <EmptyState
              icon={Users}
              title="Tidak ada pegawai"
              description="Coba ubah kata kunci pencarian atau tambah pegawai baru."
            />
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead>Pegawai</TableHead>
                  <TableHead className="hidden min-w-[180px] lg:table-cell">Kontak</TableHead>
                  <TableHead className="hidden md:table-cell">Jabatan</TableHead>
                  <TableHead className="w-[92px] sm:w-[110px]">Status</TableHead>
                  <TableHead className="w-[92px] text-right sm:w-[104px]">Aksi</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {rows.map((emp, i) => (
                  <motion.tr
                    key={emp.id}
                    initial={{ opacity: 0 }}
                    animate={{ opacity: 1 }}
                    transition={{ duration: 0.2, delay: Math.min(i * 0.03, 0.3) }}
                    className="border-b transition-colors hover:bg-muted/50"
                  >
                    <TableCell>
                      <div className="flex items-center gap-3">
                        <Avatar className="h-8 w-8 shrink-0">
                          <AvatarFallback className={`text-xs font-bold ${avatarTone(emp.name)}`}>
                            {initials(emp.name)}
                          </AvatarFallback>
                        </Avatar>
                        <div className="min-w-0 flex-1">
                          <p className="truncate text-sm font-semibold">{emp.name}</p>
                          <p className="truncate text-xs text-muted-foreground">
                            {emp.employee_code}
                            <span className="hidden sm:inline"> • {emp.email}</span>
                          </p>
                        </div>
                      </div>
                    </TableCell>
                    <TableCell className="hidden lg:table-cell">
                      <p className="whitespace-nowrap text-sm">{emp.phone || '-'}</p>
                      <p className="max-w-full truncate text-xs text-muted-foreground xl:max-w-60" title={emp.email}>{emp.email}</p>
                    </TableCell>
                    <TableCell className="hidden max-w-[160px] truncate md:table-cell">
                      <span className="truncate text-sm">{emp.position || '-'}</span>
                    </TableCell>
                    <TableCell>
                      <Badge variant={emp.status === 'aktif' ? 'success' : 'muted'} className="shrink-0 whitespace-nowrap">
                        {emp.status === 'aktif' ? 'Aktif' : 'Nonaktif'}
                      </Badge>
                    </TableCell>
                    <TableCell className="text-right">
                      <div className="flex shrink-0 justify-end gap-0.5 sm:gap-1">
                        <Button variant="ghost" size="icon" onClick={() => openEdit(emp)} title="Ubah" className="h-8 w-8 sm:h-9 sm:w-9">
                          <Pencil className="h-4 w-4" />
                        </Button>
                        <Button
                          variant="ghost"
                          size="icon"
                          onClick={() => setDeleting(emp)}
                          title="Hapus"
                          className="h-8 w-8 text-destructive hover:text-destructive sm:h-9 sm:w-9"
                        >
                          <Trash2 className="h-4 w-4" />
                        </Button>
                      </div>
                    </TableCell>
                  </motion.tr>
                ))}
              </TableBody>
            </Table>
          )}
          {!listQuery.isLoading && !listQuery.isError && (
            <Pagination page={page} total={total} limit={PAGE_SIZE} onPageChange={setPage} />
          )}
        </CardContent>
      </Card>

      <EmployeeFormDialog
        open={dialogOpen}
        onOpenChange={setDialogOpen}
        employee={editing}
        onSuccess={() => {
          setToast(editing ? 'Perubahan pegawai disimpan.' : 'Pegawai baru ditambahkan.');
          setTimeout(() => setToast(null), 3000);
        }}
      />

      <ConfirmDialog
        open={deleting !== null}
        onOpenChange={(o) => !o && setDeleting(null)}
        title="Hapus Pegawai?"
        description={`"${deleting?.name}" (${deleting?.employee_code}) akan dihapus permanen beserta akun loginnya. Tindakan ini tidak dapat dibatalkan.`}
        confirmLabel="Ya, Hapus"
        loading={deleteMutation.isPending}
        onConfirm={handleDelete}
      />
      {deleteMutation.isError && deleting && (
        <p className="mt-2 text-sm text-destructive">{getErrorMessage(deleteMutation.error)}</p>
      )}
    </div>
  );
}
