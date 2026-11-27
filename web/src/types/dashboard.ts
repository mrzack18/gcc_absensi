export interface DashboardCounts {
  total_employees: number;
  hadir: number;
  terlambat: number;
  belum_hadir: number;
  sedang_kerja: number;
  sudah_checkout: number;
  tidak_terjadwal: number;
}

export type AttendanceStatus =
  | 'hadir'
  | 'terlambat'
  | 'tidak_hadir'
  | 'belum_checkout';

export interface DashboardRow {
  employee_id: number;
  employee_name: string;
  employee_code: string;
  schedule_status: string | null;
  shift_id: number | null;
  shift_name: string | null;
  shift_start: string | null;
  shift_end: string | null;
  attendance_id: number | null;
  attendance_status: AttendanceStatus | null;
  check_in_at: string | null;
  check_out_at: string | null;
  overtime_minutes: number;
  normal_work_minutes: number;
  normal_work_hours: number;
  hourly_rate: number;
  overtime_multiplier: number;
}

export interface DashboardPayroll {
  total_normal_minutes: number;
  total_normal_hours: number;
  total_overtime_minutes: number;
}

export interface DashboardSummary {
  date: string;
  counts: DashboardCounts;
  payroll: DashboardPayroll;
  rows: DashboardRow[];
}

export interface DashboardFilters {
  date?: string;
  shift_id?: number;
  employee_id?: number;
}
