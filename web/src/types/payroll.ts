export interface PayrollSettings {
  monthly_salary: number;
  work_days_per_week: number;
  work_hours_per_day: number;
  break_minutes: number;
  weeks_per_month: number;
  hourly_rate: number;
  overtime_multiplier: number;
  overtime_rate: number;
  total_work_minutes_per_month: number;
  scope?: 'global' | 'employee' | 'default';
  employee_id?: number | null;
}

export interface PayrollSettingsRow extends PayrollSettings {
  id: number;
  notes: string | null;
  is_active: boolean;
  created_at: string;
  updated_at: string;
  employee_name?: string | null;
  employee_code?: string | null;
}

export interface PayrollSettingsListResponse {
  global: PayrollSettingsRow | null;
  overrides: PayrollSettingsRow[];
}

export interface PayrollSettingsPayload {
  monthly_salary: number;
  work_days_per_week: number;
  work_hours_per_day: number;
  break_minutes: number;
  weeks_per_month: number;
  hourly_rate: number;
  overtime_multiplier?: number;
  is_active?: boolean;
  notes?: string | null;
}
