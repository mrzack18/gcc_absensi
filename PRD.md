Siap. Dari kebutuhan yang kamu kasih, kita bisa susun **PRD awal Sistem Absensi** dulu tanpa terlalu masuk ke detail teknis yang belum kamu tentukan.

# PRD — Sistem Absensi Pegawai

## 1. Gambaran Umum

Sistem Absensi Pegawai adalah aplikasi untuk mengelola kehadiran pegawai dengan dua metode verifikasi:

1. **Verifikasi lokasi** — memastikan pegawai berada di lokasi yang ditentukan.
2. **Live kamera** — pegawai wajib mengambil foto secara langsung menggunakan kamera, bukan mengambil foto dari galeri.

Sistem memiliki dua role utama:

* **Admin**
* **Pegawai**

Teknologi yang digunakan:

* **Frontend:** Flutter
* **Backend:** Express.js
* **Database:** *(belum ditentukan, bisa ditentukan nanti)*

---

# 2. Role dan Hak Akses

## Admin

Admin memiliki akses untuk:

* Dashboard
* Kelola Pegawai
* Kelola Jadwal
* Kelola Shift
* Kelola Checklist Checkout
* Laporan

## Pegawai

Pegawai memiliki akses untuk:

* Dashboard
* Check-in
* Check-out
* Laporan

---

# 3. Modul Admin

## 3.1 Dashboard

Dashboard admin menampilkan ringkasan kondisi absensi pegawai.

Informasi utama:

* Total pegawai
* Jumlah pegawai hadir
* Jumlah pegawai belum hadir
* Jumlah pegawai terlambat
* Jumlah pegawai sedang bekerja
* Jumlah pegawai sudah checkout
* Ringkasan absensi hari ini
* Statistik kehadiran

Dashboard dapat memiliki filter berdasarkan:

* Tanggal
* Shift
* Pegawai

---

# 4. Kelola Pegawai

Admin dapat melakukan CRUD data pegawai.

### Data Pegawai

Minimal terdiri dari:

* ID Pegawai
* Nama lengkap
* Username/email
* Nomor telepon
* Password
* Jabatan
* Status pegawai
* Shift
* Jadwal kerja

Status pegawai misalnya:

* Aktif
* Nonaktif

Admin dapat:

* Menambahkan pegawai
* Melihat detail pegawai
* Mengubah data pegawai
* Menonaktifkan pegawai
* Menghapus pegawai

---

# 5. Kelola Shift

Admin dapat membuat dan mengatur shift kerja.

Contoh:

| Shift       | Jam Masuk | Jam Pulang |
| ----------- | --------: | ---------: |
| Shift Pagi  |     08:00 |      16:00 |
| Shift Siang |     13:00 |      21:00 |
| Shift Malam |     21:00 |      05:00 |

Data shift:

* Nama shift
* Jam masuk
* Jam pulang
* Toleransi keterlambatan
* Status aktif/nonaktif

Shift kemudian dapat diberikan kepada pegawai melalui pengaturan jadwal.

---

# 6. Kelola Jadwal

Admin dapat menentukan jadwal kerja pegawai.

Contoh:

**Senin, 7 September 2026**

> Zaki — Shift Pagi — 08:00–16:00

Jadwal dapat berisi:

* Pegawai
* Tanggal
* Shift
* Jam masuk
* Jam pulang
* Status jadwal

Status jadwal misalnya:

* Terjadwal
* Libur
* Cuti
* Tidak masuk

Admin dapat:

* Membuat jadwal
* Mengubah jadwal
* Menghapus jadwal
* Melihat jadwal berdasarkan tanggal
* Melihat jadwal berdasarkan pegawai
* Melihat jadwal berdasarkan shift

---

# 7. Konfigurasi Checklist Checkout

Ini merupakan salah satu fitur utama sistem.

Admin dapat menentukan checklist yang **wajib dilakukan pegawai sebelum checkout**.

Contoh konfigurasi:

> Checklist Checkout

* [ ] Komputer sudah dimatikan
* [ ] Meja kerja sudah dirapikan
* [ ] Dokumen sudah disimpan
* [ ] Ruangan sudah dikunci

Admin dapat:

* Menambahkan checklist
* Mengubah checklist
* Menghapus checklist
* Mengaktifkan/nonaktifkan checklist
* Mengatur urutan checklist

Contoh:

**Tambah Checklist**

```text
Nama Checklist:
[ Pastikan komputer sudah dimatikan ]

[ Simpan ]
```

Checklist yang dinonaktifkan tidak akan muncul kepada pegawai.

---

# 8. Proses Check-in Pegawai

Pegawai melakukan check-in melalui aplikasi.

Alur:

```text
Pegawai membuka menu Check-in
        ↓
Sistem mengambil lokasi GPS
        ↓
Validasi lokasi
        ↓
Pegawai membuka kamera
        ↓
Mengambil foto secara langsung
        ↓
Sistem memvalidasi absensi
        ↓
Check-in berhasil
```

## Verifikasi Lokasi

Sistem melakukan pengecekan apakah pegawai berada di lokasi yang diperbolehkan.

Contohnya:

```text
Lokasi kantor
Latitude  : xxx
Longitude : xxx
Radius    : 10 meter
```

Jika pegawai berada di luar radius:

> Anda berada di luar area absensi.

Maka check-in tidak dapat dilakukan.

## Verifikasi Kamera

Pegawai harus mengambil foto menggunakan **kamera secara langsung**.

Foto dari galeri tidak diperbolehkan.

