import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type { AuthUser } from '@/types/auth';

export function useProfile() {
  return useQuery({
    queryKey: ['profile'],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<AuthUser>>('/auth/me');
      return res.data.data;
    },
  });
}

export function useUpdateProfile() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (payload: { name?: string; email?: string; phone?: string | null }) => {
      const res = await api.put<ApiEnvelope<null>>('/auth/profile', payload);
      return res.data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['profile'] });
    },
  });
}

export function useUpdatePassword() {
  return useMutation({
    mutationFn: async (payload: { old_password: string; new_password: string }) => {
      const res = await api.put<ApiEnvelope<null>>('/auth/password', payload);
      return res.data;
    },
  });
}
