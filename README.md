# Sales Field Test — APK uji coba untuk salesman

Aplikasi Flutter untuk menguji 3 kebutuhan lapangan — **tracking lokasi, ambil foto, dan perekam suara** — dengan alur consent & izin yang eksplisit (aman untuk review Google Play).

## Alur aplikasi

| # | Layar | Isi |
|---|-------|-----|
| 1 | **Splash** (±3,8 detik) | Logo + animasi mobil box salesman melaju, paket memantul, progress bar. Non-interaktif, pindah otomatis. |
| 2 | **Onboarding carousel** | 4 slide swipe: Catat Kunjungan → Lihat Rute → Upload Foto → Catatan Suara. Maskot salesman bereaksi tiap slide (melambai, jalan, memotret, bicara), progress dots, tombol *Lewati*. |
| 3 | **Consent** | Layar terpisah: daftar data yang dikumpulkan, tombol **Baca Kebijakan Lengkap**, tombol **Saya Setuju** besar, opsi *Tidak Setuju*. Log disimpan: `user_id`, `timestamp`, `policy_version`, `action`. |
| 4 | **Izin satu per satu** | Rationale custom → tombol *Lanjutkan* → **dialog native OS** (tidak di-skin). Urutan: Lokasi → Kamera → Mikrofon. Bisa dilewati; kalau ditolak permanen ada tombol *Buka Pengaturan*. |
| 5 | **Home** (4 tab) | **Lokasi**: check-in toko + tracking rute (jarak, akurasi, deteksi lokasi palsu/mock, buka di Google Maps). **Foto**: kamera belakang, geotag otomatis bila izin lokasi ada. **Suara**: rekam .m4a, level meter real-time, putar & hapus. **Izin & Data**: status izin, log consent, cabut persetujuan, reset flow untuk testing. |

Kalau user melewati izin, izin itu ditanyakan lagi (dengan rationale) saat fiturnya dipakai.

## Cara dapat APK

### Opsi A — GitHub Actions (tanpa install apa pun)
1. Buat repo baru di GitHub, upload seluruh isi folder ini (termasuk folder `.github`).
2. Buka tab **Actions** → workflow **Build APK** berjalan otomatis (±8–12 menit).
3. Setelah hijau, buka run-nya → bagian **Artifacts** → unduh `sales-field-test-apk` → ekstrak → `app-release.apk`.
4. Kirim ke HP, install (izinkan "Install dari sumber tidak dikenal").

### Opsi B — Build di laptop
Butuh Flutter SDK (stable terbaru) + Android Studio/SDK.
```bash
flutter create --platforms=android --org com.salesfield --project-name sales_field_test .
python3 tool/patch_android.py      # tambah permission + minSdk 24
flutter pub get
flutter run                        # langsung ke HP via USB, atau:
flutter build apk --release        # hasil: build/app/outputs/flutter-apk/app-release.apk
```

## Checklist testing
- [ ] Splash → onboarding → consent → izin → home berjalan berurutan, dan saat dibuka ulang langsung ke Home.
- [ ] Tolak izin kamera → buka tab Foto → rationale muncul lagi sebelum dialog native.
- [ ] Tolak 2× → status "Ditolak permanen" → tombol *Buka Pengaturan* berfungsi.
- [ ] Check-in di dalam vs luar ruangan (bandingkan akurasi).
- [ ] Tracking sambil jalan ±200 m → titik & jarak bertambah.
- [ ] Coba aplikasi fake GPS → check-in diberi tanda ⚠️ (mock).
- [ ] Rekam 30 detik → putar ulang → ukuran file wajar (~350 KB).
- [ ] Cabut persetujuan → kembali ke layar consent, log tercatat `revoked`.

## Catatan untuk versi produksi
- **Tracking background** (saat layar mati/app ditutup) belum ada. Itu butuh foreground service + izin `ACCESS_BACKGROUND_LOCATION` dan deklarasi khusus di Play Console — sengaja tidak dimasukkan di versi test.
- **Log consent & data** masih tersimpan di HP saja. Untuk produksi, kirim ke server (endpoint `POST /consents` dengan field yang sama) dan upload foto/audio ke storage.
- **Kebijakan privasi** di `lib/screens/policy_screen.dart` masih contoh — ganti dengan teks resmi yang sudah ditinjau. Naikkan `AppPrefs.policyVersion` tiap ada perubahan agar user diminta setuju ulang.
- **Signing**: APK dari workflow memakai debug key — cukup untuk uji, bukan untuk Play Store.
- **Splash Lottie**: animasi saat ini digambar dengan Flutter (tanpa aset). Kalau mau Lottie, tambahkan paket `lottie`, taruh file di `assets/splash.json`, lalu ganti `CustomPaint(painter: _VanPainter(t))` di `splash_screen.dart` dengan `Lottie.asset('assets/splash.json', controller: _c)`.
- iOS belum dikonfigurasi (perlu key `NSLocationWhenInUseUsageDescription`, `NSCameraUsageDescription`, `NSMicrophoneUsageDescription` di Info.plist).

## Struktur
```
lib/
  main.dart, app_theme.dart
  services/  app_prefs.dart (consent log & storage), app_flow.dart (routing), perms.dart (rationale + izin)
  screens/   splash, onboarding, consent, policy, permission_flow, home
  screens/tabs/  location, photo, voice, settings
tool/patch_android.py
.github/workflows/build-apk.yml
```
