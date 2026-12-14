# Panduan Deploy ke Firebase Hosting — Case iPhone Caca

Dokumen ini menyiapkan aplikasi web agar bisa dibuka lewat URL Firebase:

```text
https://case-iphone-caca.web.app/
```

**Status:** sudah di-deploy dan aktif (HTTP 200) pada 30 November 2026.
Kedua domain bawaan `case-iphone-caca.web.app` dan `case-iphone-caca.firebaseapp.com`
sudah bisa dibuka. Konfigurasi deployment ada di `firebase.json` dan `.firebaserc`.

## 1. Yang sudah disiapkan

- `firebase.json` → folder `build/web` sebagai `public`, dengan rewrite ke `index.html`
  (wajib untuk Flutter Web + GoRouter).
- `.firebaserc` → project default `case-iphone-caca`.
- Build web release sudah bisa dibuat dengan konfigurasi Firebase demo.

## 2. Langkah deploy (di komputer Anda)

Buka CMD / terminal, lalu jalankan:

```bash
cd /d D:\dev\caseipcaca
firebase login
```

Browser akan terbuka untuk login dengan akun Google yang memiliki akses ke project Firebase
`case-iphone-caca`. Setelah berhasil, lanjut:

```bash
cd /d D:\dev\caseipcaca
flutter build web --release --dart-define-from-file=firebase-config.demo.json
firebase use case-iphone-caca
firebase deploy --only hosting,firestore:rules
```

Di akhir proses, Firebase CLI akan mencetak:

```text
Hosting URL: https://case-iphone-caca.web.app
```

Itu URL yang bisa dikirim ke dosen.

## 3. Jika CLI belum terpasang

```bash
npm install -g firebase-tools
```

## 4. Setelah deploy

Tambahkan domain Hosting ke **Firebase Console → Authentication → Settings →
Authorized domains**, agar tombol Masuk/Daftar Firebase bisa dipakai:

- `case-iphone-caca.web.app`
- `case-iphone-caca.firebaseapp.com`

Tanpa langkah ini, demo tetap bisa dibuka dan tombol **Lanjut demo tanpa akun** tetap
berfungsi, tetapi login Firebase akan ditolak dengan `auth/unauthorized-domain`.

## 5. rules Firestore

Rules terbaru sudah dipublish ke project `case-iphone-caca` lewat:

```bash
firebase deploy --only firestore:rules
```

Konfigurasi `firestore.rules` ada di `firebase.json`. Rules terbaru mengenali admin
dari `users/{uid}.peran == 'admin'` (atau email bootstrap `adminf@gmail.com`) dan
mengizinkan admin mengubah `status`, `diubah_pada`, dan `alasan_pembatalan` pada
`orders`. Pengguna dilarang menaikkan perannya sendiri. Jika Anda mengubah file
`firestore.rules`, jalankan ulang perintah di atas — rules lama yang masih terpasang
membuat tombol ubah status ditolak dengan `permission-denied`.

## 6. Peran yang aktif di aplikasi

| Peran | Email | Kemampuan |
|---|---|---|
| Admin | `adminf@gmail.com` | Dashboard, kelola produk, lihat semua pesanan, ubah status pesanan |
| Pelanggan | akun lain, mis. `vanya@gmail.com` | Beranda, katalog, keranjang, checkout, profil, pesanan sendiri |

Nilai awal admin diambil dari `FIREBASE_ADMIN_EMAILS` di config, lalu aplikasi membaca
`users/{uid}.peran` setelah login. Admin tambahan dapat ditetapkan lewat Firebase
Console dengan mengubah field `peran` menjadi `admin`. Halaman profil menampilkan label
**ADMIN** atau **PELANGGAN**.
