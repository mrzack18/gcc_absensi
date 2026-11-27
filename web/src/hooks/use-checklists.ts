import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type {
  ChecklistItem,
  CreateChecklistPayload,
  UpdateChecklistPayload,
} from '@/types/checklist';

export function useChecklists() {
  return useQuery({
    queryKey: ['checklists'],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<ChecklistItem[]>>('/admin/checklists');
      return res.data.data;
    },
  });
}

export function useCreateChecklist() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (payload: CreateChecklistPayload) => {
      const res = await api.post<ApiEnvelope<ChecklistItem>>('/admin/checklists', payload);
      return res.data.data;
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: ['checklists'] }),
  });
}

export function useUpdateChecklist() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async ({ id, payload }: { id: number; payload: UpdateChecklistPayload }) => {
      const res = await api.put<ApiEnvelope<ChecklistItem>>(
        `/admin/checklists/${id}`,
        payload,
      );
      return res.data.data;
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: ['checklists'] }),
  });
}

export function useToggleChecklist() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (id: number) => {
      const res = await api.patch<ApiEnvelope<ChecklistItem>>(
        `/admin/checklists/${id}/toggle`,
      );
      return res.data.data;
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: ['checklists'] }),
  });
}

export function useDeleteChecklist() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (id: number) => {
      await api.delete(`/admin/checklists/${id}`);
    },
    onSuccess: () => qc.invalidateQueries({ queryKey: ['checklists'] }),
  });
}
