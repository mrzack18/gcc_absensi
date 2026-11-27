import { Link, useParams } from 'react-router-dom';
import { useState } from 'react';
import { motion } from 'framer-motion';
import {
  ArrowLeft,
  Camera,
  CheckCircle2,
  Circle,
  ClipboardList,
  ExternalLink,
  Eye,
  FileText,
  Hourglass,
  LogIn,
  LogOut,
  MapPin,
  RefreshCw,
  Timer,
} from 'lucide-react';
import { useReportDetail } from '@/hooks/use-reports';
import { getErrorMessage, photoUrl } from '@/config/api';
import { AttendanceMap, googleMapsUrl, parseCoord, type MapPoint } from '@/components/shared/attendance-map';
import { Avatar, AvatarFallback } from '@/components/ui/avatar';
import { Button } from '@/components/ui/button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import {
  Dialog,
  DialogContent,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog';
import { Separator } from '@/components/ui/separator';
import { Skeleton } from '@/components/ui/skeleton';
import { StatusBadge } from '@/components/shared/status-badge';
import {
  avatarTone,
  formatDateTime,
  formatJam,
  formatOvertime,
  formatTanggalLong,
  formatWorkMinutes,
  initials,
} from '@/lib/format';

const sectionAnim = {
  initial: { opacity: 0, y: 16 },
  animate: { opacity: 1, y: 0 },
};

