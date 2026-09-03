# PLAN — Sistem Absensi Pegawai

> Dokumen ini memecah PRD menjadi milestone implementasi yang bisa dijalankan berurutan. Setiap phase harus selesai dan teruji sebelum lanjut ke phase berikutnya.

---

## 0. Keputusan Teknis (Hasil Diskusi)

| Aspek             | Pilihan                                                                 |
| ----------------- | ----------------------------------------------------------------------- |
| Frontend          | Flutter (mobile)                                                         |
| Backend           | Express.js                                                              |
| Database          | MySQL / MariaDB                                                         |
| Auth              | JWT stateless (header `Authorization: Bearer <token>`)                  |
| Penyimpanan foto  | Local filesystem server (folder `uploads/` di shared hosting), via URL publik |
| Anti foto palsu   | Native camera plugin di Flutter + validasi EXIF timestamp di server     |
| Verifikasi lokasi | Haversine formula, lat/lng dari `geolocator`, radius dari konfigurasi   |

> Catatan shared hosting: diasumsikan Node.js tersedia. Folder `uploads/` harus dilayani sebagai static (via Express) dan ditulis dengan permission yang sesuai.

---

## 1. Struktur Direktori

```
gcc-absensi/
├── backend/
│   ├── src/
│   │   ├── config/           # db.js, jwt.js, env.js
│   │   ├── middlewares/      # auth.js, role.js, upload.js, error.js
│   │   ├── modules/
│   │   │   ├── auth/
│   │   │   ├── employees/
│   │   │   ├── shifts/
│   │   │   ├── schedules/
│   │   │   ├── checklists/
│   │   │   ├── locations/
│   │   │   ├── attendance/
│   │   │   └── reports/
│   │   ├── utils/            # haversine, validators, response
│   │   ├── db/
│   │   │   ├── migrations/   # file SQL per migrasi
│   │   │   └── seeds/        # admin default, sample data
│   │   ├── app.js
│   │   └── server.js
│   ├── uploads/              # lokasi foto (di-ignore git)
│   ├── .env.example
│   ├── package.json
│   └── README.md
│
└── mobile/                   # Flutter app
    ├── lib/
    │   ├── main.dart
    │   ├── core/             # theme, http client, storage, errors
    │   ├── data/
    │   │   ├── models/
    │   │   ├── repositories/
    │   │   └── sources/      # remote (API), local (secure storage)
    │   ├── features/
    │   │   ├── auth/
    │   │   ├── employee_home/
    │   │   ├── check_in/
    │   │   ├── check_out/
    │   │   ├── history/
    │   │   └── admin/
    │   │       ├── dashboard/
    │   │       ├── employees/
    │   │       ├── shifts/
    │   │       ├── schedules/
    │   │       ├── checklists/
    │   │       └── reports/
    │   └── routes.dart
    └── pubspec.yaml
```

---

## 2. Skema Database (Target Awal)

```sql
users
  id, name, email, password_hash, role (admin|pegawai), created_at, updated_at

employees
  id, user_id (FK→users), employee_code, phone, position, status (aktif|nonaktif), created_at, updated_at

shifts
  id, name, start_time, end_time, late_tolerance_min (int), is_active, created_at, updated_at

schedules
  id, employee_id (FK→employees), date, shift_id (FK→shifts), status (terjadwal|libur|cuti|tidak_masuk), created_at, updated_at

locations                       -- lokasi kantor (bisa lebih dari satu)
  id, name, latitude, longitude, radius_meter, is_active, created_at, updated_at

checklist_items
  id, title, is_active, order_index, created_at, updated_at

attendances
  id, employee_id (FK→employees), schedule_id (FK→schedules, nullable),
  check_in_at, check_in_photo_path, check_in_lat, check_in_lng,
  check_out_at, check_out_photo_path, check_out_lat, check_out_lng,
  overtime_minutes (int, default 0, dihitung saat check-out: max(0, check_out_at - shift.end_time)),
  status (hadir|terlambat|tidak_hadir|belum_checkout),
  created_at, updated_at
  UNIQUE (employee_id, date)    -- satu absensi per pegawai per hari

attendance_checklists
  id, attendance_id (FK→attendances), checklist_item_id (FK→checklist_items), is_checked
```

---

## 3. API Surface (Target)

