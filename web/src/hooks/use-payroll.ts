import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { api, type ApiEnvelope } from '@/config/api';
import type {
  PayrollSettings,
  PayrollSettingsListResponse,
  PayrollSettingsPayload,
} from '@/types/payroll';

export interface PayPeriodSummary {
  employee: {
    id: number;
    name: string;
    employee_code: string;
    payday: number | null;
    hire_date: string | null;
  };
  pay_period: {
    from: string;
    to: string;
    next_payday: string;
    days_until_payday: number;
    days_in_period: number;
    today: string;
  } | null;
  settings: {
    monthly_salary: number;
    work_days_per_week: number;
    work_hours_per_day: number;
    break_minutes: number;
    weeks_per_month: number;
    hourly_rate: number;
    overtime_multiplier: number;
    overtime_rate: number;
    total_work_minutes_per_month: number;
  };
  totals: {
    workdays_count: number;
    normal_minutes: number;
    normal_hours: number;
    overtime_minutes: number;
    overtime_hours: number;
    work_value: number;
    overtime_value: number;
    total_payable: number;
  } | null;
  attendances?: Array<{
    date: string;
    status: string;
    check_in_at: string | null;
    check_out_at: string | null;
    normal_work_minutes: number;
    normal_work_hours: number;
    overtime_minutes: number;
    overtime_value: number;
  }>;
  message?: string;
}

export function usePayrollSummary(employeeId?: number | null) {
  return useQuery({
    queryKey: ['payroll-summary', employeeId ?? 'me'],
    queryFn: async () => {
      const path = employeeId
        ? `/admin/payroll/summary?employee_id=${employeeId}`
        : `/admin/payroll/summary/me`;
      const res = await api.get<ApiEnvelope<PayPeriodSummary>>(path);
      return res.data.data;
    },
    staleTime: 30_000,
  });
}

export function usePayrollSettings(employeeId?: number | null) {
  return useQuery({
    queryKey: ['payroll-settings', employeeId ?? 'global'],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<PayrollSettings>>('/admin/payroll/settings', {
        params: employeeId ? { employee_id: employeeId } : {},
      });
      return res.data.data;
    },
    staleTime: 60_000,
  });
}

export function usePayrollSettingsList() {
  return useQuery({
    queryKey: ['payroll-settings-list'],
    queryFn: async () => {
      const res = await api.get<ApiEnvelope<PayrollSettingsListResponse>>(
        '/admin/payroll/settings/list',
      );
      return res.data.data;
    },
  });
}

export function useUpdateGlobalPayroll() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (payload: PayrollSettingsPayload) => {
      const res = await api.put<ApiEnvelope<PayrollSettings>>(
        '/admin/payroll/settings/global',
        payload,
      );
      return res.data.data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['payroll-settings'] });
      qc.invalidateQueries({ queryKey: ['payroll-settings-list'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
      qc.invalidateQueries({ queryKey: ['reports'] });
    },
  });
}

export function useUpdateEmployeePayroll(employeeId: number) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (payload: PayrollSettingsPayload) => {
      const res = await api.put<ApiEnvelope<PayrollSettings>>(
        `/admin/payroll/settings/employee/${employeeId}`,
        payload,
      );
      return res.data.data;
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['payroll-settings'] });
      qc.invalidateQueries({ queryKey: ['payroll-settings-list'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
      qc.invalidateQueries({ queryKey: ['reports'] });
    },
  });
}

export function useDeleteEmployeePayroll() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: async (employeeId: number) => {
      await api.delete(`/admin/payroll/settings/employee/${employeeId}`);
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['payroll-settings'] });
      qc.invalidateQueries({ queryKey: ['payroll-settings-list'] });
      qc.invalidateQueries({ queryKey: ['dashboard'] });
      qc.invalidateQueries({ queryKey: ['reports'] });
    },
  });
}
