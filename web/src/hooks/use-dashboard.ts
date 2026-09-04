import { useQuery } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type { DashboardFilters, DashboardSummary } from '@/types/dashboard';

export function useDashboard(filters: DashboardFilters) {
  const { date, shift_id, employee_id } = filters;
  return useQuery({
    queryKey: ['dashboard', date ?? '', shift_id ?? '', employee_id ?? ''],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<DashboardSummary>>('/admin/dashboard', {
        params: {
          ...(date ? { date } : {}),
          ...(shift_id ? { shift_id } : {}),
          ...(employee_id ? { employee_id } : {}),
        },
      });
      return res.data.data;
    },
  });
}