```
POST   /api/auth/login                  { email, password } -> token
POST   /api/auth/logout
GET    /api/me                          -> user + role

-- Admin
GET    /api/admin/dashboard?date&shift_id&employee_id
GET    /api/admin/employees             ?q&status&page
POST   /api/admin/employees
GET    /api/admin/employees/:id
PUT    /api/admin/employees/:id
DELETE /api/admin/employees/:id

GET    /api/admin/shifts
POST   /api/admin/shifts
PUT    /api/admin/shifts/:id
DELETE /api/admin/shifts/:id

GET    /api/admin/schedules?date&employee_id&shift_id
POST   /api/admin/schedules
PUT    /api/admin/schedules/:id
DELETE /api/admin/schedules/:id
POST   /api/admin/schedules/bulk       -- input banyak jadwal sekaligus

GET    /api/admin/checklists
POST   /api/admin/checklists
PUT    /api/admin/checklists/:id
PATCH  /api/admin/checklists/:id/toggle
DELETE /api/admin/checklists/:id

GET    /api/admin/locations
POST   /api/admin/locations
PUT    /api/admin/locations/:id

GET    /api/admin/reports?from&to&employee_id&shift_id&status
GET    /api/admin/reports/export       ?from&to&format=csv|pdf

-- Pegawai
GET    /api/me/today                    -> jadwal hari ini + status
GET    /api/me/checklists/active        -- checklist yang sedang aktif
POST   /api/me/attendance/check-in      multipart: photo, lat, lng
POST   /api/me/attendance/check-out     multipart: photo, lat, lng, checklistItems[ids]
GET    /api/me/attendance               -- riwayat
GET    /api/me/attendance/:id           -- detail
```

---

## 4. Roadmap Implementasi

### Phase 0 — Fondasi (hari 1–2)

Tujuan: backend & mobile bisa jalan, user dummy bisa login.

- [ ] Init project backend (Express + mysql2 + dotenv + jsonwebtoken + bcrypt + multer + cors + helmet).
- [ ] Setup koneksi MySQL via `mysql2/promise`.
- [ ] Tulis migrasi skema (lihat bagian 2) dan seed admin default (`admin@example.com`).
- [ ] Middleware `auth` (verify JWT) + `requireRole('admin' | 'pegawai')`.
- [ ] Endpoint `POST /auth/login` & `GET /me`.
- [ ] Init Flutter (splash + theme + route by role + secure storage untuk token).
- [ ] Halaman login yang handle 2 role.
- [ ] Verifikasi end-to-end: login admin → token → GET /me OK.

**Done when:** admin dan pegawai dummy bisa login dari Flutter & curl.

---

### Phase 1 — Master Data Admin (hari 3–5)

Tujuan: admin bisa CRUD seluruh data master.

- [ ] CRUD Shift (backend + UI admin Flutter).
- [ ] CRUD Lokasi (isi default: 1 lokasi kantor + radius).
- [ ] CRUD Pegawai (saat create → otomatis buat row `users` + `employees`).
- [ ] CRUD Jadwal:
  - Tambah satu-satu.
  - Bulk insert (per minggu/bulan dari kalender).
  - Filter view by date / employee / shift.
- [ ] CRUD Checklist Items (toggle aktif/nonaktif, ubah order).

**Done when:** admin bisa membuat 1 shift, 1 lokasi, 5 pegawai, dan jadwal 1 minggu penuh via UI mobile.

---

### Phase 2 — Logic Absensi Backend (hari 6–7)

Tujuan: API check-in & check-out siap, divalidasi via Postman/curl.

- [ ] Utility Haversine (radius check).
- [ ] Helper `getActiveSchedule(employeeId, date)`.
- [ ] Endpoint check-in:
  - Wajib ada jadwal hari ini & status `terjadwal`.
  - Validasi radius lokasi.
  - Validasi foto (EXIF timestamp <= sekarang ± 5 menit).
  - Set `status = terlambat` jika `check_in_at > shift.start_time + tolerance`.
  - Tolak duplikat check-in.
- [ ] Endpoint check-out:
  - Wajib sudah check-in.
  - Validasi checklist (semua `is_active` harus dicentang).
  - Validasi radius lokasi.
  - Validasi foto EXIF.
- [ ] Endpoint `GET /me/today` untuk dashboard pegawai.
- [ ] Endpoint `GET /me/attendance` (riwayat dengan filter `from/to`).

**Done when:** skenario happy path check-in → check-out berhasil via curl, skenario invalid ditolak dengan pesan jelas.

