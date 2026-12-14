# Ringkasan Tahapan & Perbaikan — Case iPhone Caca

Dokumen ini merangkum seluruh tahapan pengerjaan dan perbaikan yang sudah masuk ke repository
`cacaalycha/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT`. Disusun untuk memudahkan dosen
menelusuri progres lewat riwayat commit, bukan hanya melihat hasil akhir.

**Identitas**

| Keterangan | Isi |
|---|---|
| Nama | Alysha Syafiya Maisaroh |
| NIM | 23.01.55.0001 |
| Kelas | Pagi A1 |
| Judul aplikasi | Case iPhone Caca |
| Repository | https://github.com/cacaalycha/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT |
| Demo web | https://cacaalycha.github.io/UTS-MOBILE-AND-WEB-APPLICATION-DEVELOPMENT/ |
| Total commit | 35 (periode 2 Nov – 23 Nov 2026) |
| Commit terakhir | `c5d6320` |

---

## 1. Tahapan Pengerjaan

### Tahap 1 — Inisialisasi & fondasi project
**Commit:** `023275f` → `c052f9b`

- Menyiapkan project Flutter multi-platform (Android, iOS, Web, Windows, Linux, macOS).
- Membuat model domain: iPhone, case, pengguna, dan pesanan beserta mock data.
- Membuat abstraksi repository + implementasi mock, serta Provider untuk auth, produk,
  keranjang, dan pesanan.
- Membangun komponen UI reusable, app shell, tema, dan navigation shell.
- Mengimplementasikan halaman:
  - Login & register dengan validasi form.
  - Beranda, pilih model iPhone, katalog, detail case, dan Compatibility Checker.
  - Keranjang, checkout, konfirmasi, dan riwayat pesanan.
  - Dashboard admin & manajemen produk.
- Merangkai rute dengan `go_router` dan role guard (pembeli vs admin).

### Tahap 2 — Pengujian & kelengkapan UTS
**Commit:** `8bf7202`, `aab508d`, `5e7c6d6`

- Menambah widget test dan unit test untuk alur inti aplikasi.
- Menyusun proposal UTS (DOCX + PDF): problem statement, persona, minimal 5 user story,
  kebutuhan fungsional & non-fungsional, user flow, sitemap, wireframe/Figma, tech stack,
  dan rancangan database Firestore.
- Membuat diagram perancangan: `docs/firestore-schema.png`, user flow, sitemap, wireframe.
- Merapikan README sesuai ketentuan dosen (identitas, deskripsi, Figma, cara menjalankan,
  screenshot, tabel uji).

### Tahap 3 — Minggu 9: Firebase Authentication
**Commit:** `76855a3` → `a19f7c7`

- Menambah `firebase_core` 5.1.0 dan `firebase_auth` 7.0.1.
- Membuat `firebase_options.dart` yang membaca konfigurasi Web dari environment variable.
- Menerapkan dua mode startup:
  - **Tanpa config** → prototipe UTS memakai mock repository.
  - **Dengan `firebase-config.json`** → mode Firebase Authentication.
- Membuat halaman Masuk/Daftar Firebase dengan validasi dan terjemahan kode error.
- Menambah `CekStatusLogin`, tombol Keluar, dan halaman utama setelah login.
- Membuat panduan, laporan praktikum, dan tabel uji Minggu 9.
- **Perbaikan:** tombol tidak lagi binda setelah login sukses (`a19f7c7`).

### Tahap 4 — Minggu 10: Cloud Firestore
**Commit:** `d28d59a` → `12fe75c`

- Menambah `cloud_firestore` 7.1.0 dan file `firestore.rules`.
- Membuat tiga collection: `users/{uid}`, `cases/{id_case}`, `orders/{auto-ID}`.
- Membuat abstraksi `LayananData` + dua implementasi:
  - `LayananFirestore` untuk runtime.
  - `LayananMemori` untuk widget test (tidak membutuhkan Firebase).
