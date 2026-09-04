import { useQuery } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type { ScheduleFilters, ScheduleItem } from '@/types/schedule';

function toParams(f: ScheduleFilters) {
  return {
    ...(f.date_from ? { date_from: f.date_from } : {}),
    ...(f.date_to ? { date_to: f.date_to } : {}),
    ...(f.employee_id ? { employee_id: f.employee_id } : {}),
    ...(f.shift_id ? { shift_id: f.shift_id } : {}),
    ...(f.status ? { status: f.status } : {}),
  };
}

/** Daftar jadwal (read-only untuk owner). Backend membatasi 500 baris terbaru. */
export function useSchedules(filters: ScheduleFilters) {
  const { date_from = '', date_to = '', employee_id = '', shift_id = '', status = '' } = {
    ...filters,
    employee_id: filters.employee_id ?? '',
    shift_id: filters.shift_id ?? '',
  };
  return useQuery({
    queryKey: ['schedules', date_from, date_to, employee_id, shift_id, status],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<ScheduleItem[]>>('/admin/schedules', {
        params: toParams(filters),
      });
      return res.data.data;
    },
    placeholderData: (prev) => prev,
  });
}
