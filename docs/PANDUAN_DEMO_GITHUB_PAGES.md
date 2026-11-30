# Panduan Demo GitHub Pages — Case iPhone Caca

Dokumen ini menjelaskan cara membuka dan memverifikasi demo web yang di-host di GitHub Pages,
termasuk perubahan terbaru yang membuat demo tidak lagi memakai build lama Minggu 9.

## 1. Link demo

https://cacaalycha.github.io/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT/

Halaman akan menampilkan **Masuk / Daftar Firebase**. Ada dua jalur:

| Jalur | Kapan dipakai | Keterangan |
|---|---|---|
| **Lanjut demo tanpa akun** | Cara tercepat untuk dosen | Masuk ke prototipe UTS dengan data simulasi. Tidak perlu akun Firebase, tidak perlu Firestore, dan tidak terpengaruh Authorized Domains. |
| **Masuk / Daftar dengan email** | Ingin melihat Firebase + Firestore nyata | Memakai akun yang sudah terdaftar di Firebase Authentication. Admin: `adminf@gmail.com`. |

> Tombol **Lanjut demo tanpa akun** sengaja ditambahkan karena dosen belum tentu memiliki akun
> Firebase, dan domain `cacaalycha.github.io` harus diizinkan lebih dulu agar login Firebase
> bisa dipakai dari halaman Pages.

## 2. Cara mengizinkan domain GitHub Pages (untuk login Firebase nyata)

1. Buka Firebase Console → **Authentication** → **Settings** → tab **Authorized domains**.
2. Klik **Add domain**.
3. Isi: `cacaalycha.github.io`
4. Klik **Add**.

Tanpa langkah ini, login dari halaman Pages akan gagal dengan pesan
`auth/unauthorized-domain`. Demo tanpa akun tetap berjalan normal.

## 3. Gunakan Rules terbaru

 Salin seluruh isi `firestore.rules` ke Firebase Console → **Build → Firestore Database → Rules**
 → **Publish**. Ringkasan aturan terbaru:

- `users/{uid}` hanya bisa dibaca oleh pemilik atau admin, ditulis hanya oleh pemilik.
- `cases` boleh dibuat oleh pengguna login; **ubah/hapus hanya admin**
  (`request.auth.token.email == 'adminf@gmail.com'`).
- `orders` hanya bisa dibaca oleh pemilik atau admin; dibuat dengan status `Menunggu`;
  diubah/dihapus hanya oleh pemilik selama status masih `Menunggu`.

Panduan visual lokasi tab Rules ada di [`lokasi-rules-m11.png`](lokasi-rules-m11.png).

## 4. Fitur yang bisa ditunjukkan di demo

### Mode demo tanpa akun
- Beranda, pilih model iPhone, katalog + filter + pencarian.
- Compatibility Checker (case yang cocok dengan layout kamera perangkat).
- Detail case, keranjang, checkout tervalidasi, konfirmasi, dan riwayat pesanan.
- Dashboard admin → Kelola Produk → tambah/ubah/hapus produk.

### Mode Firebase (setelah login)
- Semua fitur di atas.
- Profil tersimpan di `users/{uid}` dengan field `peran` (`admin`/`pembeli`).
- Katalog dibaca langsung dari collection `cases` (bukan data mock).
- Praktikum Minggu 10: Daftar Case, Form Pesanan, Pesanan Saya lewat `StreamBuilder`.
- Praktikum Minggu 11: Ubah/Hapus pesanan, dialog konfirmasi, field audit `diubah_pada`.
- Dashboard admin dapat mengelola produk yang tersimpan permanen di Firestore.
- Halaman **Profil Saya** menampilkan data `users/{uid}` dan jumlah pesanan real-time.
- Dashboard admin menampilkan pesanan Firestore dan dapat mengubah statusnya
  (`Menunggu` → `Diproses` → `Dikirim` → `Selesai`, atau `Dibatalkan`).
- Halaman **Kelola Pesanan** admin: pencarian, filter status, dan ubah status real-time.
- Halaman **Ubah Profil** pelanggan: nama & nomor telepon tersimpan di Firestore.

## 5. Perubahan yang membuat demo menjadi lengkap

| Sebelum | Sesudah |
|---|---|
| GitHub Pages memakai build lama dari `main_uts.dart` (Minggu 9) | Build ulang dari `lib/main.dart` dengan konfigurasi Firebase |
| Katalog & admin memakai data mock yang hilang setelah refresh | Katalog admin dibaca/ditulis dari collection `cases` |
| Akun Firebase tidak bisa login di halaman Pages | Konfigurasi Web disertakan + panduan Authorized Domains |
| Dosen wajib punya akun untuk melihat aplikasi | Tombol "Lanjut demo tanpa akun" tersedia |
| `users.peran` selalu `mahasiswa` | Diisi `admin` atau `pembeli` sesuai `FIREBASE_ADMIN_EMAILS` |
| Rules mengizinkan semua pengguna login mengubah master data | Update/delete `cases` hanya admin; `orders` hanya pemilik/admin |

## 6. Cara deploy ulang setelah mengubah kode

```bash
cd /d D:\dev\caseipcaca
flutter build web --release --dart-define-from-file=firebase-config.demo.json

# Salin isi build/web ke worktree branch gh-pages, lalu:
git add .
git commit -m "deploy: perbarui demo GitHub Pages"
git push origin gh-pages
```

Berkas `firebase-config.demo.json` sengaja di-commit karena konfigurasi Web Firebase
bersifat publik (keamanan ada pada Security Rules, bukan pada API key). Jangan memasukkan
kata sandi akun mana pun ke dalam file tersebut.

## 7. Verifikasi singkat

```bash
flutter analyze   # No issues found!
flutter test      # All tests passed! (122 test)
```

Cek demo: buka link di atas → klik **Lanjut demo tanpa akun** → pastikan Beranda,
Katalog, Keranjang, dan halaman admin bisa dibuka serta form memberi validasi.