- Fitur: profil pengguna, auto-seed 4 case awal dengan `WriteBatch`,
  pemesanan dengan `FieldValue.serverTimestamp()`, dan daftar pesanan real-time
  lewat `.snapshots()` + `StreamBuilder`.
- Menangani aturan bisnis: kombinasi `id_pengguna + id_case + tanggal + jam` tidak boleh
  ganda (`PesananBentrokException`). Query hanya memakai satu `.where()` agar tidak
  membutuhkan *composite index*.
- Mengintegrasikan Firestore ke rute dan halaman aplikasi, termasuk ringkasan status error.
- Menambah panduan, laporan, tabel uji 7 kasus, dan screenshot beranotasi.
- Firestore aktif dan Rules berhasil diverifikasi:
  - tanpa login → `403 Missing or insufficient permissions`;
  - dengan login → `200 OK`.

### Tahap 5 — Peran admin di mode Firebase
**Commit:** `2c69ec8`, `a1c7825`

- Masalah: `adminf@gmail.com` tetap tampil sebagai "admin (pelanggan)" karena Firebase Auth
  tidak menyimpan field peran.
- Solusi: variabel `FIREBASE_ADMIN_EMAILS` di `firebase-config.json`, diparse oleh
  `lib/utils/peran_firebase.dart`, lalu dipakai `FirebaseAuthRepository` untuk memetakan
  email tersebut ke `UserRole.admin`.
- Router mengarahkan admin Firebase langsung ke `/admin`, dan dashboard admin menampilkan
  pintasan praktikum Firestore.
- Menambah `test/peran_firebase_test.dart` dan memperbarui dokumentasi.

### Tahap 6 — Minggu 11: CRUD lengkap (Edit, Hapus, Konfirmasi)
**Commit:** `e4a3ff3` → `c5d6320`

- **Rules diperketat** (`e4a3ff3`):
  - `users/{uid}` hanya untuk uid bersangkutan.
  - `cases` bisa dibaca dan ditulis oleh pengguna login.
  - `orders`: `create` hanya jika `id_pengguna == uid` dan status `Menunggu`;
    `update`/`delete` hanya oleh pemilik dan status masih `Menunggu`.
- **Aturan bisnis dipusatkan** di `lib/data/data_simulasi.dart`:
  - `pastikanBolehDiubah()` — menolak bukan pemilik atau status terkunci.
  - `adaBentrokPesanan()` dengan parameter `abaikanId` agar dokumen yang sedang diubah
    tidak dianggap bentrok dengan dirinya sendiri.
  - `OperasiDitolakException` untuk pesan galat yang ramah pengguna.
- **Layer layanan** (`e7831af`):
  - `ubahPesanan()` memakai `doc.update()` (bukan `set()`) sehingga `dibuat_pada`,
    `id_pengguna`, dan `status` tetap utuh, serta menambah `diubah_pada`.
  - `hapusPesanan()` memanggil `docRef.delete()`.
- **UI** (`e7831af`):
  - Form yang sama dipakai untuk tambah dan ubah; mode ubah mengisi data lama dan
    mengganti tombol menjadi **Simpan Perubahan**.
  - Menu aksi Ubah/Hapus otomatis nonaktif bila status bukan `Menunggu`.
  - Hapus memakai `showDialog<bool>` yang menyebut case, tanggal, dan jam;
    **Batal** tidak mengubah data, **Hapus** memunculkan SnackBar.
- **Dokumentasi** (`0093b7b`, `c5d6320`): `PANDUAN_CRUD_MINGGU_11.md`,
  `LAPORAN_MINGGU_11.md`, tabel uji 8 kasus, dan screenshot anotasi lokasi menu Rules.

---

### Tahap 7 — Penyempurnaan demo GitHub Pages (30 Nov 2026)

- Demo Pages ternyata masih memakai build lama dari `lib/main_uts.dart` (Minggu 9),
  sehingga fitur Firebase/Firestore dan Minggu 11 tidak ikut terlihat.
