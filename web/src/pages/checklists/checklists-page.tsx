import { useEffect, useState, type FormEvent } from 'react';
import { motion } from 'framer-motion';
import { ListChecks, Loader2, Pencil, Plus, RefreshCw, Trash2 } from 'lucide-react';
import {
  useChecklists,
  useCreateChecklist,
  useDeleteChecklist,
  useToggleChecklist,
  useUpdateChecklist,
} from '@/hooks/use-checklists';
import { getErrorMessage } from '@/config/api';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent } from '@/components/ui/card';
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
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table';
import { PageHeader } from '@/components/shared/page-header';
import { ConfirmDialog } from '@/components/shared/confirm-dialog';
import { EmptyState } from '@/components/shared/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { type ChecklistItem, isChecklistActive } from '@/types/checklist';
import { cn } from '@/lib/utils';

export function ChecklistsPage() {
  const listQuery = useChecklists();
  const toggleMutation = useToggleChecklist();
  const deleteMutation = useDeleteChecklist();

  const [dialogOpen, setDialogOpen] = useState(false);
  const [editing, setEditing] = useState<ChecklistItem | null>(null);
  const [deleting, setDeleting] = useState<ChecklistItem | null>(null);
  const [toast, setToast] = useState<string | null>(null);

  const rows = [...(listQuery.data ?? [])].sort(
    (a, b) => a.order_index - b.order_index || a.id - b.id,
  );

  const showToast = (msg: string) => {
    setToast(msg);
    setTimeout(() => setToast(null), 3000);
  };

  const handleToggle = async (item: ChecklistItem) => {
    try {
      await toggleMutation.mutateAsync(item.id);
    } catch {
      showToast('Gagal mengubah status checklist.');
    }
  };

  const handleDelete = async () => {
    if (!deleting) return;
    try {
      await deleteMutation.mutateAsync(deleting.id);
      setDeleting(null);
      showToast(`Checklist "${deleting.title}" dihapus.`);
    } catch {
      // error tampil di bawah tabel
    }
  };

  return (
    <div className="w-full min-w-0">
      <PageHeader
        title="Checklist Checkout"
        description="Daftar item wajib yang harus diselesaikan pegawai saat check-out."
        actions={
          <>
            <Button variant="outline" size="sm" onClick={() => listQuery.refetch()} className="shrink-0">
              <RefreshCw className={`h-4 w-4 ${listQuery.isFetching ? 'animate-spin' : ''}`} />
              <span className="hidden sm:inline">Muat Ulang</span>
            </Button>
            <Button
              size="sm"
              onClick={() => {
                setEditing(null);
                setDialogOpen(true);
              }}
              className="shrink-0"
            >
              <Plus className="h-4 w-4" />
              <span className="sm:hidden">Tambah</span>
              <span className="hidden sm:inline">Tambah Item</span>
            </Button>
          </>
        }
      />

      {toast && (
        <motion.div
          initial={{ opacity: 0, y: -8 }}
          animate={{ opacity: 1, y: 0 }}
          className="mb-4 rounded-lg border border-green-200 bg-green-50 px-3 py-2.5 text-sm text-green-800"
        >
          {toast}
        </motion.div>
      )}

      <Card className="overflow-hidden">
        <CardContent className="p-0">
          {listQuery.isLoading ? (
            <div className="space-y-3 p-4">
              {Array.from({ length: 4 }).map((_, i) => (
                <Skeleton key={i} className="h-14" />
              ))}
            </div>
          ) : listQuery.isError ? (
            <div className="flex flex-col items-center gap-3 p-8 text-center">
              <p className="font-semibold text-destructive">Gagal memuat checklist</p>
              <p className="text-sm text-muted-foreground">{getErrorMessage(listQuery.error)}</p>
              <Button variant="outline" size="sm" onClick={() => listQuery.refetch()}>
                <RefreshCw className="h-4 w-4" /> Coba Lagi
              </Button>
            </div>
          ) : rows.length === 0 ? (
            <EmptyState
              icon={ListChecks}
              title="Belum ada checklist"
              description="Tambah item checklist pertama untuk checkout pegawai."
            />
          ) : (
            <Table>
              <TableHeader>
                <TableRow>
                  <TableHead className="min-w-[200px]">Item</TableHead>
                  <TableHead className="hidden w-20 sm:table-cell">Urutan</TableHead>
                  <TableHead className="w-[110px]">Status</TableHead>
                  <TableHead className="w-[148px] text-right">Aksi</TableHead>
                </TableRow>
              </TableHeader>
              <TableBody>
                {rows.map((item, i) => {
                  const active = isChecklistActive(item);
                  return (
                    <motion.tr
                      key={item.id}
                      initial={{ opacity: 0 }}
                      animate={{ opacity: 1 }}
                      transition={{ duration: 0.2, delay: Math.min(i * 0.04, 0.3) }}
                      className="border-b transition-colors hover:bg-muted/50"
                    >
                      <TableCell>
                        <div className="flex min-w-0 items-center gap-3">
                          <span
                            className={cn(
                              'hidden h-9 w-9 shrink-0 items-center justify-center rounded-lg font-bold sm:flex',
                              active ? 'bg-green-100 text-green-600' : 'bg-muted text-muted-foreground',
                            )}
                          >
                            <ListChecks className="h-4 w-4" />
                          </span>
                          <p className={cn('min-w-0 flex-1 break-words text-sm font-medium line-clamp-2', !active && 'text-muted-foreground')}>
                            {item.title}
                          </p>
                        </div>
                      </TableCell>
                      <TableCell className="hidden whitespace-nowrap tabular-nums sm:table-cell">{item.order_index}</TableCell>
                      <TableCell>
                        <Badge variant={active ? 'success' : 'muted'} className="shrink-0 whitespace-nowrap">
                          {active ? 'Aktif' : 'Nonaktif'}
                        </Badge>
                      </TableCell>
                      <TableCell className="text-right">
                        <div className="flex shrink-0 items-center justify-end gap-1">
                          <Switch
                            checked={active}
                            disabled={toggleMutation.isPending}
                            onCheckedChange={() => handleToggle(item)}
                            title={active ? 'Nonaktifkan' : 'Aktifkan'}
                          />
                          <Button
                            variant="ghost"
                            size="icon"
                            onClick={() => {
                              setEditing(item);
                              setDialogOpen(true);
                            }}
                            title="Ubah"
                          >
                            <Pencil className="h-4 w-4" />
                          </Button>
                          <Button
                            variant="ghost"
                            size="icon"
                            onClick={() => setDeleting(item)}
                            title="Hapus"
                            className="text-destructive hover:text-destructive"
                          >
                            <Trash2 className="h-4 w-4" />
                          </Button>
                        </div>
                      </TableCell>
                    </motion.tr>
                  );
                })}
              </TableBody>
            </Table>
          )}
        </CardContent>
      </Card>

      <ChecklistFormDialog
        open={dialogOpen}
        onOpenChange={setDialogOpen}
        item={editing}
        onSuccess={(isEdit) => showToast(isEdit ? 'Checklist diperbarui.' : 'Checklist ditambahkan.')}
      />

      <ConfirmDialog
        open={deleting !== null}
        onOpenChange={(o) => !o && setDeleting(null)}
        title="Hapus Checklist?"
        description={`"${deleting?.title}" akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.`}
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

function ChecklistFormDialog({
  open,
  onOpenChange,
  item,
  onSuccess,
}: {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  item: ChecklistItem | null;
  onSuccess: (isEdit: boolean) => void;
}) {
  const isEdit = item !== null;
  const createMutation = useCreateChecklist();
  const updateMutation = useUpdateChecklist();

  const [title, setTitle] = useState('');
  const [order, setOrder] = useState('0');
  const [active, setActive] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (open) {
      setError(null);
      createMutation.reset();
      updateMutation.reset();
      setTitle(item?.title ?? '');
      setOrder(String(item?.order_index ?? 0));
      setActive(item ? isChecklistActive(item) : true);
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [open, item?.id]);

  const loading = createMutation.isPending || updateMutation.isPending;

  const handleSubmit = async (e: FormEvent) => {
    e.preventDefault();
    setError(null);
    if (title.trim().length < 3) {
      setError('Judul minimal 3 karakter.');
      return;
    }
    const orderIndex = Number(order);
    if (!Number.isInteger(orderIndex) || orderIndex < 0) {
      setError('Urutan harus bilangan bulat ≥ 0.');
      return;
    }
    try {
      if (isEdit && item) {
        await updateMutation.mutateAsync({
          id: item.id,
          payload: { title: title.trim(), order_index: orderIndex, is_active: active },
        });
      } else {
        await createMutation.mutateAsync({
          title: title.trim(),
          order_index: orderIndex,
          is_active: active,
        });
      }
      onOpenChange(false);
      onSuccess(isEdit);
    } catch (err) {
      setError(getErrorMessage(err, 'Gagal menyimpan checklist'));
    }
  };

  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent className="sm:max-w-md">
        <DialogHeader>
          <DialogTitle>{isEdit ? 'Ubah Checklist' : 'Tambah Checklist'}</DialogTitle>
          <DialogDescription>
            {isEdit ? 'Ubah judul, urutan, atau status item.' : 'Buat item checklist baru.'}
          </DialogDescription>
        </DialogHeader>

        {error && (
          <div className="rounded-lg border border-red-200 bg-red-50 px-3 py-2.5 text-sm text-red-700">
            {error}
          </div>
        )}

        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="space-y-2">
            <Label htmlFor="cl-title">Judul Checklist</Label>
            <Input
              id="cl-title"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder="cth: Pastikan komputer dimatikan"
              required
            />
          </div>
          <div className="space-y-2">
            <Label htmlFor="cl-order">Urutan Tampil</Label>
            <Input
              id="cl-order"
              type="number"
              min={0}
              value={order}
              onChange={(e) => setOrder(e.target.value)}
            />
          </div>
          <div className="flex items-center justify-between gap-3 rounded-lg border px-3 py-2.5">
            <div className="min-w-0 flex-1">
              <p className="text-sm font-medium">Aktif</p>
              <p className="text-xs text-muted-foreground">Hanya item aktif yang wajib diisi pegawai.</p>
            </div>
            <Switch checked={active} onCheckedChange={setActive} />
          </div>
          <DialogFooter className="[&>button]:w-full sm:[&>button]:w-auto">
            <Button type="button" variant="outline" onClick={() => onOpenChange(false)} disabled={loading}>
              Batal
            </Button>
            <Button type="submit" disabled={loading}>
              {loading && <Loader2 className="h-4 w-4 animate-spin" />}
              {isEdit ? 'Simpan' : 'Tambah'}
            </Button>
          </DialogFooter>
        </form>
      </DialogContent>
    </Dialog>
  );
}