---

### Phase 3 — Flutter Absensi Flow (hari 8–10)

Tujuan: pegawai bisa absen dari HP end-to-end.

- [ ] Dashboard pegawai (Shift hari ini, status, tombol Check-in / Check-out).
- [ ] Lokasi service (`geolocator`) + izin lokasi.
- [ ] Camera service (`image_picker` mode kamera + cek EXIF) — **WAJIB** gunakan `ImageSource.camera`, bukan gallery.
- [ ] Check-in screen: ambil lokasi → buka kamera → preview → upload + tampilkan sukses/gagal.
- [ ] Check-out screen: tampilkan checklist → ceklis wajib → lokasi → kamera → upload.
- [ ] Halaman Riwayat Absensi (list + detail + foto + checklist).
- [ ] State management: **Riverpod** (code-generated dengan `riverpod_generator`).

**Done when:** pegawai dummy bisa check-in & check-out dari HP Android dengan foto live dan lokasi terverifikasi.

---

### Phase 4 — Dashboard & Laporan Admin (hari 11–12)

Tujuan: admin punya visibilitas operasional.

- [ ] Dashboard admin: kartu ringkasan (hadir / terlambat / belum hadir / sedang kerja / sudah checkout) + filter.
- [ ] Laporan admin: tabel dengan filter (periode, pegawai, shift, status).
- [ ] Export CSV (dasar) — PDF opsional.
- [ ] Empty state & loading state rapi.

**Done when:** admin bisa jawab pertanyaan "siapa yang belum check-in hari ini" dalam 1 layar.

---

### Phase 5 — Polish & Harden (hari 13–14)

- [ ] Rate limiting (mis. `express-rate-limit`) di endpoint auth & absensi.
- [ ] Validasi ukuran & tipe file upload (max 5 MB, hanya `image/jpeg` & `image/png`).
- [ ] Logging terstruktur (request log + error log).
- [ ] EXIF: server tolak foto tanpa EXIF GPS atau dengan timestamp lampau > 5 menit.
- [ ] Konfirmasi ulang di PR & run-through PRD poin per poin.
- [ ] **Push notification reminder via FCM** (Q7):
  - Prasyarat: user menyediakan Firebase project + `google-services.json` (Android) + service account JSON (backend).
  - Backend: `firebase-admin`, cron job harian pukul 07:30 (contoh) untuk kirim notif ke pegawai yang punya jadwal hari ini tapi belum check-in 30 menit setelah shift start. Lalu ulangi untuk reminder check-out 30 menit sebelum shift end.
  - Flutter: simpan FCM token user saat login → kirim ke endpoint `POST /me/fcm-token`. Handle notif via `firebase_messaging`.
  - Token FCM disimpan di tabel `device_tokens (id, user_id, fcm_token, platform, updated_at)`.

---

## 5. Open Questions (Isi Sebelum Phase X)

Pertanyaan ini perlu jawaban sebelum masuk ke phase terkait. Tulis jawaban di sini begitu diputuskan.

| # | Pertanyaan                                                                                               | Keputusan                                | Diputuskan sebelum |
|---|----------------------------------------------------------------------------------------------------------|------------------------------------------|--------------------|
| 1 | Berapa radius default lokasi kantor (meter)?                                                              | **50 m** ✅                              | Phase 0            |
| 2 | Toleransi keterlambatan default (menit)?                                                                  | **15 menit** ✅                          | Phase 1            |
| 3 | Apakah pegawai boleh check-in lebih awal dari jadwal?                                                    | **Boleh, tetap "hadir"** ✅              | Phase 2            |
| 4 | Apakah boleh check-out melewati `shift.end_time`?                                                        | **Bebas, dicatat `overtime_minutes`** ✅ | Phase 2            |
| 5 | Format export laporan?                                                                                   | **CSV saja** ✅                          | Phase 4            |
| 6 | Apakah admin boleh check-in/check-out atas nama pegawai (manual override)?                                | **Tidak ada override** ✅                 | Phase 4            |
| 7 | Apakah ada notifikasi reminder check-in/out ke pegawai?                                                  | **Ya, push notification via FCM** ✅     | Phase 5            |
| 8 | Berapa ukuran file maks upload foto?                                                                      | **5 MB** ✅                              | Phase 5            |

