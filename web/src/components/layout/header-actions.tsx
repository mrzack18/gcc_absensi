import { useEffect, useState, type ReactNode } from 'react';
import { createPortal } from 'react-dom';

export const HEADER_ACTIONS_ID = 'header-actions';

/**
 * Me-render tombol aksi halaman ke dalam header atas via portal.
 * Dipasang di dalam komponen halaman; otomatis hilang saat pindah halaman.
 *
 * Isi harus ringkas untuk header: tombol `size="sm"`, label panjang
 * dibungkus `<span className="hidden sm:inline">` agar di mobile tampil ikon saja.
 */
export function HeaderActions({ children }: { children: ReactNode }) {
  const [slot, setSlot] = useState<HTMLElement | null>(null);

  useEffect(() => {
    setSlot(document.getElementById(HEADER_ACTIONS_ID));
  }, []);

  if (!slot) return null;
  return createPortal(children, slot);
}
