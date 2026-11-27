# GCC Absensi

Sistem absensi pegawai berbasis lokasi (GPS) dengan foto selfie. Repo ini berisi tiga komponen dalam satu monorepo:

| Folder | Teknologi | Fungsi |
|---|---|---|
| `backend/` | Node.js + Express + MySQL/MariaDB | REST API, autentikasi, absensi, payroll, dll. |
| `web/` | React + TypeScript + Vite | Panel web khusus **role Owner** |
| `mobile/` | Flutter | Aplikasi pegawai/admin (Android/iOS) |

Panduan menjalankan di HP Android secara detail ada di [`RUN_ON_DEVICE.md`](./RUN_ON_DEVICE.md).

---

## 1. Prasyarat

| Tool | Versi minimum | Cek |
|---|---|---|
| Node.js | 18+ | `node -v` |
| npm | 9+ | `npm -v` |
| MySQL / MariaDB | MySQL 8+ / MariaDB 10+ | `mysql --version` |
| Flutter | stable terbaru (Dart sesuai `pubspec.yaml`) | `flutter --version` |
| Android SDK + ADB | (untuk mobile) | `adb --version` |
| Git | — | `git --version` |

---

## 2. Clone repo

```bash
git clone git@github.com:mrzack18/gcc_absensi.git
cd gcc_absensi
```

File `.env` **tidak** ikut di repo. Setiap orang membuat `.env` sendiri dari `.env.example`.

---

## 3. Backend (wajib dijalankan lebih dulu)

```bash
cd backend
cp .env.example .env
```

Edit `backend/.env`, minimal sesuaikan kredensial database dan ganti `JWT_SECRET`:

```env
NODE_ENV=development
PORT=3000

DB_HOST=127.0.0.1
DB_PORT=3306
DB_USER=root
DB_PASSWORD=          # isi password MySQL kamu (kosongkan jika tanpa password)
DB_NAME=gcc_absensi

# WAJIB diganti dengan string acak panjang (min. 32 karakter)
JWT_SECRET=ganti_dengan_string_random_panjang_min_32_karakter
JWT_EXPIRES_IN=7d

UPLOAD_DIR=uploads
MAX_UPLOAD_SIZE_MB=5
ATTENDANCE_PHOTO_RETENTION_DAYS=30

APP_BASE_URL=http://localhost:3000
DEFAULT_LOCATION_RADIUS_M=50
DEFAULT_LATE_TOLERANCE_MIN=15
```

> Notifikasi push (FCM) bersifat **opsional**. Jika `FIREBASE_SERVICE_ACCOUNT_PATH` / `FIREBASE_SERVICE_ACCOUNT_JSON` tidak diisi, fitur notifikasi otomatis nonaktif dan aplikasi tetap berjalan normal untuk development.

Install dependency, buat database + tabel, lalu isi data awal:

```bash
npm install
npm run migrate   # membuat database & tabel (database otomatis dibuat jika belum ada)
npm run seed      # data awal: admin, pegawai contoh, shift contoh
npm run dev       # server jalan di http://localhost:3000
```

Cek server hidup:

```bash
curl http://localhost:3000/health
# {"success":true,"message":"OK","data":{"status":"up"}}
```

> User DB harus punya izin membuat database (`CREATE DATABASE`) saat `npm run migrate` pertama kali. Jika tidak, buat dulu: `mysql -u root -p -e "CREATE DATABASE gcc_absensi CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"`.

### Akun hasil `npm run seed`

| Role | Email | Password |
|---|---|---|
| admin | `admin@example.com` | `password123` |
| pegawai | `pegawai@example.com` | `password123` |

---

## 4. Web — Panel Owner

Panel web **hanya bisa login dengan role `owner`** (role admin/pegawai akan ditolak).

```bash
cd web
cp .env.example .env
```

Isi `web/.env` (tanpa trailing slash dan tanpa `/api`):

```env
VITE_API_URL=http://localhost:3000
```

Install & jalankan:

```bash
npm install
npm run dev      # buka http://localhost:5173
```

### Membuat akun Owner pertama

Seed **belum** membuat akun owner. Buat satu akun owner dengan login sebagai admin lewat API:

```bash
# 1) Login admin, simpan token
TOKEN=$(curl -s -X POST http://localhost:3000/api/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@example.com","password":"password123"}' \
  | node -pe 'JSON.parse(require("fs").readFileSync(0,"utf8")).data.token')

# 2) Buat akun owner
curl -X POST http://localhost:3000/api/admin/owners \
  -H "Authorization: Bearer $TOKEN" \
  -H 'Content-Type: application/json' \
  -d '{"name":"Owner","email":"owner@example.com","password":"password123"}'
```

Login ke web (`http://localhost:5173`) dengan `owner@example.com` / `password123`.

> Alternatif: admin juga bisa membuat owner lewat aplikasi mobile (menu Owner).

Build production:

```bash
npm run build     # hasil di web/dist/
```

---

## 5. Mobile — Flutter

```bash
cd mobile
flutter pub get
```

### Emulator Android

Default sudah mengarah ke `http://10.0.2.2:3000` (alias `localhost` dari emulator):

```bash
flutter run
```

### HP fisik (Android)

HP dan laptop **harus di Wi-Fi yang sama**. Cari IP LAN laptop:

```bash
hostname -I | awk '{print $1}'   # contoh: 192.168.1.18
```

Jalankan dengan `API_BASE_URL` menunjuk ke IP laptop:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.18:3000
```

Aktifkan juga izin **Kamera** dan **Lokasi** di HP saat diminta. Langkah lengkap (USB debugging, JDK, dll.) ada di [`RUN_ON_DEVICE.md`](./RUN_ON_DEVICE.md).

---

## 6. Ringkasan port & URL

| Layanan | URL default |
|---|---|
| Backend API | `http://localhost:3000` |
| Health check | `http://localhost:3000/health` |
| File upload statis | `http://localhost:3000/uploads/...` |
| Web panel | `http://localhost:5173` |
| Mobile (emulator) | `http://10.0.2.2:3000` |

---

## 7. Troubleshooting

- **`Missing required env: ...`** → pastikan `backend/.env` sudah dibuat dari `.env.example` dan variabel wajib terisi (`DB_HOST`, `DB_USER`, `DB_NAME`, `JWT_SECRET`).
- **`ECONNREFUSED 127.0.0.1:3306`** → MySQL/MariaDB belum jalan. Jalankan `sudo systemctl start mariadb` (atau `mysql`).
- **`ER_ACCESS_DENIED_ERROR`** → `DB_USER`/`DB_PASSWORD` di `backend/.env` salah.
- **Web error "Network Error"** → backend belum jalan, atau `VITE_API_URL` salah. Restart `npm run dev` setelah mengubah `.env`.
- **Mobile tidak bisa konek backend** → gunakan IP LAN laptop (bukan `localhost`) dan pastikan HP & laptop satu jaringan. Emulator Android pakai `10.0.2.2`.
- **Login web ditolak** → panel web hanya untuk role `owner`. Buat akun owner seperti pada bagian 4.
- **Port bentrok** → ubah `PORT` di `backend/.env` (dan sesuaikan `VITE_API_URL` / `--dart-define`), atau hentikan proses yang memakai port tersebut.
