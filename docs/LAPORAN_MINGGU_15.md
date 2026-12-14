# Laporan Minggu 15 — Multi-Role, Dashboard Bisnis, Deploy & Dokumentasi

| Keterangan | Informasi |
|---|---|
| Nama project | Case iPhone Caca |
| Mahasiswa | Alysha Syafiya Maisaroh — 23.01.55.0001 — Pagi A1 |
| Fase | Siap rilis publik / persiapan UAS Minggu 16 |
| URL Firebase Hosting | **https://case-iphone-caca.web.app/** |
| Demo GitHub Pages | https://cacaalycha.github.io/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT/ |
| Repositori | https://github.com/cacaalycha/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT |

## 1. Tujuan

Menuntaskan aplikasi menjadi produk publik dua peran: **Pembeli** dapat memilih case, checkout, dan memantau status; **Admin** dapat mengelola katalog, memproses pesanan, melihat KPI bisnis, dan membatalkan pesanan dengan alasan. Semua peran dijaga oleh RBAC tiga lapis dan di-deploy ke `*.web.app`.

## 2. Arsitektur multi-role (RBAC 3 lapis)

| Lapis | Implementasi | Berkas | Fungsi |
|---|---|---|---|
| 1. UI / routing | `StatefulShellRoute` terpisah; `redirect` menolak admin masuk shell pembeli dan sebaliknya | `lib/router/app_router.dart`, `lib/widgets/layouts/app_shell.dart` | Menyembunyikan menu yang tidak sesuai peran |
| 2. Layanan / klien | `AuthProvider.isAdmin`, `terapkanPeranDariFirestore()`, validasi status & alasan | `lib/providers/auth_provider.dart`, `lib/services/layanan_firestore.dart`, `lib/services/layanan_memori.dart` | Peran `users/{uid}.peran` dibaca setelah login; validasi jalan sebelum menulis |
| 3. Server / Firestore Rules | `adalahAdmin()` membaca `users/{uid}.peran`; user dilarang menaikkan peran sendiri | `firestore.rules` | Pengaman terakhir bila API dipanggil langsung |

### Penetapan admin

- Admin bawaan: `adminf@gmail.com` / `13-05-2005` (juga tercantum sebagai email bootstrap di Rules).
- Admin tambahan: buka **Firestore Console → `users/{uid}` → ubah field `peran` menjadi `admin`**. Setelah akun login ulang, `AuthProvider` membaca peran tersebut dan router langsung membuka `/admin`.
- User biasa **tidak bisa** menaikkan perannya lewat aplikasi: Rules membandingkan `peran` lama dan baru pada setiap update.

Pengujian: `test/minggu15_rbac_test.dart` (2 test).

## 3. Proses bisnis end-to-end

```text
Pembeli: pilih model → katalog → keranjang → checkout
        → orders/{id} status "Menunggu" + stok berkurang (1 transaksi)
Admin:   Kelola Pesanan → cari/filter → ubah status
        → Diproses → Dikirim → Selesai
        → atau Dibatalkan + alasan wajib ≥5 karakter
Pembeli: Pesanan Saya (stream real-time) → lihat status & alasan pembatalan
```

Perubahan status langsung terbaca di kedua peran karena admin dan pembeli memakai koleksi `orders` yang sama. `FirestoreOrderRepository.createOrder()` memakai transaksi: cek stok → tulis pesanan → `FieldValue.increment(-qty)`; bila stok kurang, seluruh operasi dibatalkan.

## 4. Dashboard bisnis

Fungsi murni `hitungMetrikBisnis()` ada di `lib/utils/metrik_bisnis.dart` agar mudah di-unit-test, mengikuti anjuran modul.

