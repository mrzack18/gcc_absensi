import { Badge } from '@/components/ui/badge';
import type { AttendanceStatus } from '@/types/dashboard';
import { cn } from '@/lib/utils';

const STATUS_META: Record<AttendanceStatus, { label: string; variant: 'success' | 'warning' | 'danger' | 'info' }> = {
  hadir: { label: 'Hadir', variant: 'success' },
  terlambat: { label: 'Terlambat', variant: 'warning' },
  tidak_hadir: { label: 'Tidak Hadir', variant: 'danger' },
  belum_checkout: { label: 'Blm Checkout', variant: 'info' },
};

export function StatusBadge({ status, className }: { status?: AttendanceStatus | string | null; className?: string }) {
  if (!status || !(status in STATUS_META)) {
    return (
      <Badge variant="muted" className={cn('shrink-0 whitespace-nowrap', className)}>
        Belum Hadir
      </Badge>
    );
  }
  const meta = STATUS_META[status as AttendanceStatus];
  return (
    <Badge variant={meta.variant} className={cn('shrink-0 whitespace-nowrap', className)}>
      {meta.label}
    </Badge>
  );
}

export const STATUS_OPTIONS: { value: AttendanceStatus; label: string }[] = [
  { value: 'hadir', label: 'Hadir' },
  { value: 'terlambat', label: 'Terlambat' },
  { value: 'tidak_hadir', label: 'Tidak Hadir' },
  { value: 'belum_checkout', label: 'Belum Checkout' },
];
