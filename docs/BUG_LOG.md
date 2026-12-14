# Bug Log — Case iPhone Caca

Prioritas mengikuti modul Minggu 14:

- **P0 — Kritis:** alur utama tidak bisa dipakai / data hilang. Harus selesai sebelum rilis.
- **P1 — Tinggi:** fungsi penting gagal pada kondisi nyata, tetapi masih ada jalan tengah.
- **P2 — Sedang:** gangguan tampilan/ dokumentasi / kasus tepi yang tidak menghalangi demo.

Semua bug di bawah sudah diperbaiki dan dikunci dengan test otomatis. Langkah reproduksi sengaja ditulis agar dapat diulang orang lain.

| ID | Prioritas | Berkas / area | Langkah reproduksi | Dampak | Perbaikan | Verifikasi | Status |
|---|---|---|---|---|---|---|---|
| BUG-01 | **P0** | `lib/firebase_katalog_app.dart`, `firestore_order_repo.dart` | Login sebagai Vanya → checkout produk → buka halaman Kelola Pesanan admin | Pesanan tidak muncul: pelanggan menulis ke `MockOrderRepository`, admin membaca Firestore | `FirestoreOrderRepository` dipakai di mode Firebase; checkout menulis `orders` + mengurangi stok dalam satu transaksi | `test/minggu12_checkout_firestore_test.dart` | Selesai |
| BUG-02 | **P1** | `firestore.rules`, `admin_orders_page.dart` | Admin buka pesanan → ubah dropdown `Menunggu` menjadi `Dikirim` | Update ditolak `permission-denied`; rules lama hanya mengizinkan pemilik saat status Menunggu | Fungsi `adminUbahStatus()` di Rules; dropdown status di admin; dukungan `alasan_pembatalan` | `test/minggu12_admin_user_test.dart`, `test/minggu15_pembatalan_test.dart` | Selesai |
| BUG-03 | **P1** | `daftar_case_page.dart`, `pesanan_saya_page.dart`, `admin_orders_page.dart`, `profil_page.dart` | Aktifkan `LayananMemori(simulasiError: true)` → buka halaman Firestore | `snapshot.hasError` menampilkan pesan, tetapi pengguna tidak punya cara memulihkan tanpa refresh manual | Tombol **Coba Lagi** + `ValueKey(_percobaan)` pada `StreamBuilder` agar langganan dibuka ulang | `test/minggu10_widget_test.dart` — error → pulih | Selesai |
| BUG-04 | **P1** | `layanan_firestore.dart`, `layanan_memori.dart`, `admin_orders_page.dart` | Admin memilih status `Dibatalkan` pada sebuah pesanan | Pesanan berubah tanpa alasan; pelanggan bingung dan mengulang checkout | Dialog wajib alasan ≥5 karakter; kolom `alasan_pembatalan` tersimpan di `orders` dan tampil di Pesanan Saya | `test/minggu15_pembatalan_test.dart`, `test/minggu12_admin_user_test.dart` | Selesai |
| BUG-05 | **P1** | `peran_firebase.dart`, `layanan_firestore.dart`, `auth_provider.dart`, `firestore.rules` | Tetapkan `users/{uid}.peran = 'admin'` lewat Console untuk email di luar allowlist | Aplikasi tetap menganggap akun sebagai pembeli; peran di Firestore tidak dipakai klien | Peran Firestore dibaca setelah login dan menggantikan bootstrap email; Rules mengenali `peran == 'admin'`; user dilarang menaikkan peran sendiri | `test/minggu15_rbac_test.dart` | Selesai |
| BUG-06 | **P2** | `firebase.json`, `docs/PANDUAN_DEMO_GITHUB_PAGES.md` | Buka demo setelah deploy ulang tanpa hard refresh | Browser menyajikan bundle JS lama, subtitle dan fitur baru tidak tampil | Header `Cache-Control: no-cache, max-age=0, must-revalidate` untuk `*.js` dan `*.json`; build ulang sebelum deploy | Bundle hosting mengandung `Favorit`, `Kelola Pesanan`, `Dikirim` | Selesai |
| BUG-07 | **P2** | `masuk_page.dart`, `app_shell.dart`, `admin_dashboard_page.dart` | Buka web publik dan lihat subtitle/menu | Masih terlihat label praktikum ("Firebase Authentication (Minggu 9)", "Praktikum Minggu 10") yang tidak diinginkan dosen | Label dihapus; subtitle diubah menjadi `Case iPhone Caca · Toko case iPhone pilihan Anda`; pintasan praktikum dihapus | Pencarian string pada `build/web/main.dart.js` = 0 | Selesai |
| BUG-08 | **P2** | `admin_dashboard_page.dart`, `utils/metrik_bisnis.dart` | Buka Dashboard Admin mode Firebase | KPI hanya stok; omzet, pesanan Menunggu, dan produk terlaris tidak terlihat | `hitungMetrikBisnis()` di utils + kartu KPI dan ranking dari `streamSemuaPesanan()` | `test/minggu15_metrik_bisnis_test.dart`, `test/minggu15_dashboard_kpi_test.dart` | Selesai |

## Catatan regresi

Setelah perbaikan di atas, seluruh suite dijalankan ulang:

```text
flutter analyze → No issues found!
flutter test    → 137 test, All tests passed!
```

Tidak ada bug P0/P1 yang tersisa. Potensi gangguan P2 saat demo langsung adalah cache browser; gunakan hard refresh (Ctrl+Shift+R) bila diperlukan.
