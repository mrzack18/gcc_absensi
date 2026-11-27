import { useMemo } from 'react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  Legend,
  Pie,
  PieChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import type { DashboardCounts, DashboardRow } from '@/types/dashboard';
import { formatOvertime } from '@/lib/format';
import { CHART_COLORS, ChartCard, ChartEmpty } from './chart-card';

const tooltipStyle = {
  borderRadius: 8,
  fontSize: 12,
  border: '1px solid hsl(var(--border))',
} as const;

/* ---------------------------------- Donut ---------------------------------- */

export function AttendanceDonut({ counts }: { counts: DashboardCounts }) {
  const data = useMemo(
    () => [
      { name: 'Hadir', value: counts.hadir, color: CHART_COLORS.green },
      { name: 'Terlambat', value: counts.terlambat, color: CHART_COLORS.amber },
      { name: 'Belum Hadir', value: counts.belum_hadir, color: CHART_COLORS.red },
      { name: 'Tidak Terjadwal', value: counts.tidak_terjadwal, color: CHART_COLORS.slate },
    ],
    [counts],
  );
  const total = data.reduce((s, d) => s + d.value, 0);

  return (
    <ChartCard title="Komposisi Kehadiran" subtitle="Distribusi status pegawai hari ini">
      {total === 0 ? (
        <ChartEmpty message="Belum ada data kehadiran." />
      ) : (
        <ResponsiveContainer width="100%" height="100%">
          <PieChart>
            <Pie
              data={data}
              dataKey="value"
              nameKey="name"
              innerRadius="55%"
              outerRadius="85%"
              paddingAngle={2}
              strokeWidth={0}
            >
              {data.map((d) => (
                <Cell key={d.name} fill={d.color} />
              ))}
            </Pie>
            <Tooltip
              contentStyle={tooltipStyle}
              formatter={(value) => [`${value} orang`, 'Jumlah']}
            />
            <Legend wrapperStyle={{ fontSize: 12 }} iconSize={10} />
          </PieChart>
        </ResponsiveContainer>
      )}
    </ChartCard>
  );
}

/* -------------------------------- Bar per shift ----------------------------- */

interface ShiftDatum {
  shift: string;
  Hadir: number;
  Terlambat: number;
}