- Build diubah ke `lib/main.dart` dengan `firebase-config.demo.json` yang di-commit
  (konfigurasi Web Firebase bersifat publik; keamanan ada di Security Rules).
- Halaman login diberi tombol **Lanjut demo tanpa akun**, supaya dosen bisa langsung
  meninjau seluruh prototype tanpa akun Firebase maupun Authorized Domains.
- Katalog halaman admin tidak lagi memakai `MockProductRepository`: dibuat
  `FirestoreProductRepository` yang menerjemahkan `CaseModel` ↔ `CaseKatalog`, sehingga
  tambah/ubah/hapus produk tersimpan permanen di `cases`.
- `users.peran` sekarang diisi `admin`/`pembeli` dan disinkronkan ulang saat login.
- Rules diperketat: update/delete `cases` hanya email admin; baca `orders` hanya
  pemilik atau admin.
- Dokumen baru: `docs/PANDUAN_DEMO_GITHUB_PAGES.md`.

### Tahap 8 — Profil Vanya & kendali status admin (30 Nov 2026)

- Dibuat akun Firebase Authentication `vanya@gmail.com` dengan display name **Vanya**
  dan dokumen `users/{uid}` berisi `nama_lengkap: Vanya`, `peran: pembeli`.
- Halaman baru `/profil` menampilkan profil Firestore real-time, peran, tanggal bergabung,
  dan jumlah pesanan; tautan ditaruh di Beranda mode Firebase.
- `LayananData` ditambah `streamSemuaPesanan()` dan `ubahStatusPesanan()`;
  dashboard admin kini menampilkan pesanan nyata dan tombol ubah status.
- Rules `orders` memberi admin izin mengubah hanya `status` + `diubah_pada`
  lewat `diff().affectedKeys().hasOnly([...])`.
- Test baru: `test/minggu12_admin_user_test.dart`. Total test menjadi 113.

### Tahap 9 — Melengkapi peran mengikuti web referensi (30 Nov 2026)

- Mempelajari web referensi `toko-skincare-fec17.web.app`: admin memiliki Kelola Produk,
  Kelola Pesanan, pencarian/filter, dan ubah status; pelanggan memiliki katalog, keranjang,
  checkout, riwayat, akun, dan profil.
- Admin: halaman baru `/admin/pesanan` dengan pencarian nomor/nama/case, filter status,
  daftar real-time Firestore (atau `OrderProvider` pada mode mock), dan dropdown ubah status.
  Menu Pesanan ditambahkan ke sidebar admin dan tombol pintasan di dashboard.
- Pelanggan: halaman `/ubah-profil` untuk nama lengkap & nomor telepon; tombol edit di
  halaman Profil Saya. Email dan peran tidak bisa diubah pengguna.
- Label peran diseragamkan menjadi **ADMIN** dan **PELANGGAN**.
- Method baru: `ubahProfilSaya()` di `LayananData`/`LayananFirestore`/`LayananMemori`.
- Alur status diperpanjang: **Menunggu → Diproses → Dikirim → Selesai** (atau Dibatalkan).
  Status `Dikirim` tersedia di dropdown admin, badge, filter, dan tab Pesanan Saya pelanggan.
- Test bertambah menjadi 116.

### Tahap 10 — Perbaikan alur checkout ke Firestore

- Masalah: checkout pelanggan hanya menulis ke `MockOrderRepository` (memori), sedangkan
  halaman **Kelola Pesanan** admin membaca collection `orders` Firestore. Akibatnya
  pesanan yang dibuat pelanggan tidak pernah muncul di admin.
- Solusi: `FirestoreOrderRepository` baru dipakai `FirebaseKatalogApp` menggantikan
  mock saat mode Firebase. Setiap checkout dibuatkan dokumen `orders` ber-ID Firestore
  dengan `id_pengguna = uid`, status awal **Menunggu**, item, penerima, ongkir, dan
  metode pembayaran.
