import { useQuery } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type { AttendanceDetail, ReportFilters, ReportItem } from '@/types/report';

function toParams(f: ReportFilters) {
  return {
    ...(f.date_from ? { date_from: f.date_from } : {}),
    ...(f.date_to ? { date_to: f.date_to } : {}),
    ...(f.employee_id ? { employee_id: f.employee_id } : {}),
    ...(f.shift_id ? { shift_id: f.shift_id } : {}),
    ...(f.status ? { status: f.status } : {}),
  };
}

export function useReports(filters: ReportFilters) {
  const { date_from = '', date_to = '', employee_id = '', shift_id = '', status = '' } = {
    ...filters,
    employee_id: filters.employee_id ?? '',
    shift_id: filters.shift_id ?? '',
  };
  return useQuery({
    queryKey: ['reports', date_from, date_to, employee_id, shift_id, status],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<ReportItem[]>>('/admin/reports', {
        params: toParams(filters),
      });
      return res.data.data;
    },
    placeholderData: (prev) => prev,
  });
}

export function useReportDetail(id: number | undefined) {
  return useQuery({
    queryKey: ['report-detail', id],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<AttendanceDetail>>(
        `/admin/attendances/${id}`,
      );
      return res.data.data;
    },
    enabled: id !== undefined && !Number.isNaN(id),
  });
}

/** Unduh CSV laporan. Backend mengembalikan raw CSV (bukan envelope JSON). */
export async function exportReportsCsv(filters: ReportFilters): Promise<void> {
  const res = await api.get('/admin/reports/export', {
    params: { ...toParams(filters), format: 'csv' },
    responseType: 'blob',
  });
  const blob = new Blob([res.data], { type: 'text/csv;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  const today = new Date().toISOString().slice(0, 10);
  a.href = url;
  a.download = `laporan-absensi_${today}.csv`;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}
