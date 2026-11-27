-- Tambah kolom overtime_multiplier ke payroll_settings.
-- Default 1.5x mengikuti standar perhitungan lembur Indonesia (UU Cipta Kerja).
-- Admin bisa override per pegawai via row scope='employee'.

ALTER TABLE payroll_settings
  ADD COLUMN overtime_multiplier DECIMAL(4, 2) NOT NULL DEFAULT 1.50
    AFTER hourly_rate;