export function ReportDetailPage() {
  const { id } = useParams<{ id: string }>();
  const numericId = id ? Number(id) : undefined;
  const detailQuery = useReportDetail(numericId);

  if (detailQuery.isLoading) {
    return (
      <div className="space-y-4">
        <Skeleton className="h-10 w-40" />
        <Skeleton className="h-32" />
        <div className="grid gap-4 md:grid-cols-2">
          <Skeleton className="h-64" />
          <Skeleton className="h-64" />
        </div>
      </div>
    );
  }

  if (detailQuery.isError || !detailQuery.data) {
    return (
      <div>
        <Button variant="ghost" size="sm" asChild className="mb-4">
          <Link to="/reports"><ArrowLeft className="h-4 w-4" /> Kembali</Link>
        </Button>
        <Card>
          <CardContent className="flex flex-col items-center gap-3 p-8 text-center">
            <p className="font-semibold text-destructive">Gagal memuat detail laporan</p>
            <p className="text-sm text-muted-foreground">
              {detailQuery.isError ? getErrorMessage(detailQuery.error) : 'Data tidak ditemukan'}
            </p>
            <Button variant="outline" size="sm" onClick={() => detailQuery.refetch()}>
              <RefreshCw className="h-4 w-4" /> Coba Lagi
            </Button>
          </CardContent>
        </Card>
      </div>
    );
  }

  const d = detailQuery.data;
  const photoIn = photoUrl(d.check_in_photo_path);
  const photoOut = photoUrl(d.check_out_photo_path);
  const checkedCount = d.checklists.filter((c) => c.is_checked === true || c.is_checked === 1).length;

  const inLat = parseCoord(d.check_in_lat, true);
  const inLng = parseCoord(d.check_in_lng, false);
  const mapPointIn: MapPoint | null =
    inLat !== null && inLng !== null && (inLat !== 0 || inLng !== 0)
      ? {
          lat: inLat,
          lng: inLng,
          label: 'Check-in',
          sub: formatDateTime(d.check_in_at),
          tone: 'green',
        }
      : null;
  const outLat = parseCoord(d.check_out_lat, true);
  const outLng = parseCoord(d.check_out_lng, false);
  const mapPointOut: MapPoint | null =
    outLat !== null && outLng !== null && (outLat !== 0 || outLng !== 0)
      ? {
          lat: outLat,
          lng: outLng,
          label: 'Check-out',
          sub: d.check_out_at ? formatDateTime(d.check_out_at) : undefined,
          tone: 'sky',
        }
      : null;

  return (
    <div className="mx-auto w-full min-w-0 max-w-5xl space-y-4 xl:max-w-6xl">
      <Button variant="ghost" size="sm" asChild className="max-w-full">
        <Link to="/reports" className="truncate"><ArrowLeft className="h-4 w-4 shrink-0" /> <span className="truncate">Kembali ke Laporan</span></Link>
      </Button>

      {/* Ringkasan */}
      <motion.div {...sectionAnim} transition={{ duration: 0.3 }}>
        <Card className="overflow-hidden">
          <div className="bg-gradient-to-r from-[#2563EB] to-[#1D4ED8] p-4 text-white sm:p-5">
            <div className="flex items-center gap-3 sm:gap-4">
              <Avatar className="h-10 w-10 shrink-0 sm:h-12 sm:w-12">
                <AvatarFallback className={`text-base font-bold sm:text-lg ${avatarTone(d.employee_name)}`}>
                  {initials(d.employee_name)}
                </AvatarFallback>
              </Avatar>
              <div className="min-w-0 flex-1">
                <h1 className="truncate text-base font-bold sm:text-xl">{d.employee_name}</h1>
                <p className="truncate text-xs text-white/85 sm:text-sm">
                  {d.employee_code} • {formatTanggalLong(d.date)}
                </p>
              </div>
              <StatusBadge status={d.status} className="shrink-0 bg-white/20 text-white" />
            </div>
          </div>
          <CardContent className="grid grid-cols-2 gap-4 p-4 sm:grid-cols-4 sm:p-5">
            <Info label="Shift" value={d.shift_name ?? '-'} sub={d.shift_start ? `${d.shift_start}–${d.shift_end}` : undefined} />
            <Info label="Jam Masuk" value={formatJam(d.check_in_at)} />
            <Info label="Jam Pulang" value={formatJam(d.check_out_at)} />
            <Info label="Lembur" value={formatOvertime(d.overtime_minutes)} />
          </CardContent>
        </Card>
      </motion.div>

      {/* Ringkasan jam kerja & lembur (tanpa nominal gaji) */}
      <motion.div {...sectionAnim} transition={{ duration: 0.3, delay: 0.04 }}>
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex items-center gap-2 text-base">
              <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-emerald-100 text-emerald-600">
                <Hourglass className="h-4 w-4" />
              </span>
              Jam Kerja & Lembur
            </CardTitle>
          </CardHeader>
          <CardContent className="grid grid-cols-2 gap-4 sm:grid-cols-3">
            <Info
              label="Jam Kerja Normal"
              value={formatWorkMinutes(d.normal_work_minutes)}
              sub={d.normal_work_hours != null ? `${d.normal_work_hours.toFixed(2)} jam` : undefined}
            />
            <Info
              label="Lembur"
              value={formatOvertime(d.overtime_minutes)}
              sub={d.overtime_multiplier ? `Tarif lembur ${d.overtime_multiplier}x dari tarif normal` : undefined}
            />
            <Info
              label="Status"
              value={d.status === 'hadir' ? 'Hadir' : d.status === 'terlambat' ? 'Terlambat' : d.status === 'tidak_hadir' ? 'Tidak Hadir' : 'Belum Checkout'}
            />
          </CardContent>
        </Card>
      </motion.div>

      <p className="px-1 text-xs text-muted-foreground">
        Perhitungan gaji bulanan tersedia di menu{' '}
        <span className="font-semibold">Penggajian → Pengaturan Gaji</span>{' '}
        berdasarkan periode gaji ({d.employee_code}).
      </p>

      {/* Check-in & Check-out */}
      <div className="grid items-stretch gap-4 md:grid-cols-2">
        <motion.div {...sectionAnim} transition={{ duration: 0.3, delay: 0.08 }} className="min-w-0">
          <Card className="h-full">
            <CardHeader className="pb-3">
              <CardTitle className="flex items-center gap-2 text-base">
                <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-green-100 text-green-600">
                  <LogIn className="h-4 w-4" />
                </span>
                Check-in
              </CardTitle>
            </CardHeader>
            <CardContent className="space-y-3">
              <DetailRow icon={Timer} label="Waktu" value={formatDateTime(d.check_in_at)} />
              <DetailRow
                icon={MapPin}
                label="Lokasi"
                value={d.check_in_lat != null && d.check_in_lng != null ? `${d.check_in_lat}, ${d.check_in_lng}` : '-'}
              />
              <MiniMapBlock point={mapPointIn} label="Peta Check-in" />
              <PhotoBlock src={photoIn} label="Foto check-in" />
            </CardContent>
          </Card>
        </motion.div>

        <motion.div {...sectionAnim} transition={{ duration: 0.3, delay: 0.14 }} className="min-w-0">
          <Card className="h-full">
            <CardHeader className="pb-3">
              <CardTitle className="flex items-center gap-2 text-base">
                <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-sky-100 text-sky-600">
                  <LogOut className="h-4 w-4" />
                </span>
                Check-out
              </CardTitle>
            </CardHeader>
            <CardContent className="space-y-3">
              {d.check_out_at ? (
                <>
                  <DetailRow icon={Timer} label="Waktu" value={formatDateTime(d.check_out_at)} />
                  <DetailRow
                    icon={MapPin}
                    label="Lokasi"
                    value={d.check_out_lat != null && d.check_out_lng != null ? `${d.check_out_lat}, ${d.check_out_lng}` : '-'}
                  />
                  <MiniMapBlock point={mapPointOut} label="Peta Check-out" />
                  <PhotoBlock src={photoOut} label="Foto check-out" />
                </>
              ) : (
                <p className="rounded-lg bg-muted/60 px-3 py-6 text-center text-sm text-muted-foreground">
                  Belum check-out
                </p>
              )}
            </CardContent>
          </Card>
        </motion.div>
      </div>

      {/* Checklist */}
      <motion.div {...sectionAnim} transition={{ duration: 0.3, delay: 0.2 }}>
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex flex-wrap items-center gap-2 text-base">
              <span className="flex h-8 w-8 shrink-0 items-center justify-center rounded-lg bg-amber-100 text-amber-600">
                <ClipboardList className="h-4 w-4" />
              </span>
              <span className="min-w-0 flex-1 truncate">Checklist Pulang</span>
              <span className="shrink-0 whitespace-nowrap text-xs font-medium tabular-nums text-muted-foreground">
                {checkedCount}/{d.checklists.length} selesai
              </span>
            </CardTitle>
          </CardHeader>
          <CardContent>
            {d.checklists.length === 0 ? (
              <p className="py-4 text-center text-sm text-muted-foreground">Tidak ada checklist.</p>
            ) : (
              <ul className="divide-y">
                {d.checklists.map((c) => {
                  const checked = c.is_checked === true || c.is_checked === 1;
                  return (
                    <li key={c.checklist_item_id} className="flex items-center gap-3 py-2.5">
                      {checked ? (
                        <CheckCircle2 className="h-5 w-5 shrink-0 text-green-600" />
                      ) : (
                        <Circle className="h-5 w-5 shrink-0 text-muted-foreground" />
                      )}
                      <span className={`min-w-0 flex-1 break-words text-sm ${checked ? '' : 'text-muted-foreground'}`}>
                        {c.title}
                      </span>
                    </li>
                  );
                })}
              </ul>
            )}
          </CardContent>
        </Card>
      </motion.div>

      {/* Laporan kerja */}
      <motion.div {...sectionAnim} transition={{ duration: 0.3, delay: 0.26 }}>
        <Card>
          <CardHeader className="pb-3">
            <CardTitle className="flex items-center gap-2 text-base">
              <span className="flex h-8 w-8 items-center justify-center rounded-lg bg-violet-100 text-violet-600">
                <FileText className="h-4 w-4" />
              </span>
              Laporan Kerja
            </CardTitle>
          </CardHeader>
          <CardContent>
            {d.work_report ? (
              <p className="whitespace-pre-wrap rounded-lg bg-muted/60 p-4 text-sm leading-relaxed">
                {d.work_report}
              </p>
            ) : (
              <p className="py-2 text-center text-sm text-muted-foreground">
                Tidak ada laporan kerja.
              </p>
            )}
          </CardContent>
        </Card>
      </motion.div>
    </div>
  );
}