| KPI | Rumus / sumber | Tampilan |
|---|---|---|
| Total pesanan | Jumlah dokumen `orders` dari `streamSemuaPesanan()` | Subtitle "Ringkasan bisnis" |
| Perlu keputusan | Jumlah pesanan berstatus `Menunggu` | Kartu "Perlu keputusan" |
| Tingkat selesai | `Selesai / total pesanan × 100` | Kartu "Tingkat selesai" |
| Total omzet | `Σ total_harga` untuk status selain `Dibatalkan` | Kartu "Total omzet" |
| Pesanan dibatalkan | Jumlah status `Dibatalkan` | Kartu "Dibatalkan" |
| Produk terlaris | Group `nama_case`, urutkan jumlah unit terbanyak, ambil 3 | Daftar "Produk terlaris" |
| Kesehatan stok | Total produk, total stok, stok menipis, stok habis | Kartu stok di bagian atas dashboard |

Pengujian: `test/minggu15_metrik_bisnis_test.dart` (3 test) dan `test/minggu15_dashboard_kpi_test.dart` (widget test).

## 5. Deploy publik

Konfigurasi: `firebase.json` (public `build/web`, rewrite `** → /index.html`, header no-cache untuk JS/JSON) dan `.firebaserc` (project `case-iphone-caca`).

```bash
cd D:/dev/caseipcaca
flutter analyze
flutter test
flutter build web --release --dart-define-from-file=firebase-config.demo.json
firebase deploy --only hosting,firestore:rules
```

Hasil verifikasi:

| Pemeriksaan | Hasil |
|---|---|
| `https://case-iphone-caca.web.app/` | HTTP 200 |
| `https://cacaalycha.github.io/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT/` | HTTP 200 |
| SPA rewrite | Ada — refresh halaman tidak 404 |
| Bundle hosting terbaru | Mengandung `Favorit`, `Kelola Pesanan`, `Dikirim` |
| Rules | `firestore.rules` dipublish; versi lokal memakai `adalahAdmin()` berbasis `peran` |

Panduan lengkap: [`PANDUAN_FIREBASE_HOSTING.md`](PANDUAN_FIREBASE_HOSTING.md) dan [`PANDUAN_DEMO_GITHUB_PAGES.md`](PANDUAN_DEMO_GITHUB_PAGES.md).

## 6. Dokumentasi

README utama berisi identitas, link publik, masalah & fitur per peran, arsitektur/keamanan, cara menjalankan, deploy, dan panduan pakai: [`../README.md`](../README.md).

| Dokumen | Isi |
|---|---|
| [`LAPORAN_MINGGU_14.md`](LAPORAN_MINGGU_14.md) | 8 test case empat kondisi + bukti offline |
| [`BUG_LOG.md`](BUG_LOG.md) | Bug P0/P1/P2, repro, perbaikan, regresi |
| [`RINGKASAN_PERKEMBANGAN.md`](RINGKASAN_PERKEMBANGAN.md) | Ringkasan seluruh tahapan |
| [`PANDUAN_FIREBASE_HOSTING.md`](PANDUAN_FIREBASE_HOSTING.md) | Deploy dan verifikasi URL publik |

## 7. Verifikasi akhir

```text
flutter analyze → No issues found!
flutter test    → 137 test, All tests passed!
flutter build web --release → berhasil
git status      → clean, main sinkron dengan origin/main
```

Jumlah commit bertahap lebih dari dua dan seluruhnya sudah ter-push. Tidak ada bug P0/P1 tersisa pada [`BUG_LOG.md`](BUG_LOG.md).

## 8. Checklist pengumpulan Minggu 15

- [x] Multi-role Pembeli & Admin berjalan end-to-end
- [x] Peran Firestore + Rules RBAC published (anti *self-escalation*)
- [x] Alur persetujuan/status pesanan + alasan pembatalan ≥5 karakter
- [x] Dashboard bisnis aktif dari data Firestore nyata
- [x] Link Firebase Hosting `*.web.app` aktif dan teruji
- [x] README + laporan + panduan lengkap
- [x] 137 test lulus, analyzer bersih, ≥2 commit ter-push
