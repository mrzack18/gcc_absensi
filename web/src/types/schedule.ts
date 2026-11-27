export type ScheduleStatus = 'terjadwal' | 'libur' | 'cuti' | 'tidak_masuk';

export interface ScheduleItem {
  id: number;
  employee_id: number;
  shift_id: number | null;
  date: string;
  status: ScheduleStatus;
  employee_name: string;
  employee_code: string;
  shift_name: string | null;
  shift_start: string | null;
  shift_end: string | null;
}

export interface ScheduleFilters {
  date_from?: string;
  date_to?: string;
  employee_id?: number;
  shift_id?: number;
  status?: ScheduleStatus | '';
}

export const SCHEDULE_STATUS_OPTIONS: { value: ScheduleStatus; label: string }[] = [
  { value: 'terjadwal', label: 'Terjadwal' },
  { value: 'libur', label: 'Libur' },
  { value: 'cuti', label: 'Cuti' },
  { value: 'tidak_masuk', label: 'Tidak Masuk' },
];