function Info({ label, value, sub }: { label: string; value: string | number; sub?: string }) {
  return (
    <div className="min-w-0">
      <p className="text-xs text-muted-foreground">{label}</p>
      <p className="truncate text-sm font-semibold tabular-nums" title={String(value)}>{value}</p>
      {sub && <p className="truncate text-xs tabular-nums text-muted-foreground" title={sub}>{sub}</p>}
    </div>
  );
}

function DetailRow({ icon: Icon, label, value }: { icon: typeof Timer; label: string; value: string }) {
  return (
    <div className="flex items-start gap-2.5 text-sm">
      <Icon className="mt-0.5 h-4 w-4 shrink-0 text-muted-foreground" />
      <div className="min-w-0 flex-1">
        <p className="text-xs text-muted-foreground">{label}</p>
        <p className="break-words font-medium tabular-nums">{value}</p>
      </div>
    </div>
  );
}

function MiniMapBlock({ point, label }: { point: MapPoint | null; label: string }) {
  return (
    <div className="min-w-0">
      <Separator className="mb-3" />
      <p className="mb-2 flex items-center gap-1.5 text-xs text-muted-foreground">
        <MapPin className="h-3.5 w-3.5 shrink-0" />
        {label}
      </p>
      <div className="[&_div.leaflet-container]:!h-40 [&_div.leaflet-container]:sm:!h-48">
        <AttendanceMap points={point ? [point] : []} />
      </div>
      {point && (
        <a
          href={googleMapsUrl(point.lat, point.lng)}
          target="_blank"
          rel="noreferrer"
          className="mt-2 inline-flex items-center gap-1 text-xs font-medium text-primary hover:underline"
        >
          <ExternalLink className="h-3.5 w-3.5 shrink-0" />
          Buka di Google Maps
        </a>
      )}
    </div>
  );
}

