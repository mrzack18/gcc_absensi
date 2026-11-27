-- Payroll configuration: global default + employee override.
-- Resolver: periksa row employee -> fallback ke global -> fallback ke constants hardcoded.

CREATE TABLE IF NOT EXISTS payroll_settings (
  id INT AUTO_INCREMENT PRIMARY KEY,
  scope ENUM('global','employee') NOT NULL DEFAULT 'global',
  employee_id INT NULL,
  monthly_salary DECIMAL(12, 2) NOT NULL DEFAULT 1200000.00,
  work_days_per_week TINYINT NOT NULL DEFAULT 5,
  work_hours_per_day DECIMAL(4, 2) NOT NULL DEFAULT 6.00,
  break_minutes INT NOT NULL DEFAULT 60,
  weeks_per_month TINYINT NOT NULL DEFAULT 4,
  hourly_rate DECIMAL(12, 2) NOT NULL DEFAULT 10000.00,
  is_active TINYINT(1) NOT NULL DEFAULT 1,
  notes VARCHAR(255) NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_payroll_employee FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE,
  UNIQUE KEY uq_payroll_scope_employee (scope, employee_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Seed default global row jika belum ada.
INSERT INTO payroll_settings
  (scope, employee_id, monthly_salary, work_days_per_week, work_hours_per_day,
   break_minutes, weeks_per_month, hourly_rate, is_active, notes)
SELECT 'global', NULL, 1200000.00, 5, 6.00, 60, 4, 10000.00, 1,
       'Default global: 5 hari/minggu, 6 jam/hari, gaji Rp1.200.000.'
WHERE NOT EXISTS (
  SELECT 1 FROM payroll_settings WHERE scope = 'global' AND employee_id IS NULL
);

-- Catatan: nilai per-menit dan per-detik dihitung di aplikasi (hourly_rate / 60 dan / 3600)
-- sehingga tidak perlu kolom tambahan. Total menit kerja normal/bulan mengikuti konfigurasi
-- (work_days_per_week * weeks_per_month * (work_hours_per_day * 60 - break_minutes)).
