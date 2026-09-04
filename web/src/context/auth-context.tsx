import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { api, TOKEN_KEY, type ApiEnvelope } from '@/config/api';
import type { AuthUser, LoginResponse } from '@/types/auth';

interface AuthContextValue {
  user: AuthUser | null;
  /** true saat bootstrap awal (validasi token tersimpan). */
  bootstrapping: boolean;
  /** true saat proses login berlangsung. */
  loggingIn: boolean;
  login: (email: string, password: string) => Promise<void>;
  logout: () => void;
  refresh: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

export function AuthProvider({ children }: { children: ReactNode }) {
  const queryClient = useQueryClient();
  const [user, setUser] = useState<AuthUser | null>(null);
  const [bootstrapping, setBootstrapping] = useState(true);
  const [loggingIn, setLoggingIn] = useState(false);

  const logout = useCallback(() => {
    localStorage.removeItem(TOKEN_KEY);
    setUser(null);
    queryClient.clear();
  }, [queryClient]);

  const refresh = useCallback(async () => {
    const token = localStorage.getItem(TOKEN_KEY);
    if (!token) {
      setUser(null);
      return;
    }
    try {
      const res = await api.get<ApiEnvelope<AuthUser>>('/auth/me');
      if (res.data.data.role !== 'owner') {
        // Panel web ini khusus owner — tolak role lain.
        localStorage.removeItem(TOKEN_KEY);
        setUser(null);
        return;
      }
      setUser(res.data.data);
    } catch {
      localStorage.removeItem(TOKEN_KEY);
      setUser(null);
    }
  }, []);

  useEffect(() => {
    (async () => {
      await refresh();
      setBootstrapping(false);
    })();
  }, [refresh]);

  const login = useCallback(
    async (email: string, password: string) => {
      setLoggingIn(true);
      try {
        const res = await api.post<ApiEnvelope<LoginResponse>>('/auth/login', {
          email,
          password,
        });
        const { token, user: loggedUser } = res.data.data;
        if (loggedUser.role !== 'owner') {
          throw new Error(
            'Akun ini bukan role Owner. Gunakan aplikasi mobile atau hubungi administrator.',
          );
        }
        localStorage.setItem(TOKEN_KEY, token);
        // Ambil profil lengkap (termasuk phone).
        await refresh();
      } finally {
        setLoggingIn(false);
      }
    },
    [refresh],
  );

  const value = useMemo(
    () => ({ user, bootstrapping, loggingIn, login, logout, refresh }),
    [user, bootstrapping, loggingIn, login, logout, refresh],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth harus dipakai di dalam <AuthProvider>');
  return ctx;
}