export function ShiftBar({ rows }: { rows: DashboardRow[] }) {
  const data: ShiftDatum[] = useMemo(() => {
    const map = new Map<string, ShiftDatum>();
    for (const r of rows) {
      const key = r.shift_name ?? 'Tanpa Shift';
      const cur = map.get(key) ?? { shift: key, Hadir: 0, Terlambat: 0 };
      if (r.attendance_status === 'hadir') cur.Hadir += 1;
      else if (r.attendance_status === 'terlambat') cur.Terlambat += 1;
      map.set(key, cur);
    }
    return [...map.values()];
  }, [rows]);

  return (
    <ChartCard title="Kehadiran per Shift" subtitle="Hadir vs terlambat tiap shift">
      {data.length === 0 ? (
        <ChartEmpty message="Belum ada data shift." />
      ) : (
        <div className="h-full w-full overflow-x-auto">
          <div className="h-full min-w-[320px]">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data} margin={{ top: 4, right: 8, bottom: 0, left: -12 }}>
                <CartesianGrid strokeDasharray="3 3" vertical={false} />
                <XAxis
                  dataKey="shift"
                  tick={{ fontSize: 11 }}
                  tickLine={false}
                  axisLine={false}
                  interval={0}
                  angle={data.length > 3 ? -20 : 0}
                  dy={data.length > 3 ? 8 : 0}
                  height={data.length > 3 ? 48 : 30}
                />
                <YAxis tick={{ fontSize: 11 }} tickLine={false} axisLine={false} allowDecimals={false} />
                <Tooltip contentStyle={tooltipStyle} cursor={{ fill: 'hsl(var(--muted))' }} />
                <Legend wrapperStyle={{ fontSize: 12 }} iconSize={10} />
                <Bar dataKey="Hadir" fill={CHART_COLORS.green} radius={[4, 4, 0, 0]} />
                <Bar dataKey="Terlambat" fill={CHART_COLORS.amber} radius={[4, 4, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </div>
      )}
    </ChartCard>
  );
}

/* ---------------------------- Histogram jam masuk --------------------------- */

const HOUR_BUCKETS = ['05', '06', '07', '08', '09', '10+'];

export function CheckinHistogram({ rows }: { rows: DashboardRow[] }) {
  const data = useMemo(() => {
    const buckets = HOUR_BUCKETS.map((h) => ({ jam: h === '10+' ? '10+' : `${h}`, jumlah: 0 }));
    for (const r of rows) {
      if (!r.check_in_at) continue;
      const d = new Date(r.check_in_at.replace(' ', 'T'));
      if (Number.isNaN(d.getTime())) continue;
      const h = d.getHours();
      if (h <= 5) buckets[0].jumlah += 1;
      else if (h === 6) buckets[1].jumlah += 1;
      else if (h === 7) buckets[2].jumlah += 1;
      else if (h === 8) buckets[3].jumlah += 1;
      else if (h === 9) buckets[4].jumlah += 1;
      else buckets[5].jumlah += 1;
    }
    return buckets;
  }, [rows]);
  const total = data.reduce((s, d) => s + d.jumlah, 0);

  return (
    <ChartCard title="Distribusi Jam Check-in" subtitle="Kapan pegawai melakukan check-in">
      {total === 0 ? (
        <ChartEmpty message="Belum ada data check-in." />
      ) : (
        <ResponsiveContainer width="100%" height="100%">
          <BarChart data={data} margin={{ top: 4, right: 8, bottom: 0, left: -12 }}>
            <CartesianGrid strokeDasharray="3 3" vertical={false} />
            <XAxis dataKey="jam" tick={{ fontSize: 11 }} tickLine={false} axisLine={false} />
            <YAxis tick={{ fontSize: 11 }} tickLine={false} axisLine={false} allowDecimals={false} />
            <Tooltip
              contentStyle={tooltipStyle}
              cursor={{ fill: 'hsl(var(--muted))' }}
              formatter={(value) => [`${value} orang`, 'Check-in']}
              labelFormatter={(label) => `Jam ${label}`}
            />
            <Bar dataKey="jumlah" name="Check-in" fill={CHART_COLORS.blue} radius={[4, 4, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>
      )}
    </ChartCard>
  );
}

/* -------------------------------- Top lembur -------------------------------- */

export function TopOvertime({ rows }: { rows: DashboardRow[] }) {
  const data = useMemo(
    () =>
      rows
        .filter((r) => (r.overtime_minutes ?? 0) > 0)
        .sort((a, b) => (b.overtime_minutes ?? 0) - (a.overtime_minutes ?? 0))
        .slice(0, 5)
        .map((r) => ({
          name: r.employee_name.length > 14 ? `${r.employee_name.slice(0, 13)}…` : r.employee_name,
          menit: r.overtime_minutes ?? 0,
        })),
    [rows],
  );

  return (
    <ChartCard title="Top 5 Lembur" subtitle="Pegawai dengan lembur terbesar">
      {data.length === 0 ? (
        <ChartEmpty message="Tidak ada lembur hari ini." />
      ) : (
        <ResponsiveContainer width="100%" height="100%">
          <BarChart data={data} layout="vertical" margin={{ top: 0, right: 12, bottom: 0, left: 8 }}>
            <CartesianGrid strokeDasharray="3 3" horizontal={false} />
            <XAxis type="number" tick={{ fontSize: 11 }} tickLine={false} axisLine={false} />
            <YAxis
              type="category"
              dataKey="name"
              tick={{ fontSize: 11 }}
              tickLine={false}
              axisLine={false}
              width={110}
            />
            <Tooltip
              contentStyle={tooltipStyle}
              cursor={{ fill: 'hsl(var(--muted))' }}
              formatter={(value) => [formatOvertime(Number(value)), 'Lembur']}
            />
            <Bar dataKey="menit" name="Lembur" fill={CHART_COLORS.teal} radius={[0, 4, 4, 0]} />
          </BarChart>
        </ResponsiveContainer>
      )}
    </ChartCard>
  );
}
