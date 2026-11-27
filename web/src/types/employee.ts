export type EmployeeStatus = 'aktif' | 'nonaktif';

export interface Employee {
  id: number;
  user_id: number;
  name: string;
  email: string;
  employee_code: string;
  phone: string | null;
  position: string | null;
  payday: number | null;
  hire_date: string | null;
  status: EmployeeStatus;
  role?: string;
}

export interface EmployeeListResponse {
  rows: Employee[];
  total: number;
  page: number;
  limit: number;
}

export interface EmployeeFilters {
  q?: string;
  status?: EmployeeStatus | 'semua';
  page?: number;
  limit?: number;
}

export interface CreateEmployeePayload {
  name: string;
  email: string;
  password: string;
  employee_code: string;
  phone?: string;
  position?: string;
  status?: EmployeeStatus;
}

export interface UpdateEmployeePayload {
  name?: string;
  phone?: string | null;
  position?: string | null;
  payday?: number | null;
  hire_date?: string | null;
  status?: EmployeeStatus;
}
