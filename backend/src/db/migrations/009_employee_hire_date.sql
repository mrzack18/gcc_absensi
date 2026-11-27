-- Tambah kolom hire_date untuk tanggal mulai kerja pegawai.
-- Nullable: jika null, sistem akan fallback menggunakan tanggal attendance pertama.

ALTER TABLE employees
  ADD COLUMN hire_date DATE NULL AFTER payday;
