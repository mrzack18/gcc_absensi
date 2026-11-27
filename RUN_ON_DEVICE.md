# Menjalankan GCC Absensi di HP (Android)

Panduan ini menjelaskan cara install dan menjalankan aplikasi Flutter di HP Android yang sudah connected via USB.

---

## 1. Prasyarat

### 1.1 Di laptop (sekali saja)

| Tool | Versi minimum | Cek |
|---|---|---|
| Node.js | 18+ | `node -v` |
| Flutter | 3.x stable | `flutter --version` |
| JDK (dengan `javac`) | 17 atau 21 | `javac -version` |
| Android SDK + ADB | latest | `adb --version` |
| MariaDB / MySQL | 10+ | `mysql --version` |

**JDK wajib punya compiler** — kalau sistem hanya punya JRE (mis. `openjdk-25-jre` di Kali), install JDK:

```bash
# Coba via apt (kalau repo punya)
sudo apt-get install -y default-jdk-headless

# Atau download Temurin JDK 21 portable (~190 MB) ke ~/jdk:
mkdir -p ~/jdk && cd /tmp
curl -sL -o jdk21.tar.gz \
  "https://github.com/adoptium/temurin21-binaries/releases/download/jdk-21.0.5%2B11/OpenJDK21U-jdk_x64_linux_hotspot_21.0.5_11.tar.gz"
tar -xzf jdk21.tar.gz -C ~/jdk --strip-components=1
echo 'export JAVA_HOME=$HOME/jdk' >> ~/.zshrc
echo 'export PATH=$JAVA_HOME/bin:$PATH' >> ~/.zshrc
source ~/.zshrc
javac -version   # verifikasi
```

### 1.2 Di HP Android (sekali saja)

1. **Aktifkan Developer Options**: Settings → About phone → tap "Build number" 7×.
2. **Aktifkan USB debugging**: Settings → System → Developer options → USB debugging = ON.
3. Sambungkan HP ke laptop via kabel USB.
4. Di HP, akan muncul popup **"Allow USB debugging?"** → centang "Always allow" → **Allow**.
5. Pilih mode koneksi USB ke **"File Transfer (MTP)"** (bukan "Charging only").

Verifikasi dari laptop:
```bash
flutter devices
# Harus muncul device HP-mu, misal:
#   Pixel 6a (mobile) • 19301FDEE003AS • android-arm64 • Android 17 (API 37)
```

Kalau muncul `unauthorized`, cabut & pasang ulang kabel, lalu klik "Allow" di HP.

---

## 2. Setup backend (per laptop restart)

Backend harus jalan dan bisa diakses dari HP via IP laptop.

### 2.1 Pastikan DB sudah jalan
```bash
sudo systemctl status mariadb   # atau mysql
# Jika belum running: sudo systemctl start mariadb
```

### 2.2 Jalankan migrasi + seed (sekali)
```bash
cd /home/zky/GCC/system/gcc-absensi/backend
node src/db/migrate.js   # skip kalau sudah pernah
node src/db/seed.js      # skip kalau sudah pernah
```

### 2.3 Cek IP laptop
HP harus akses backend via IP, bukan localhost. Cari IP lokal:
```bash
hostname -I | awk '{print $1}'
# mis: 192.168.1.18
```

HP & laptop **wajib di Wi-Fi yang sama** agar bisa saling konek.

### 2.4 Jalankan backend
```bash
cd /home/zky/GCC/system/gcc-absensi/backend
node src/server.js
# atau mode watch (auto-restart saat file berubah):
node --watch src/server.js
```

Backend jalan di port 3000. Test dari laptop:
```bash
curl http://localhost:3000/health
# {"success":true,"message":"OK","data":{"status":"up"}}
```

Test dari HP (via browser HP atau terminal):
```
http://192.168.1.18:3000/health
```
Kalau tidak bisa diakses dari HP, cek firewall:
```bash
sudo iptables -L INPUT -n | grep 3000
# Jika kosong, allow:
sudo iptables -I INPUT -p tcp --dport 3000 -j ACCEPT
```

---

## 3. Setup Flutter (per clone / pindah laptop)

```bash
cd /home/zky/GCC/system/gcc-absensi/mobile
flutter pub get
```

---

## 4. Menjalankan di HP

```bash
cd /home/zky/GCC/system/gcc-absensi/mobile
flutter run -d 19301FDEE003AS --dart-define=API_BASE_URL=http://192.168.1.18:3000
```

Ganti `192.168.1.18` dengan IP laptop-mu. Ganti `19301FDEE003AS` dengan device ID dari `flutter devices`.

Build pertama butuh **3–5 menit** (download Gradle, deps Android). Build berikutnya cepat.

Saat running:
- Tekan **`r`** di terminal → hot reload (kode Dart update, state tetap)
- Tekan **`R`** → hot restart (reset state)
- Tekan **`q`** → quit

