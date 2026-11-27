import { useMemo, useState } from 'react';
import {
  Check,
  Copy,
  ExternalLink,
  MapPin,
  RefreshCw,
  Search,
  Store,
} from 'lucide-react';
import { useLocations } from '@/hooks/use-locations';
import { getErrorMessage } from '@/config/api';
import { googleMapsUrl } from '@/components/shared/attendance-map';
import { LocationsMap } from '@/components/shared/locations-map';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Separator } from '@/components/ui/separator';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select';
import { EmptyState } from '@/components/shared/empty-state';
import { Skeleton } from '@/components/ui/skeleton';
import { ActiveFilterHint, FilterDrawer } from '@/components/shared/filter-drawer';
import { HeaderActions } from '@/components/layout/header-actions';
import { isLocationActive } from '@/types/location';

function formatCoord(value: number | string): string {
  const n = typeof value === 'number' ? value : Number(value);
  if (!Number.isFinite(n)) return String(value);
  return n.toFixed(6);
}

export function LocationsPage() {
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState('semua');
  const [focusId, setFocusId] = useState<number | null>(null);
  const [copiedId, setCopiedId] = useState<number | null>(null);

  const locationsQuery = useLocations({
    is_active: status === 'semua' ? undefined : status === 'aktif',
  });
  const allRows = useMemo(() => locationsQuery.data ?? [], [locationsQuery.data]);

  const rows = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return allRows;
    return allRows.filter((l) => l.name.toLowerCase().includes(q));
  }, [allRows, search]);

  const activeFilterCount = status !== 'semua' ? 1 : 0;
  const resetFilter = () => setStatus('semua');

  const handleCopy = async (id: number, text: string) => {
    try {
      await navigator.clipboard.writeText(text);
      setCopiedId(id);
      setTimeout(() => setCopiedId((cur) => (cur === id ? null : cur)), 2000);
    } catch {
      // clipboard tidak tersedia — abaikan
    }
  };

  return (
    <div className="w-full min-w-0">
      <HeaderActions>
        <Button variant="outline" size="sm" onClick={() => locationsQuery.refetch()} className="shrink-0">
          <RefreshCw className={`h-4 w-4 ${locationsQuery.isFetching ? 'animate-spin' : ''}`} />
          <span className="hidden sm:inline">Muat Ulang</span>
        </Button>
      </HeaderActions>
      <p className="mb-4 text-sm text-muted-foreground">
        Daftar lokasi toko beserta titik GPS dan radius absensi.
      </p>

      {/* Search + filter */}
      <div className="mb-4 flex items-start gap-2">
        <div className="relative min-w-0 flex-1">
          <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
          <Input
            placeholder="Cari nama toko..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full pl-9"
          />
        </div>
        <FilterDrawer
          activeCount={activeFilterCount}
          title="Filter Lokasi"
          onReset={resetFilter}
        >
          <div className="space-y-1.5">
            <Label>Status</Label>
            <Select value={status} onValueChange={setStatus}>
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
          search.trim()
            ? `Pencarian: "${search.trim()}"${status !== 'semua' ? ` • Status: ${status === 'aktif' ? 'Aktif' : 'Nonaktif'}` : ''}`
            : status !== 'semua'
              ? `Filter: Status ${status === 'aktif' ? 'Aktif' : 'Nonaktif'}`
              : null
        }
      />

      {/* Peta + daftar toko dalam satu card */}
      {locationsQuery.isLoading ? (
        <Card className="overflow-hidden">
          <CardContent className="space-y-3 p-4">
            <Skeleton className="h-56 sm:h-64" />
            {Array.from({ length: 2 }).map((_, i) => (
              <Skeleton key={i} className="h-24" />
            ))}
          </CardContent>
        </Card>
      ) : locationsQuery.isError ? (
        <Card>
          <CardContent className="flex flex-col items-center gap-3 p-8 text-center">
            <p className="font-semibold text-destructive">Gagal memuat lokasi</p>
            <p className="max-w-md text-sm text-muted-foreground">
              {getErrorMessage(locationsQuery.error)}
            </p>
            <Button variant="outline" size="sm" onClick={() => locationsQuery.refetch()}>
              <RefreshCw className="h-4 w-4" /> Coba Lagi
            </Button>
          </CardContent>
        </Card>
      ) : rows.length === 0 ? (
        <Card>
          <EmptyState
            icon={Store}
            title="Belum ada lokasi"
            description="Tidak ada lokasi toko yang cocok dengan pencarian dan filter ini."
          />
        </Card>
      ) : (
        <Card className="overflow-hidden">
          <CardHeader className="pb-3">
            <CardTitle className="flex flex-wrap items-center gap-2 text-base">
              <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-green-100 text-green-600">
                <MapPin className="h-4 w-4" />
              </span>
              <span className="min-w-0 flex-1 truncate">
                Peta & Daftar Toko{' '}
                <span className="whitespace-nowrap text-xs font-medium tabular-nums text-muted-foreground">
                  — {rows.length} toko
                </span>
              </span>
              <span className="flex shrink-0 flex-wrap items-center gap-x-3 gap-y-1 text-xs font-medium text-muted-foreground">
                <span className="flex items-center gap-1 whitespace-nowrap">
                  <span className="inline-block h-2.5 w-2.5 shrink-0 rounded-full bg-green-600" />
                  Aktif
                </span>
                <span className="flex items-center gap-1 whitespace-nowrap">
                  <span className="inline-block h-2.5 w-2.5 shrink-0 rounded-full bg-slate-500" />
                  Nonaktif
                </span>
              </span>
            </CardTitle>
          </CardHeader>
          <CardContent className="space-y-4">
            <LocationsMap locations={rows} focusId={focusId} />
            <Separator />
            <ul className="divide-y">
              {rows.map((loc) => {
                const active = isLocationActive(loc);
                const coordText = `${formatCoord(loc.latitude)}, ${formatCoord(loc.longitude)}`;
                const mapsUrl = (() => {
                  const lat = Number(loc.latitude);
                  const lng = Number(loc.longitude);
                  return Number.isFinite(lat) && Number.isFinite(lng)
                    ? googleMapsUrl(lat, lng)
                    : null;
                })();
                return (
                  <li key={loc.id} className="flex flex-col gap-2.5 py-4 first:pt-0 last:pb-0">
                    <div className="flex items-center gap-3">
                      <span
                        className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-xl ${
                          active ? 'bg-green-100 text-green-600' : 'bg-muted text-muted-foreground'
                        }`}
                      >
                        <Store className="h-5 w-5" />
                      </span>
                      <div className="min-w-0 flex-1">
                        <p className="truncate text-sm font-bold sm:text-base" title={loc.name}>
                          {loc.name}
                        </p>
                        <p className="text-xs text-muted-foreground">Radius {loc.radius_meter} m</p>
                      </div>
                      <Badge
                        variant={active ? 'success' : 'muted'}
                        className="shrink-0 whitespace-nowrap"
                      >
                        {active ? 'Aktif' : 'Nonaktif'}
                      </Badge>
                    </div>

                    <div className="flex items-center gap-2 rounded-lg bg-muted/60 px-3 py-2.5">
                      <MapPin className="h-4 w-4 shrink-0 text-muted-foreground" />
                      <p className="min-w-0 flex-1 truncate text-xs tabular-nums sm:text-sm" title={coordText}>
                        {coordText}
                      </p>
                      <Button
                        type="button"
                        variant="ghost"
                        size="icon"
                        className="h-7 w-7 shrink-0"
                        title="Salin koordinat"
                        onClick={() => handleCopy(loc.id, coordText)}
                      >
                        {copiedId === loc.id ? (
                          <Check className="h-3.5 w-3.5 text-green-600" />
                        ) : (
                          <Copy className="h-3.5 w-3.5" />
                        )}
                      </Button>
                    </div>

                    <div className="flex flex-wrap gap-2">
                      <Button
                        type="button"
                        variant="outline"
                        size="sm"
                        className="min-w-0 flex-1"
                        onClick={() => setFocusId((cur) => (cur === loc.id ? null : loc.id))}
                      >
                        <MapPin className="h-4 w-4 shrink-0" />
                        <span className="truncate">
                          {focusId === loc.id ? 'Tutup Fokus' : 'Lihat di Peta'}
                        </span>
                      </Button>
                      {mapsUrl && (
                        <Button variant="outline" size="sm" asChild className="shrink-0">
                          <a href={mapsUrl} target="_blank" rel="noreferrer">
                            <ExternalLink className="h-4 w-4" />
                            <span className="hidden sm:inline">Google Maps</span>
                          </a>
                        </Button>
                      )}
                    </div>
                  </li>
                );
              })}
            </ul>
          </CardContent>
        </Card>
      )}
    </div>
  );
}
