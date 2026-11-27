-- Tambah kolom payday di employees: tanggal pemberian gaji tiap bulan (1-28/29/30/31).
-- Nullable: jika null, owner belum mengatur jadwal gaji pegawai tersebut.
-- Aturan praktis: untuk tanggal 29-31, jika bulan tidak punya tanggal tersebut,
-- pembayaran dianggap di tanggal terakhir bulan tersebut (handle di aplikasi).

ALTER TABLE employees
  ADD COLUMN payday TINYINT NULL AFTER position;
