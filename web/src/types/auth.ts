export type UserRole = 'admin' | 'pegawai' | 'owner';

export interface AuthUser {
  id: number;
  name: string;
  email: string;
  role: UserRole;
  phone?: string | null;
  employee_id?: number | null;
  employee_code?: string | null;
}

export interface LoginResponse {
  token: string;
  user: AuthUser;
}