---

## 5. Login & smoke test

Akun default (dari seed):
| Role | Email | Password |
|---|---|---|
| Admin | `admin@example.com` | `password123` |
| Pegawai | `pegawai@example.com` | `password123` |

Skenario test end-to-end:

1. **Login admin** → buka "Kelola Lokasi" → tambah/edit lokasi kantor (koordinat seputaran HP-mu saat ini, radius 50m).
2. **Login pegawai** → klik **Check-in** → izinkan kamera + lokasi → ambil foto → submit. Kalau radius di luar, akan ditolak.
3. **Check-out** → centang semua checklist → ambil foto → submit.
4. **Login admin** → buka "Laporan" → export CSV → buka di Excel.

---

## 6. Aktifkan Push Notification (opsional, butuh Firebase project)

Push reminder belum aktif secara default. Untuk mengaktifkan:

1. Buka https://console.firebase.google.com/ → buat project baru.
2. Tambah Android app dengan package `com.gcc.gcc_absensi` (lihat `mobile/android/app/build.gradle.kts` untuk applicationId).
3. Download `google-services.json` → taruh di `mobile/android/app/`.
4. (Opsional) iOS: tambah iOS app, download `GoogleService-Info.plist` ke `mobile/ios/Runner/`.
5. Di Firebase Console → Project settings → Service accounts → Generate new private key → download JSON.
6. Taruh JSON itu di laptop (mis. `~/keys/gcc-absensi-firebase.json`).
7. Set env var sebelum jalankan backend:
   ```bash
   export FIREBASE_SERVICE_ACCOUNT_PATH=~/keys/gcc-absensi-firebase.json
   node src/server.js
   # Log harus menunjukkan "FCM initialized" bukan "FCM disabled"
   ```
8. Di `mobile/pubspec.yaml`, tambah:
   ```yaml
   firebase_core: ^3.6.0
   firebase_messaging: ^15.1.3
   ```
9. Implementasikan `init()` dan `getToken()` di `mobile/lib/core/services/notification_service.dart` (TODO sudah ditandai dengan instruksi).
10. `flutter pub get && flutter run ...`

---

## 7. Troubleshooting

### `flutter doctor` ada tanda silang merah
```bash
flutter doctor -v
# Ikuti instruksi per-bagian (Android toolchain, Android Studio, dsb.)
```

### Build Android gagal: `JAVA_COMPILER` not provided
OpenJDK-JRE saja tidak cukup. Install JDK penuh (lihat §1.1).

### Build Android gagal: `Could not find google-services.json`
FCM belum di-setup. Solusi cepat: hapus blok `apply plugin: 'com.google.gms.google-services'` di `android/app/build.gradle.kts` (sementara), atau jalankan §6 untuk setup Firebase.

### HP tidak muncul di `flutter devices`
1. Cabut & pasang ulang kabel USB.
2. Pastikan USB debugging = ON (centang juga "Disable adb authorization timeout").
3. `adb kill-server && adb start-server && adb devices`

### HP muncul tapi `unauthorized`
Klik "Allow" di popup HP. Kalau tidak muncul popup:
```bash
adb kill-server
adb start-server
# cabut & pasang ulang kabel
```

### Aplikasi crash: `Connection refused` / `Failed host lookup`
- Backend di laptop tidak jalan → start ulang (§2.4).
- IP laptop salah → cek `hostname -I`.
- HP & laptop beda Wi-Fi → samakan.
- Firewall laptop block port 3000 (§2.4 akhir).

### Aplikasi crash: `Cleartext HTTP traffic not permitted`
Sudah di-handle di `android:usesCleartextTraffic="true"` di AndroidManifest. Kalau masih muncul, restart app.

### Lokasi tidak akurat di emulator / HP pertama kali
Tunggu 10–30 detik setelah buka check-in page, biarkan GPS lock. Akurasi rendah (±>50m) akan ditolak.

### EXIF: `Timestamp foto terlalu lama`
Foto dari galeri HP biasanya tidak punya EXIF timestamp valid → akan ditolak. Ambil foto langsung dari kamera dalam app.

### Backend: `EADDRINUSE :::3000`
Port sudah dipakai (mungkin backend lama masih jalan):
```bash
pkill -f "src/server.js"
node src/server.js
```

---

## 8. Ringkasan satu-baris

```bash
# Terminal 1 (backend)
cd /home/zky/GCC/system/gcc-absensi/backend && node src/server.js

# Terminal 2 (Flutter)
cd /home/zky/GCC/system/gcc-absensi/mobile && \
  flutter run -d 19301FDEE003AS --dart-define=API_BASE_URL=http://192.168.1.18:3000
```

Ganti `192.168.1.18` dengan IP laptop, `19301FDEE003AS` dengan device ID dari `flutter devices`.