> Implikasi keputusan:
> - Q4 → tambah kolom `overtime_minutes` di tabel `attendances` (diisi saat check-out jika lewat shift.end_time, 0 jika tidak).
> - Q7 → butuh setup Firebase project + `google-services.json` (Flutter) + service account key (backend). Disimpan di `.env`/Flutter config, bukan di repo.

---

## 6. Definition of Done (Keseluruhan Sistem)

Sistem dianggap "cukup" ketika seluruh skenario PRD (§15 aturan) lulus uji:

1. Login admin & pegawai. **✅ Phase 0/2** — `/api/auth/login` (admin + 1 pegawai seeded), JWT, `GET /me`.
2. Admin CRUD shift, lokasi, pegawai, jadwal, checklist. **✅ Phase 1**
3. Pegawai check-in tanpa internet-friendly handling → gagal jika di luar radius.
   **✅ Phase 2** — Haversine, radius ditolak jika di luar, tapi backend masih memvalidasi radius dari server (radius di-hardcode di `locations` table, diubah via UI admin di Phase 1).
4. Pegawai check-out butuh semua checklist dicentang + lokasi + foto live.
   **✅ Phase 2** — `CHECKLIST_INCOMPLETE` jika ada item aktif yang belum dicentang; radius check; `ImageSource.camera` di Flutter.
5. Riwayat absensi tidak bisa diubah oleh pegawai. **✅ Phase 2** — tidak ada endpoint PATCH/DELETE untuk `/me/attendance/:id`; pegawai hanya bisa `POST check-in` & `POST check-out`.
6. Laporan admin menampilkan data sesuai filter. **✅ Phase 4** — `/admin/reports` (filter date_from/date_to/employee_id/shift_id/status) + export CSV.
7. EXIF foto divalidasi server-side. **✅ Phase 2** — `utils/exif.js` validasi timestamp ±5 menit (timezone-aware), reject tanpa EXIF.
8. Tidak ada foto dari galeri yang lolos (hanya `ImageSource.camera` diizinkan).
   **✅ Phase 3** — `image_picker` di Flutter selalu pakai `ImageSource.camera`.

**Aturan tambahan PRD §15:**
- §15.1 Pegawai hanya dapat check-in sesuai aturan jadwal/shift → **✅ Phase 2** reject jika `s.status != 'terjadwal'` atau tidak ada shift.
- §15.2 Check-in butuh verifikasi lokasi → **✅**.
- §15.3 Check-in butuh foto live → **✅** (ImageSource.camera + EXIF).
- §15.4 Foto dari galeri tidak dapat digunakan → **✅** (tidak ada picker gallery di Flutter).
- §15.5 Pegawai harus sudah check-in sebelum checkout → **✅** (`NOT_CHECKED_IN`).
- §15.6 Checkout butuh verifikasi lokasi → **✅**.
- §15.7 Checkout butuh foto live → **✅**.
- §15.8 Checkout butuh seluruh checklist wajib dicentang → **✅**.
- §15.9 Checklist checkout dikelola admin → **✅** admin-only routes.
- §15.10 Admin bisa tambah/ubah/hapus/aktifkan/nonaktifkan checklist → **✅**.
- §15.11 Pegawai tidak dapat mengubah checklist → **✅**.
- §15.12 Setiap aktivitas absensi menyimpan waktu & lokasi → **✅** (DB schema).
- §15.13 Riwayat absensi tidak dapat diubah oleh pegawai → **✅**.

**Fitur Phase 5 (Polish):**
- Rate limiting `/auth/login` (10/menit) & `/me/attendance/*` (20/menit) — **✅**.
- Upload validasi (5 MB, JPEG/PNG only) — **✅** (di `middlewares/upload.js`).
- Structured logging — **✅** (pino + pino-http).
- EXIF window validation — **✅** (timezone-aware).
- Tabel `device_tokens` + endpoint `/me/fcm-token` — **✅**.
- Push reminder via FCM — **⚠️ siap, butuh setup Firebase project dari user**:
  - Backend: opsional init via `FIREBASE_SERVICE_ACCOUNT_PATH` atau `FIREBASE_SERVICE_ACCOUNT_JSON` env.
  - Cron `*/5 * * * *` (hanya jika FCM enabled) mengirim reminder check-in 30m setelah lewat toleransi & check-out 30m sebelum shift end.
  - Flutter: stub `NotificationService` siap diaktifkan setelah `firebase_core` + `firebase_messaging` deps dan `google-services.json` ditambahkan.
