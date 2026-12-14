# Laporan Minggu 14 — Pengujian Aplikasi, Empat Kondisi Uji & Bug Log

| Keterangan | Informasi |
|---|---|
| Nama project | Case iPhone Caca |
| Mahasiswa | Alysha Syafiya Maisaroh — 23.01.55.0001 — Pagi A1 |
| Mata kuliah | Mobile and Web Application Development |
| Fase | Validate — pengujian sebelum rilis publik |
| Repositori | https://github.com/cacaalycha/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT |
| Demo publik | https://case-iphone-caca.web.app/ |

## 1. Tujuan

Membuktikan aplikasi tidak hanya berjalan pada *happy path*, tetapi tetap bisa dipakai saat pengguna salah mengisi, data kosong, atau koneksi/Firestore gagal. Seluruh temuan dicatat di [`BUG_LOG.md`](BUG_LOG.md) dengan prioritas P0/P1/P2, lalu diperbaiki dan dikunci dengan `flutter test`.

## 2. Tabel test case (8 skenario — melebihi minimal 5)

Ekspektasi ditulis **sebelum** pengujian. Kolom "Bukti otomatis" menunjukkan berkas test yang dapat dijalankan ulang.

| ID | Kondisi | Skenario uji | Ekspektasi terukur | Bukti otomatis | Hasil |
|---|---|---|---|---|---|
| TC-01 | Input benar | Login dengan akun pembeli/admin yang terdaftar | Berpindah ke `/beranda` atau `/admin`; nama akun tampil | `test/app_smoke_test.dart`, `test/masuk_page_test.dart` | Lulus |
| TC-02 | Input salah | Login dengan password salah / email tidak valid | Tetap di halaman Masuk; pesan "Email atau password salah" / "Format email belum benar" | `test/validasi_auth_test.dart` (7 kode `FirebaseAuthException`) | Lulus |
| TC-03 | Input kosong | Kirim form Masuk/Daftar dengan kolom wajib kosong | Kirim ditolak; tiap kolom wajib menampilkan pesan merah spesifik | `test/masuk_page_test.dart` — "kasus 4 — kolom kosong menampilkan dua pesan" | Lulus |
| TC-04 | Input benar | Checkout keranjang berisi item + alamat lengkap | Pesanan masuk `orders` dengan status `Menunggu`; stok tiap case berkurang | `test/minggu12_checkout_firestore_test.dart` | Lulus |
| TC-05 | Input salah | Checkout dengan jumlah melebihi stok / stok habis | Transaksi Firestore dibatalkan; tidak ada pesanan tersimpan; pesan stok jelas | `test/provider_test.dart`, transaksi di `firestore_order_repo.dart` | Lulus |
| TC-06 | Data kosong | Buka katalog dengan filter tak cocok, keranjang kosong, dan pesanan belum ada | `EmptyState` dengan pesan berbeda: tidak ada hasil / keranjang kosong / belum ada pesanan | `test/minggu10_widget_test.dart`, `test/widget_test.dart` | Lulus |
| TC-07 | Koneksi gagal | `LayananMemori(simulasiError: true)` pada Daftar Case & Pesanan Saya | `snapshot.hasError` menampilkan "Gagal memuat…" + tombol **Coba Lagi**; tidak crash | `test/minggu10_widget_test.dart`, `test/minggu10_layanan_test.dart` | Lulus |
| TC-08 | Koneksi pulih | Tekan **Coba Lagi** setelah `simulasiError = false` | `ValueKey(_percobaan)` memaksa langganan baru; daftar case tampil kembali | `test/minggu10_widget_test.dart` — "Coba Lagi memulihkan stream saat koneksi pulih" | Lulus |

### Pemetaan empat kuadran wajib

| Kondisi | Test case | Jumlah |
|---|---|---|
| Input benar | TC-01, TC-04 | 2 |
| Input salah | TC-02, TC-05 | 2 |
| Data kosong | TC-03, TC-06 | 2 |
| Koneksi gagal | TC-07, TC-08 | 2 |

## 3. Bukti uji offline

Modul memperbolehkan bukti dari **Chrome DevTools** *atau* **`flutter test`**. Project ini memakai jalur `flutter test` karena determenistik dan tidak bergantung pada jaringan:

- `LayananMemori` memiliki flag `simulasiError`; `_aliran()` melempar `StateError('Simulasi gangguan koneksi Firestore.')` saat stream dibuka.
- Halaman `DaftarCasePage`, `PesananSayaFirestorePage`, `AdminOrdersPage`, dan `ProfilPage` membungkus `StreamBuilder` dengan `ValueKey(_percobaan)`.
- Error state memakai `EmptyState`/`_Pesan` dengan tombol **Coba Lagi**. Menekan tombol menaikkan `_percobaan`, sehingga Flutter membuat ulang `StreamBuilder` dan membuka langganan baru.
- Test verifikasi: `flutter test test/minggu10_widget_test.dart` → 12 test lulus, termasuk skenario error → pulih.

Perintah reproducksi:

```bash
cd D:/dev/caseipcaca
env -u HTTP_PROXY -u HTTPS_PROXY -u http_proxy -u https_proxy \
  NO_PROXY=localhost,127.0.0.1 flutter test test/minggu10_widget_test.dart
```

## 4. Bug Log dan regresi

Ringkasan temuan, prioritas, langkah reproduksi, perbaikan, dan status ada di [`BUG_LOG.md`](BUG_LOG.md). Bug kritis yang diperbaiki pada fase ini:

| ID | Prioritas | Masalah | Perbaikan | Verifikasi |
|---|---|---|---|---|
| BUG-01 | P0 | Checkout pelanggan tidak muncul di admin | `FirestoreOrderRepository` menggantikan `MockOrderRepository` | `minggu12_checkout_firestore_test.dart` |
| BUG-02 | P1 | Admin tidak bisa mengubah status kirim | Rules `adminUbahStatus()` + dropdown status | `minggu12_admin_user_test.dart` |
| BUG-03 | P1 | Error state tanpa tombol pemulihan | `Coba Lagi` + `ValueKey(_percobaan)` | `minggu10_widget_test.dart` |

## 5. Hasil verifikasi akhir

```text
flutter analyze  → No issues found!
flutter test     → 137 test, All tests passed!
flutter build web --release → berhasil
git status       → clean, main sinkron dengan origin/main
```

Jumlah test terus bertambah seiring perbaikan: 44 (contoh modul) → 51 (Minggu 15 contoh) → 127 (sebelum audit ini) → **137** (setelah bug log, Coba Lagi, RBAC, alasan pembatalan, dan KPI).

## 6. Refleksi

Bug paling mengejutkan adalah checkout yang berhasil di pelanggan tetapi tidak tercatat di panel admin karena kedua peran memakai repository berbeda. Kasus ini membuktikan bahwa "test hijau" pada komponen tanpa integrasi antar peran tidak cukup. Kini checkout dan admin membaca koleksi `orders` yang sama, dan perubahan status serta alasan pembatalan diverifikasi oleh test lintas lapisan.

## 7. Dokumen terkait

- [`BUG_LOG.md`](BUG_LOG.md)
- [`LAPORAN_MINGGU_15.md`](LAPORAN_MINGGU_15.md)
- [`../README.md`](../README.md)
