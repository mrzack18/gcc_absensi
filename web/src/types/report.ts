import type { AttendanceStatus } from './dashboard';

export interface ReportItem {
  id: number;
  employee_id: number;
  date: string;
  status: AttendanceStatus;
  check_in_at: string | null;
  check_out_at: string | null;
  overtime_minutes: number;
  normal_work_minutes: number;
  normal_work_hours: number;
  hourly_rate: number;
  overtime_multiplier: number;
  shift_id: number | null;
  shift_name: string | null;
  shift_start: string | null;
  shift_end: string | null;
  employee_name: string;
  employee_code: string;
}

export interface ReportFilters {
  date_from?: string;
  date_to?: string;
  employee_id?: number;
  shift_id?: number;
  status?: AttendanceStatus | '';
}

export interface ChecklistEntry {
  checklist_item_id: number;
  is_checked: number | boolean;
  title: string;
  order_index: number;
}

export interface AttendanceDetail {
  id: number;
  employee_id: number;
  schedule_id: number | null;
  date: string;
  check_in_at: string | null;
  check_in_photo_path: string | null;
  check_in_lat: number | string | null;
  check_in_lng: number | string | null;
  check_out_at: string | null;
  check_out_photo_path: string | null;
  check_out_lat: number | string | null;
  check_out_lng: number | string | null;
  overtime_minutes: number;
  work_report: string | null;
  status: AttendanceStatus;
  employee_name: string;
  employee_code: string;
  shift_id: number | null;
  shift_name: string | null;
  shift_start: string | null;
  shift_end: string | null;
  checklists: ChecklistEntry[];
  normal_work_minutes: number;
  normal_work_hours: number;
  overtime_multiplier: number;
  hourly_rate: number;
  rate_per_minute: number;
  rate_per_second: number;
}