- `PesananFirestore` diperluas dengan field checkout tanpa memutus dokumen lama;
  mapper murni `firestore_order_mapper.dart` dipakai dua arah dan diuji terpisah.
- Admin kini bisa mencari berdasarkan nama/telepon pelanggan; pelanggan mendapat
  tab **Menunggu** di Pesanan Saya.
- Verifikasi langsung lewat Firebase REST API: tulis sebagai Vanya berhasil,
  baca sebagai admin berhasil, data uji dihapus kembali.
- Test bertambah menjadi 122.

### Tahap 11 — Katalog lengkap & transaksi stok (30 Nov 2026)

- Seed `cases` disamakan dengan 28 produk mock: banyak tipe iPhone, cutout
  kamera konsisten, deskripsi, rating, dan harga beragam. `isiCaseAwalJikaKosong()`
  kini menambah produk yang belum ada tanpa menimpa perubahan admin dan
  memperbaiki cutout `universal` pada 3 case lama.
- Checkout Firestore memakai satu transaksi: validasi stok → tulis `orders` →
  `FieldValue.increment(-qty)` pada `cases`. Rules ditambah `stokBerkurang()`
  agar pembeli hanya bisa menurunkan stok; admin tetap memiliki akses penuh.
  Mode prototipe melakukan pengurangan stok lokal di `ProductProvider`.
- Katalog: filter rentang harga, pengurutan harga/rating/stok, pencarian juga
  mencocokkan fitur, serta tombol favorit dengan filter **Favorit**.
- Validasi admin: harga bulat, ID unik berbasis mikro detik, dan cutout kamera
  harus cocok dengan layout perangkat yang dipilih. Daftar pesanan tahan
  terhadap item kosong; ID pesanan tidak lagi bentrok setelah hapus.
- Verifikasi Rules lewat REST API: pembeli boleh mengurangi stok, tidak boleh
  menambahnya; data uji dihapus kembali. Test bertambah menjadi 127.

### Tahap 12 — Audit M14 & penuntasan M15 (14 Des 2026)

- Delapan test case empat kondisi (benar/salah/kosong/offline) dan Bug Log
  P0/P1/P2 ditulis di `LAPORAN_MINGGU_14.md` dan `BUG_LOG.md`.
- Error state Firestore dilengkapi tombol **Coba Lagi** + `ValueKey(_percobaan)`
  pada Daftar Case, Pesanan Saya, Kelola Pesanan, dan Profil.
- RBAC 3 lapis: peran `users/{uid}.peran` dibaca klien setelah login dan
  diperiksa Rules; user dilarang menaikkan peran sendiri.
- Pembatalan pesanan mewajibkan alasan ≥5 karakter; alasan tampil di admin
  dan Pesanan Saya pelanggan.
- Dashboard Admin menampilkan KPI bisnis dari `hitungMetrikBisnis()`.
- Verifikasi akhir: analyze bersih, **137 test** lulus, build & deploy sukses.

## 2. Daftar Perbaikan

