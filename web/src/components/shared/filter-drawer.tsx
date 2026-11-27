import { useState, type ReactNode } from 'react';
import * as DialogPrimitive from '@radix-ui/react-dialog';
import { RotateCcw, SlidersHorizontal, X } from 'lucide-react';
import { cn } from '@/lib/utils';
import { Button } from '@/components/ui/button';

interface FilterDrawerProps {
  /** Jumlah filter yang sedang aktif (0 = tidak ada badge). */
  activeCount: number;
  /** Judul drawer, mis. "Filter Laporan". */
  title?: string;
  /** Field-field filter (layout 1 kolom). */
  children: ReactNode;
  /** Reset semua filter. */
  onReset: () => void;
  /** Label tombol trigger (default "Filter"). */
  triggerLabel?: string;
}

/**
 * Drawer filter slide-over dari kanan.
 * Filter langsung diterapkan saat diubah; drawer tetap terbuka.
 */
export function FilterDrawer({
  activeCount,
  title = 'Filter',
  children,
  onReset,
  triggerLabel = 'Filter',
}: FilterDrawerProps) {
  const [open, setOpen] = useState(false);

  return (
    <DialogPrimitive.Root open={open} onOpenChange={setOpen}>
      <DialogPrimitive.Trigger asChild>
        <Button variant="outline" size="sm" className="relative shrink-0">
          <SlidersHorizontal className="h-4 w-4" />
          <span className="hidden sm:inline">{triggerLabel}</span>
          {activeCount > 0 && (
            <span className="absolute -right-1.5 -top-1.5 flex h-5 min-w-5 items-center justify-center rounded-full bg-primary px-1 text-[10px] font-bold tabular-nums text-primary-foreground">
              {activeCount}
            </span>
          )}
        </Button>
      </DialogPrimitive.Trigger>
      <DialogPrimitive.Portal>
        <DialogPrimitive.Overlay className="fixed inset-0 z-50 bg-black/50 backdrop-blur-sm data-[state=open]:animate-in data-[state=closed]:animate-out data-[state=closed]:fade-out-0 data-[state=open]:fade-in-0" />
        <DialogPrimitive.Content
          className={cn(
            'fixed inset-y-0 right-0 z-50 flex h-full w-[340px] max-w-[calc(100vw-2rem)] flex-col border-l bg-background shadow-lg',
            'data-[state=open]:animate-in data-[state=closed]:animate-out',
            'data-[state=closed]:slide-out-to-right data-[state=open]:slide-in-from-right',
            'duration-200',
          )}
        >
          <div className="flex shrink-0 items-center gap-2 border-b px-4 py-3.5">
            <DialogPrimitive.Title className="min-w-0 flex-1 truncate text-base font-bold">
              {title}
            </DialogPrimitive.Title>
            {activeCount > 0 && (
              <span className="shrink-0 rounded-full bg-primary/10 px-2 py-0.5 text-xs font-semibold tabular-nums text-primary">
                {activeCount} aktif
              </span>
            )}
            <DialogPrimitive.Close
              className="shrink-0 rounded-md p-1.5 text-muted-foreground hover:bg-accent hover:text-accent-foreground focus:outline-none"
              aria-label="Tutup filter"
            >
              <X className="h-5 w-5" />
            </DialogPrimitive.Close>
          </div>

          <div className="min-h-0 flex-1 space-y-4 overflow-y-auto p-4">{children}</div>

          <div className="shrink-0 border-t p-4">
            <Button
              variant="outline"
              onClick={onReset}
              disabled={activeCount === 0}
              className="w-full"
            >
              <RotateCcw className="h-4 w-4" />
              Reset Filter
            </Button>
          </div>
        </DialogPrimitive.Content>
      </DialogPrimitive.Portal>
    </DialogPrimitive.Root>
  );
}

/** Ringkasan teks filter aktif di bawah header halaman. */
export function ActiveFilterHint({ text }: { text: string | null }) {
  if (!text) return null;
  return (
    <p className="mb-3 truncate text-xs text-muted-foreground sm:mb-4 sm:text-sm" title={text}>
      {text}
    </p>
  );
}
