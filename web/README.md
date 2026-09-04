# GCC Absensi — Web Panel Owner

Web frontend khusus **role Owner** untuk Sistem Absensi GCC.
Dibangun dengan **React + TypeScript + Vite**, **Shadcn UI**, **Tailwind CSS**,
**Framer Motion**, **TanStack Query**, dan **React Router**.
Datanya diambil langsung dari backend Express (`/api/*`).

## Fitur (menyesuaikan hak akses Owner di backend)

| Halaman | Route | API |
|---|---|---|
| Login (khusus owner) | `/login` | `POST /api/auth/login` |
| Dashboard + filter + rincian pegawai | `/` | `GET /api/admin/dashboard` |
| Laporan + filter + export CSV | `/reports` | `GET /api/admin/reports`, `GET /api/admin/reports/export` |
| Detail laporan (foto, GPS, checklist, laporan kerja) | `/reports/:id` | `GET /api/admin/attendances/:id` |
| Kelola pegawai (CRUD + pencarian + paginasi) | `/employees` | `GET/POST /api/admin/employees`, `PUT/DELETE /api/admin/employees/:id` |
| Checklist checkout (CRUD + toggle) | `/checklists` | `GET/POST /api/admin/checklists`, `PUT/DELETE /api/admin/checklists/:id`, `PATCH .../toggle` |
| Profil + ubah password | `/profile` | `GET /api/auth/me`, `PUT /api/auth/profile`, `PUT /api/auth/password` |

> Catatan: endpoint Shift/Lokasi/Jadwal/Owner khusus `admin`, sehingga panel ini
> **tidak** menampilkannya. Opsi filter shift diturunkan otomatis dari data yang
> dimuat (dashboard/laporan) karena endpoint shift tidak dapat diakses owner.

## Persiapan

1. Pastikan backend berjalan (default `http://localhost:3000`).
2. Salin konfigurasi environment:

```bash
cp .env.example .env
# sesuaikan VITE_API_URL bila backend beda host
```

3. Install & jalankan:

```bash
npm install
npm run dev
```

Buka `http://localhost:5173` lalu login dengan akun **role owner**.

## Build production

```bash
npm run build
npm run preview
```

Hasil build ada di `dist/` — bisa disajikan via nginx/static hosting apa pun.
Pastikan `VITE_API_URL` menunjuk ke URL backend production saat build.

## Struktur singkat

```
src/
├── config/api.ts        # Axios + interceptor token + envelope {success,message,data}
├── types/               # Tipe TS mengikuti skema respons backend
├── hooks/               # TanStack Query per modul (dashboard, reports, employees, ...)
├── context/             # AuthProvider (login khusus owner, bootstrap /auth/me)
├── components/ui/       # Komponen Shadcn UI
├── components/layout/   # Sidebar collapsible + header + layout
├── components/shared/   # StatCard, StatusBadge, Pagination, dialog, dsb.
├── pages/               # Login, Dashboard, Reports, Employees, Checklists, Profile
└── routes/              # React Router + guard + transisi halaman
```
