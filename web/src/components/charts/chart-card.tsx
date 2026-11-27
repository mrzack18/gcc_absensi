import type { ReactNode } from 'react';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';

interface ChartCardProps {
  title: string;
  subtitle?: string;
  children: ReactNode;
  /** Tinggi area chart (px). Default 260. */
  height?: number;
}

/** Pembungkus chart agar judul, padding, dan tinggi konsisten di semua halaman. */
export function ChartCard({ title, subtitle, children, height = 220 }: ChartCardProps) {
  return (
    <Card className="min-w-0 overflow-hidden">
      <CardHeader className="pb-2">
        <CardTitle className="truncate text-sm font-bold sm:text-base">{title}</CardTitle>
        {subtitle && <p className="truncate text-xs text-muted-foreground">{subtitle}</p>}
      </CardHeader>
      <CardContent className="p-3 pt-0 sm:p-4 sm:pt-0">
        <div className="w-full min-w-0" style={{ height }}>
          {children}
        </div>
      </CardContent>
    </Card>
  );
}

/** Empty state kecil di dalam area chart. */
export function ChartEmpty({ message }: { message: string }) {
  return (
    <div className="flex h-full w-full items-center justify-center rounded-lg bg-muted/60 px-4 text-center">
      <p className="text-xs text-muted-foreground sm:text-sm">{message}</p>
    </div>
  );
}

/** Warna konsisten mengikuti tone aplikasi. */
export const CHART_COLORS = {
  blue: '#2563EB',
  green: '#16A34A',
  amber: '#D97706',
  red: '#DC2626',
  sky: '#0284C7',
  teal: '#0D9488',
  slate: '#64748B',
  violet: '#7C3AED',
} as const;