function PhotoBlock({ src, label }: { src: string | null; label: string }) {
  const [failed, setFailed] = useState(false);
  const [open, setOpen] = useState(false);
  if (!src || failed) {
    return (
      <div className="flex items-center gap-2 rounded-lg bg-muted/60 p-3 text-xs text-muted-foreground">
        <Camera className="h-4 w-4 shrink-0" /> Tidak ada foto
      </div>
    );
  }
  return (
    <div className="min-w-0">
      <Separator className="mb-3" />
      <p className="mb-2 text-xs text-muted-foreground">{label}</p>
      <div className="flex flex-col gap-2 rounded-lg border bg-muted/40 p-3 sm:flex-row sm:items-center">
        <div className="flex min-w-0 flex-1 items-center gap-2.5">
          <span className="flex h-10 w-10 shrink-0 items-center justify-center rounded-lg bg-muted text-muted-foreground">
            <Camera className="h-5 w-5" />
          </span>
          <div className="min-w-0 flex-1">
            <p className="truncate text-sm font-medium">Foto tersedia</p>
            <p className="truncate text-xs text-muted-foreground">Disembunyikan demi privasi</p>
          </div>
        </div>
        <Button
          type="button"
          variant="outline"
          size="sm"
          onClick={() => setOpen(true)}
          className="w-full shrink-0 sm:w-auto"
        >
          <Eye className="h-4 w-4" />
          Lihat Foto
        </Button>
      </div>

      <Dialog open={open} onOpenChange={setOpen}>
        <DialogContent className="sm:max-w-lg">
          <DialogHeader>
            <DialogTitle className="truncate pr-8 text-base">{label}</DialogTitle>
          </DialogHeader>
          <div className="min-w-0 overflow-hidden rounded-lg border bg-muted/40">
            <img
              src={src}
              alt={label}
              loading="lazy"
              className="max-h-[70vh] w-full object-contain"
              onError={() => {
                setFailed(true);
                setOpen(false);
              }}
            />
          </div>
        </DialogContent>
      </Dialog>
    </div>
  );
}