| Masalah / temuan | Perbaikan | Commit |
|---|---|---|
| Tombol tidak aktif lagi setelah login sukses | Perbaikan state pada halaman Masuk | `a19f7c7` |
| Tombol Masuk tidak memunculkan Beranda pada mode Firebase | Alur login diarahkan ke katalog Beranda lewat `FirebaseKatalogApp`, dengan fallback `currentUser` | `d879ca6`, `9da63a3` |
| Firestore belum aktif (`403 SERVICE_DISABLED`) | Database `(default)` dibuat di Console; akses diverifikasi ulang dengan REST | `12fe75c` |
| Rules masih `if false;` | Diganti `request.auth != null;`, lalu diverifikasi (tanpa login 403, dengan login 200) | `12fe75c` |
| Lokasi `firebaseConfig` di Console membingungkan | Panduan + screenshot beranotasi dan tooling `tools/isi_firebase_config.py` | `687f59c` |
| Akun admin tampil sebagai pelanggan | `FIREBASE_ADMIN_EMAILS` + `lib/utils/peran_firebase.dart` | `a1c7825` |
| Rules Minggu 10 terlalu longgar | Rules kepemilikan & status `Menunggu` | `e4a3ff3` |
| Belum ada edit/hapus pesanan | `ubahPesanan()`, `hapusPesanan()`, form mode ubah, dialog konfirmasi | `e7831af` |
| Edit bisa menimpa field audit | `doc.update()` + field `diubah_pada`, bukan `set()` | `e7831af` |
| Edit ke jadwal sendiri dianggap bentrok | `abaikanId` pada pengecekan bentrok | `e4a3ff3`, `e7831af` |
| Menu aksi tetap aktif pada status terkunci | `enabled: pesanan.bisaDiubah` | `e7831af` |
| Deskripsi `firestore.rules` di README masih versi Minggu 10 | Diselaraskan dengan Rules Minggu 11 | `0093b7b` |
| Lokasi tab Rules sulit ditemukan di Console baru | Screenshot beranotasi `docs/lokasi-rules-m11.png` | `c5d6320` |
| Demo GitHub Pages memakai build lama Minggu 9 | Build ulang dari `lib/main.dart` + `firebase-config.demo.json` | tahap 7 |
| Dosen tidak punya akun Firebase sehingga tidak bisa melihat demo | Tombol "Lanjut demo tanpa akun" | tahap 7 |
| Login Firebase gagal di Pages karena domain belum diizinkan | Panduan Authorized Domains `cacaalycha.github.io` | tahap 7 |
| Produk admin hilang setelah refresh | `FirestoreProductRepository` menyimpan perubahan ke `cases` | tahap 7 |
| `users.peran` tetap `mahasiswa` | Diset `admin`/`pembeli` dan disinkronkan saat login | tahap 7 |
| Semua pengguna login bisa mengubah master data | Update/delete `cases` hanya email admin | tahap 7 |

---

## 3. Hasil Verifikasi Terakhir

```bash
flutter analyze   # No issues found!
flutter test      # All tests passed! (137 test)
flutter build web --release --dart-define-from-file=firebase-config.json
                  # √ Built build/web
```

Repository bersih, tidak ada commit yang belum ter-push, dan `HEAD` lokal sama dengan
`refs/heads/main` di GitHub.

---

## 4. Yang Masih Menjadi Tugas Mahasiswa

Hal ini tidak bisa diambil alih karena bergantung pada akun Firebase dan browser milik sendiri:

1. Uji manual di Chrome dengan dua peran (Vanya → admin → Vanya) memakai
   https://case-iphone-caca.web.app/ dan isi kolom **Hasil nyata** bila dosen
   meminta bukti tertulis.
2. Simpan screenshot Firebase Console/Firestore bila diperlukan untuk pengumpulan;
   file tidak disertakan di repo agar tidak dibuat-reka.
3. Buat video presentasi UTS maksimal 10 menit sesuai ketentuan dosen.

---

## 5. Dokumen Terkait

- [`LAPORAN_MINGGU_14.md`](LAPORAN_MINGGU_14.md)
- [`BUG_LOG.md`](BUG_LOG.md)
- [`LAPORAN_MINGGU_15.md`](LAPORAN_MINGGU_15.md)
- [`PANDUAN_CRUD_MINGGU_11.md`](PANDUAN_CRUD_MINGGU_11.md)
- [`LAPORAN_MINGGU_11.md`](LAPORAN_MINGGU_11.md)
- [`PANDUAN_FIRESTORE_MINGGU_10.md`](PANDUAN_FIRESTORE_MINGGU_10.md)
- [`LAPORAN_MINGGU_10.md`](LAPORAN_MINGGU_10.md)
- [`LAPORAN_MINGGU_09.md`](LAPORAN_MINGGU_09.md)
- [`lokasi-rules-m11.png`](lokasi-rules-m11.png)
- [`PANDUAN_DEMO_GITHUB_PAGES.md`](PANDUAN_DEMO_GITHUB_PAGES.md)
