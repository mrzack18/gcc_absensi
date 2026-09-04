import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type {
  CreateEmployeePayload,
  Employee,
  EmployeeFilters,
  EmployeeListResponse,
  UpdateEmployeePayload,
} from '@/types/employee';

export function useEmployees(filters: EmployeeFilters) {
  const { q = '', status = 'semua', page = 1, limit = 10 } = filters;
  return useQuery({
    queryKey: ['employees', q, status, page, limit],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<EmployeeListResponse>>('/admin/employees', {
        params: {
          ...(q ? { q } : {}),
          ...(status && status !== 'semua' ? { status } : {}),
          page,
          limit,
        },
      });
      return res.data.data;
    },
    placeholderData: (prev) => prev,
  });
}

/** Daftar ringkas untuk dropdown filter (limit besar, tanpa paginasi UI). */
export function useEmployeeOptions() {
  return useQuery({
    queryKey: ['employee-options'],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<EmployeeListResponse>>('/admin/employees', {
        params: { limit: 500 },
      });
      return res.data.data.rows;
    },
    staleTime: 60_000,
  });
}

export function useCreateEmployee() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (payload: CreateEmployeePayload) => {
      const res = await api.post<ApiEnvelope<Employee>>('/admin/employees', payload);
      return res.data.data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['employees'] });
      qc.invalidateQueries({ queryKey: ['employee-options'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
    },
  });
}

export function useUpdateEmployee() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, payload }: { id: number; payload: UpdateEmployeePayload }) => {
      const res = await api.put<ApiEnvelope<Employee>>(`/admin/employees/${id}`, payload);
      return res.data.data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['employees'] });
      qc.invalidateQueries({ queryKey: ['employee-options'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
    },
  });
}

export function useDeleteEmployee() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (id: number) => {
      await api.delete(`/admin/employees/${id}`);
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['employees'] });
      qc.invalidateQueries({ queryKey: ['employee-options'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
    },
  });
}
