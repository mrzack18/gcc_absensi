import axios, { AxiosError } from 'axios';

export const TOKEN_KEY = 'gcc_token';

/** Base URL backend, mis. http://localhost:3000 (tanpa /api). */
export const API_BASE_URL =
  import.meta.env.VITE_API_URL?.replace(/\/+$/, '') || 'http://localhost:3000';

export function photoUrl(path?: string | null): string | null {
  if (!path) return null;
  if (/^https?:\/\//i.test(path)) return path;
  return `${API_BASE_URL}/uploads/${path.replace(/^\/+/, '')}`;
}

export const api = axios.create({
  baseURL: `${API_BASE_URL}/api`,
  timeout: 20_000,
  headers: { Accept: 'application/json' },
});

api.interceptors.request.use((config) => {
  const token = localStorage.getItem(TOKEN_KEY);
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

api.interceptors.response.use(
  (res) => res,
  (err: AxiosError) => {
    if (err.response?.status === 401 && window.location.pathname !== '/login') {
      localStorage.removeItem(TOKEN_KEY);
      window.location.href = '/login';
    }
    return Promise.reject(err);
  },
);

/** Backend selalu membungkus respons JSON dalam { success, message, data }. */
export interface ApiEnvelope<T> {
  success: boolean;
  message: string;
  data: T;
}

/** Ambil pesan error yang ramah dari AxiosError. */
export function getErrorMessage(err: unknown, fallback = 'Terjadi kesalahan'): string {
  if (axios.isAxiosError(err)) {
    const data = err.response?.data as { message?: string } | undefined;
    if (data?.message) return data.message;
    if (err.code === 'ECONNABORTED') return 'Koneksi ke server timeout';
    if (err.message === 'Network Error') return 'Tidak dapat terhubung ke server';
  }
  if (err instanceof Error) return err.message;
  return fallback;
}