Data yang dapat disimpan:

* Foto absensi
* Waktu
* Lokasi
* Koordinat latitude
* Koordinat longitude

---

# 9. Proses Check-out Pegawai

Check-out memiliki alur yang sedikit berbeda.

```text
Pegawai membuka Check-out
        ↓
Sistem mengecek status check-in
        ↓
Menampilkan checklist checkout
        ↓
Pegawai mencentang seluruh checklist
        ↓
Verifikasi lokasi
        ↓
Verifikasi live kamera
        ↓
Check-out berhasil
```

## Checklist

Semua checklist yang sedang aktif dari konfigurasi admin akan ditampilkan.

Contoh:

```text
Checklist sebelum checkout

☐ Komputer sudah dimatikan
☐ Meja sudah dirapikan
☐ Dokumen sudah disimpan
☐ Ruangan sudah dikunci
```

Tombol:

**Checkout**

baru dapat digunakan apabila seluruh checklist wajib sudah dicentang.

---

# 10. Validasi Check-out

Check-out juga menggunakan dua verifikasi:

### 1. Location Verification

Sistem memastikan pegawai berada di area yang diperbolehkan.

### 2. Live Camera Verification

Pegawai mengambil foto secara langsung melalui kamera.

Sehingga checkout tidak cukup hanya dengan mencentang checklist.

---

# 11. Riwayat Absensi Pegawai

Pegawai dapat melihat riwayat absensinya.

Contoh:

| Tanggal | Check-in | Check-out | Status    |
| ------- | -------: | --------: | --------- |
| 03 Sep  |    07:55 |     16:05 | Hadir     |
| 02 Sep  |    08:15 |     16:10 | Terlambat |
| 01 Sep  |    07:58 |     16:00 | Hadir     |

Detail absensi dapat menampilkan:

* Tanggal
* Jam check-in
* Jam checkout
* Durasi kerja
* Status kehadiran
* Lokasi check-in
* Lokasi checkout
* Foto check-in
* Foto checkout
* Checklist checkout

---

# 12. Laporan Admin

Admin dapat melihat laporan absensi seluruh pegawai.

Filter:

* Periode tanggal
* Pegawai
* Shift
* Status kehadiran

Status dapat berupa:

* Hadir
* Terlambat
* Tidak hadir
* Belum checkout
* Libur
* Cuti

Contoh:

| Pegawai | Tanggal | Masuk | Pulang | Status      |
| ------- | ------- | ----: | -----: | ----------- |
| Andi    | 03 Sep  | 07:55 |  16:02 | Hadir       |
| Budi    | 03 Sep  | 08:17 |  16:10 | Terlambat   |
| Citra   | 03 Sep  |     - |      - | Tidak Hadir |

---

# 13. Dashboard Pegawai

Dashboard pegawai menampilkan informasi pribadi dan status absensi hari ini.

Contoh:

```text
Selamat datang, Zaki

Shift Hari Ini
08:00 - 16:00

Status
Sudah Check-in

Check-in
07:55

Check-out
-

Durasi Kerja
06 Jam 32 Menit
```

Tersedia tombol:

**Check-in**

atau

**Check-out**

sesuai kondisi absensi pegawai.

---

# 14. Struktur Menu

### Admin

```text
Dashboard
│
├── Kelola Pegawai
├── Kelola Jadwal
├── Kelola Shift
├── Checklist Checkout
└── Laporan
```

### Pegawai

```text
Dashboard
│
├── Check-in
├── Check-out
└── Laporan
```

---

# 15. Aturan Utama Sistem

Beberapa business rule penting:

1. Pegawai hanya dapat melakukan check-in sesuai aturan jadwal/shift.
2. Check-in membutuhkan **verifikasi lokasi**.
3. Check-in membutuhkan **foto dari kamera secara langsung**.
4. Foto dari galeri tidak dapat digunakan untuk absensi.
5. Pegawai harus sudah check-in sebelum dapat melakukan checkout.
6. Checkout membutuhkan **verifikasi lokasi**.
7. Checkout membutuhkan **foto live camera**.
8. Checkout membutuhkan seluruh checklist wajib dicentang.
9. Checklist checkout dikelola oleh admin.
10. Admin dapat menambah, mengubah, menghapus, mengaktifkan, dan menonaktifkan checklist.
11. Pegawai tidak dapat mengubah checklist.
12. Setiap aktivitas absensi menyimpan waktu dan lokasi.
13. Riwayat absensi tidak dapat diubah oleh pegawai.

---

## 16. Gambaran Arsitektur

```text
┌─────────────────────┐
│     Flutter App     │
│                     │
│  Admin + Pegawai    │
└──────────┬──────────┘
           │
           │ REST API
           ▼
┌─────────────────────┐
│    Express.js API   │
│                     │
│ Authentication      │
│ Employee Management │
│ Schedule            │
│ Shift               │
│ Attendance          │
│ Checklist           │
│ Reports             │
└──────────┬──────────┘
           │
           ▼
┌─────────────────────┐
│      Database       │
└─────────────────────┘
```

Untuk **versi awal PRD**, menurut saya ini sudah cukup sebagai fondasi. Detail seperti **database, autentikasi, radius lokasi, aturan keterlambatan, apakah pegawai boleh check-in lebih awal, format laporan/export Excel/PDF, serta mekanisme memastikan kamera benar-benar live** bisa kita definisikan di tahap berikutnya supaya PRD-nya tidak terlalu cepat mengunci keputusan teknis.
