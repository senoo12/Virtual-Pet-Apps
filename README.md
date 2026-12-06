# Mochi (Flutter)

Aplikasi Android untuk virtual pet pasangan LDR. UI mengikuti desain "LDR Virtual Pet - Mobile Design", API mengikuti `../openapi.yaml`, build dan update otomatis mengikuti `Panduan Build APK Flutter + Auto Update dari GitHub — Mochi.md`.

Klien hanya mengirim aksi. Status pet, koin, XP, dan km perjalanan selalu dihitung server.

## Menjalankan di lokal

```bash
cd app
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

- `10.0.2.2` adalah alamat laptop dari emulator Android. Di HP fisik pakai IP laptop atau URL server.
- Pakai dua email berbeda di dua HP/emulator untuk menguji pasangan.
- Build debug boleh `http://`; build rilis harus `https://`.

## Nilai build (`--dart-define`)

| Nama | Isi |
| --- | --- |
| `API_BASE_URL` | URL backend Go, mis. `https://api.mochi.app` |
| `UPDATE_REPO` | Repo rilis publik `owner/repo` untuk cek update (workflow mengisinya otomatis) |

## Login

Email + password lewat `POST /v1/auth/google` (nama path dipertahankan server). Akun dibuat otomatis saat pertama masuk; password 8-72 karakter. Token disimpan di Keystore Android.

## Rilis dan update otomatis

Ikuti panduan. Ringkasnya:

1. Buat keystore sekali (`keytool -genkey ...`), simpan aman, jangan di-commit.
2. Isi GitHub Secrets: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`, `API_BASE_URL`.
3. Push ke `main` (perubahan di `app/`) → workflow `.github/workflows/release-apk.yml` membuat Release `v<versi>-build.<n>` berisi `mochi.apk` dan `mochi.apk.sha256`.
4. Saat aplikasi dibuka, `lib/update/update_service.dart` membandingkan nomor build dengan `releases/latest` (maksimal sekali per 6 jam) dan menampilkan sheet "Mochi punya update!". Catatan rilis yang diawali `[wajib]` menyembunyikan tombol **Nanti**.

Repo rilis harus publik, karena APK diunduh tanpa token.

## Struktur

```
lib/
  core/      config, model, klien API (auto refresh token), sesi, WebSocket realtime
  art/       gambar hewan dan 40 aksesori (digenerate dari SVG desain)
  screens/   login, pasangkan, pilih hewan, atur perjalanan, beranda, aktivitas,
             lemari, kabar, kirim kabar, mini game, perjalanan, KTP
  update/    cek rilis GitHub dan pemasangan APK (ota_update)
  widgets/   komponen bersama
```

## Catatan

- Ilustrasi hewan/aksesori ada di `lib/art/*_bodies.dart` (hasil generate dari desain). Jangan diedit tangan.
- Id item di server (`topi_kupluk`, `sepatu_kets`, dst.) dipetakan ke gambar di `lib/art/art.dart` (`_itemArt`). Item baru di server yang belum dipetakan tidak tampil gambarnya.
- Notifikasi push (FCM) belum ada, karena `server-side/internal/push` juga baru mencatat log.
