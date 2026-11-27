import { useQuery } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type { LocationFilters, StoreLocation } from '@/types/location';

/** Daftar lokasi toko. */
export function useLocations(filters: LocationFilters = {}) {
  const { is_active } = filters;
  return useQuery({
    queryKey: ['locations', is_active ?? 'semua'],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<StoreLocation[]>>('/admin/locations', {
        params: {
          ...(is_active !== undefined ? { is_active: is_active ? 'true' : 'false' } : {}),
        },
      });
      return res.data.data;
    },
    placeholderData: (prev) => prev,
  });
}
