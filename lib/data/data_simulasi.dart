import 'package:flutter/foundation.dart';

import 'mock/mock_cases.dart';

// ============================================================================
// Praktikum Minggu 10 — Model dokumen Cloud Firestore (Case iPhone Caca)
//
// Padanan dengan contoh RoomBook pada modul:
//   users        -> users        (profil, Doc ID = uid Firebase Auth)
//   rooms        -> cases        (master data case, Doc ID = kode case)
//   reservations -> orders       (pesanan, Doc ID = auto-ID)
//
// Sengaja TIDAK mengimpor cloud_firestore / firebase_auth di file ini.
// `dibuat_pada` dibaca lewat [bacaWaktu] yang menerima Timestamp, DateTime,
// maupun String, supaya model tetap bisa dipakai `LayananMemori` pada widget
// test tanpa koneksi Firebase (lihat "Masalah umum" pada modul).
// ============================================================================

/// Mengubah nilai `dibuat_pada` dari Firestore (`Timestamp`), memori
/// (`DateTime`), atau JSON (`String`) menjadi [DateTime] Dart.
DateTime? bacaWaktu(dynamic nilai) {
  if (nilai == null) return null;
  if (nilai is DateTime) return nilai;
  if (nilai is String) return DateTime.tryParse(nilai);
  // Timestamp dari cloud_firestore punya .toDate(); duck-typing dipakai
  // supaya file ini tidak bergantung pada paket Firebase.
  try {
    final hasil = (nilai as dynamic).toDate();
    return hasil is DateTime ? hasil : null;
  } catch (_) {
    return null;
  }
}

/// Format tanggal `yyyy-MM-dd` untuk field `tanggal` pada orders.
String formatTanggal(DateTime waktu) {
  String dua(int angka) => angka.toString().padLeft(2, '0');
  return '${waktu.year}-${dua(waktu.month)}-${dua(waktu.day)}';
}

// ---------------------------------------------------------------------------
// users/{uid}
// ---------------------------------------------------------------------------

/// Profil pengguna yang ditulis otomatis saat daftar / masuk.
@immutable
class PenggunaFirestore {
  const PenggunaFirestore({
    required this.idPengguna,
    required this.namaLengkap,
    required this.email,
    this.nomorTelepon = '',
    this.peran = 'mahasiswa',
    this.dibuatPada,
  });

  final String idPengguna;
  final String namaLengkap;
  final String email;
  final String nomorTelepon;
  final String peran;
  final DateTime? dibuatPada;

  /// Nama yang aman ditampilkan bila dokumen belum punya nama lengkap.
  String get namaTampil =>
      namaLengkap.trim().isEmpty ? email.split('@').first : namaLengkap.trim();

  Map<String, dynamic> toMap() => {
        'id_pengguna': idPengguna,
        'nama_lengkap': namaLengkap,
        'email': email,
        'nomor_telepon': nomorTelepon,
        'peran': peran,
        'dibuat_pada': dibuatPada?.toIso8601String(),
      };

  factory PenggunaFirestore.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) =>
      PenggunaFirestore(
        idPengguna: (map['id_pengguna'] as String?) ?? docId ?? '',
        namaLengkap: (map['nama_lengkap'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        nomorTelepon: (map['nomor_telepon'] as String?) ?? '',
        peran: (map['peran'] as String?) ?? 'mahasiswa',
        dibuatPada: bacaWaktu(map['dibuat_pada']),
      );
}

// ---------------------------------------------------------------------------
// cases/{id_case} — master data (padanan collection rooms)
// ---------------------------------------------------------------------------

/// Master data case iPhone yang tampil di Daftar Case dan dropdown Form.
@immutable
class CaseKatalog {
  const CaseKatalog({
    required this.idCase,
    required this.namaCase,
    required this.brand,
    required this.harga,
    required this.stok,
    required this.material,
    required this.fitur,
    required this.modelKompatibel,
    required this.kategori,
    this.status = 'Tersedia',
    this.dibuatPada,
    this.cameraCutoutType = 'universal',
    this.deskripsi = '',
    this.rating = 0,
    this.gambarUrl,
  });

  final String idCase;
  final String namaCase;
  final String brand;
  final double harga;
  final int stok;
  final String material;
  final List<String> fitur;
  final List<String> modelKompatibel;
  final String kategori;
  final String status;
  final DateTime? dibuatPada;

  /// Field tambahan yang dipakai halaman admin & Compatibility Checker.
  /// Disimpan di Firestore supaya perubahan admin tidak hilang setelah refresh.
  final String cameraCutoutType;
  final String deskripsi;
  final double rating;
  final String? gambarUrl;

  bool get tersedia => stok > 0 && status.toLowerCase() != 'habis';

  Map<String, dynamic> toMap() => {
        'id_case': idCase,
        'nama_case': namaCase,
        'brand': brand,
        'harga': harga,
        'stok': stok,
        'material': material,
        'fitur': fitur,
        'model_kompatibel': modelKompatibel,
        'kategori': kategori,
        'status': status,
        'dibuat_pada': dibuatPada?.toIso8601String(),
        'camera_cutout_type': cameraCutoutType,
        'deskripsi': deskripsi,
        'rating': rating,
        'gambar_url': gambarUrl,
      };

  factory CaseKatalog.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) =>
      CaseKatalog(
        idCase: (map['id_case'] as String?) ?? docId ?? '',
        namaCase: (map['nama_case'] as String?) ?? '',
        brand: (map['brand'] as String?) ?? '',
        harga: ((map['harga'] as num?) ?? 0).toDouble(),
        stok: (map['stok'] as num?)?.toInt() ?? 0,
        material: (map['material'] as String?) ?? '',
        fitur: _listString(map['fitur']),
        modelKompatibel: _listString(map['model_kompatibel']),
        kategori: (map['kategori'] as String?) ?? 'Semua',
        status: (map['status'] as String?) ?? 'Tersedia',
        dibuatPada: bacaWaktu(map['dibuat_pada']),
        cameraCutoutType:
            (map['camera_cutout_type'] as String?) ?? 'universal',
        deskripsi: (map['deskripsi'] as String?) ?? '',
        rating: ((map['rating'] as num?) ?? 0).toDouble(),
        gambarUrl: map['gambar_url'] as String?,
      );
}

List<String> _listString(dynamic nilai) {
  if (nilai is List) return nilai.map((e) => e.toString()).toList();
  return const <String>[];
}

// ---------------------------------------------------------------------------
// orders/{auto-ID} — transaksi (padanan collection reservations)
// ---------------------------------------------------------------------------

/// Status pesanan. Nilai `dibatalkan` dipakai sebagai pengecualian pengecekan
/// bentrok, sepadan dengan `status != 'ditolak'` pada modul RoomBook.
const String statusMenunggu = 'Menunggu';
const String statusDiproses = 'Diproses';
const String statusDikirim = 'Dikirim';
const String statusSelesai = 'Selesai';
const String statusDibatalkan = 'Dibatalkan';

/// Status yang boleh ditetapkan admin dari dashboard.
/// Urutan alur: Menunggu → Diproses → Dikirim → Selesai (atau Dibatalkan).
const List<String> daftarStatusAdmin = [
  statusMenunggu,
  statusDiproses,
  statusDikirim,
  statusSelesai,
  statusDibatalkan,
];

/// Dilempar ketika case yang sama sudah dipesan pada tanggal & jam
/// pengambilan yang sama oleh pengguna yang sama.
class PesananBentrokException implements Exception {
  const PesananBentrokException(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// Dilempar saat operasi ubah/hapus ditolak oleh aturan bisnis Minggu 11:
/// bukan pemilik dokumen atau status sudah bukan `Menunggu`.
class OperasiDitolakException implements Exception {
  const OperasiDitolakException(this.pesan);

  final String pesan;

  @override
  String toString() => pesan;
}

/// ATURAN BISNIS BERSAMA (Minggu 11).
///
/// Ditulis sekali di sini supaya dipakai oleh `LayananFirestore` maupun
/// `LayananMemori` — persis seperti anjuran modul. Security Rules memeriksa
/// hal yang sama di server; fungsi ini memberi pesan galat yang ramah di UI.
void pastikanBolehDiubah({
  required Map<String, dynamic> data,
  required String uidAktif,
  required String aksi,
}) {
  final pemilik = data['id_pengguna'] as String? ?? '';
  if (pemilik != uidAktif) {
    throw OperasiDitolakException(
      'Hanya pemilik pesanan yang boleh meng$aksi data ini.',
    );
  }

  final status = (data['status'] as String?) ?? statusMenunggu;
  if (status.toLowerCase() != statusMenunggu.toLowerCase()) {
    throw OperasiDitolakException(
      'Pesanan berstatus $status tidak boleh di$aksi. '
      'Hanya pesanan berstatus $statusMenunggu yang bisa diubah atau dihapus.',
    );
  }
}

/// Cek bentrok yang bisa dipakai ulang saat tambah DAN saat ubah.
///
/// [abaikanId] wajib diisi pada mode ubah agar dokumen yang sedang diedit
/// tidak menganggap dirinya sendiri sebagai bentrok (jebakan pada modul).
bool adaBentrokPesanan({
  required Iterable<PesananFirestore> daftar,
  required String idCase,
  required String tanggal,
  required String jam,
  String? abaikanId,
}) {
  return daftar.any(
    (item) =>
        item.idPesanan != abaikanId &&
        item.idCase == idCase &&
        item.tanggal == tanggal &&
        item.jam == jam &&
        item.status.toLowerCase() != statusDibatalkan.toLowerCase(),
  );
}

/// Pesan penolakan bentrok yang konsisten untuk tambah maupun ubah.
String pesanBentrok({
  required String namaCase,
  required String tanggal,
  required String jam,
}) =>
    '$namaCase sudah dipesan pada tanggal $tanggal jam $jam. '
    'Pilih jam pengambilan lain.';

@immutable
class PesananFirestore {
  const PesananFirestore({
    required this.idPesanan,
    required this.idPengguna,
    required this.idCase,
    required this.namaCase,
    required this.namaModelIphone,
    required this.jumlah,
    required this.hargaSatuan,
    required this.totalHarga,
    required this.tanggal,
    required this.jam,
    this.status = statusMenunggu,
    this.catatan = '',
    this.alasanPembatalan = '',
    this.dibuatPada,
    this.diubahPada,
    this.namaPelanggan = '',
    this.nomorTelepon = '',
    this.alamatPengiriman = '',
    this.metodePembayaran = '',
    this.subtotal,
    this.ongkir,
    this.daftarItem = const <Map<String, dynamic>>[],
  });

  final String idPesanan;
  final String idPengguna;

  final String idCase;

  /// DENORMALISASI: `nama_case` ikut disalin ke orders walaupun sudah ada
  /// `id_case`. Firestore tidak punya JOIN, jadi daftar pesanan cukup satu
  /// kali baca. Ini padanan `nama_ruang` pada modul.
  final String namaCase;
  final String namaModelIphone;

  final int jumlah;
  final double hargaSatuan;
  final double totalHarga;

  /// `yyyy-MM-dd` dan `HH:mm` — dipakai aturan bisnis cegah bentrok.
  final String tanggal;
  final String jam;

  final String status;
  final String catatan;

  /// Alasan wajib (minimal 5 karakter) saat admin membatalkan pesanan.
  final String alasanPembatalan;
  final DateTime? dibuatPada;

  /// Diisi oleh `FieldValue.serverTimestamp()` pada operasi ubah (Minggu 11).
  /// Berbeda dengan `dibuatPada` yang tidak boleh berubah.
  final DateTime? diubahPada;

  /// Data tambahan dari checkout keranjang (Minggu 12). Dokumen lama dari
  /// form Firestore Minggu 10 tidak memilikinya, jadi bernilai kosong/default.
  final String namaPelanggan;
  final String nomorTelepon;
  final String alamatPengiriman;
  final String metodePembayaran;
  final double? subtotal;
  final double? ongkir;
  final List<Map<String, dynamic>> daftarItem;

  /// Menu Ubah/Hapus hanya aktif untuk pesanan berstatus Menunggu.
  /// Sama dengan `resource.data.status == 'Menunggu'` pada Security Rules.
  bool get bisaDiubah =>
      status.toLowerCase() == statusMenunggu.toLowerCase();

  PesananFirestore copyWith({
    String? status,
    String? alasanPembatalan,
    DateTime? diubahPada,
  }) =>
      PesananFirestore(
        idPesanan: idPesanan,
        idPengguna: idPengguna,
        idCase: idCase,
        namaCase: namaCase,
        namaModelIphone: namaModelIphone,
        jumlah: jumlah,
        hargaSatuan: hargaSatuan,
        totalHarga: totalHarga,
        tanggal: tanggal,
        jam: jam,
        status: status ?? this.status,
        catatan: catatan,
        alasanPembatalan: alasanPembatalan ?? this.alasanPembatalan,
        dibuatPada: dibuatPada,
        diubahPada: diubahPada ?? this.diubahPada,
        namaPelanggan: namaPelanggan,
        nomorTelepon: nomorTelepon,
        alamatPengiriman: alamatPengiriman,
        metodePembayaran: metodePembayaran,
        subtotal: subtotal,
        ongkir: ongkir,
        daftarItem: daftarItem,
      );

  Map<String, dynamic> toMap() => {
        'id_pesanan': idPesanan,
        'id_pengguna': idPengguna,
        'id_case': idCase,
        'nama_case': namaCase,
        'nama_model_iphone': namaModelIphone,
        'jumlah': jumlah,
        'harga_satuan': hargaSatuan,
        'total_harga': totalHarga,
        'tanggal': tanggal,
        'jam': jam,
        'status': status,
        'catatan': catatan,
        'alasan_pembatalan': alasanPembatalan,
        'dibuat_pada': dibuatPada?.toIso8601String(),
        'diubah_pada': diubahPada?.toIso8601String(),
        'nama_pelanggan': namaPelanggan,
        'nomor_telepon': nomorTelepon,
        'alamat_pengiriman': alamatPengiriman,
        'metode_pembayaran': metodePembayaran,
        'subtotal': subtotal,
        'ongkir': ongkir,
        'items': daftarItem,
      };

  factory PesananFirestore.fromMap(
    Map<String, dynamic> map, {
    String? docId,
  }) =>
      PesananFirestore(
        idPesanan: (map['id_pesanan'] as String?) ?? docId ?? '',
        idPengguna: (map['id_pengguna'] as String?) ?? '',
        idCase: (map['id_case'] as String?) ?? '',
        namaCase: (map['nama_case'] as String?) ?? '',
        namaModelIphone: (map['nama_model_iphone'] as String?) ?? '',
        jumlah: (map['jumlah'] as num?)?.toInt() ?? 1,
        hargaSatuan: ((map['harga_satuan'] as num?) ?? 0).toDouble(),
        totalHarga: ((map['total_harga'] as num?) ?? 0).toDouble(),
        tanggal: (map['tanggal'] as String?) ?? '',
        jam: (map['jam'] as String?) ?? '',
        status: (map['status'] as String?) ?? statusMenunggu,
        catatan: (map['catatan'] as String?) ?? '',
        alasanPembatalan: (map['alasan_pembatalan'] as String?) ?? '',
        dibuatPada: bacaWaktu(map['dibuat_pada']),
        diubahPada: bacaWaktu(map['diubah_pada']),
        namaPelanggan: (map['nama_pelanggan'] as String?) ?? '',
        nomorTelepon: (map['nomor_telepon'] as String?) ?? '',
        alamatPengiriman: (map['alamat_pengiriman'] as String?) ?? '',
        metodePembayaran: (map['metode_pembayaran'] as String?) ?? '',
        subtotal: (map['subtotal'] as num?)?.toDouble(),
        ongkir: (map['ongkir'] as num?)?.toDouble(),
        daftarItem: (map['items'] is List)
            ? (map['items'] as List)
                .whereType<Map>()
                .map((item) => Map<String, dynamic>.from(item))
                .toList()
            : const <Map<String, dynamic>>[],
      );
}

/// Produk awal untuk auto-seed collection `cases`.
///
/// Sumbernya disamakan dengan katalog mock (28 case) supaya mode Firebase dan
/// demo menampilkan katalog yang sama, lengkap dengan cutout kamera yang
/// konsisten untuk berbagai tipe iPhone.
final List<CaseKatalog> daftarCaseAwal = mockCases
    .map(
      (item) => CaseKatalog(
        idCase: item.id,
        namaCase: item.name,
        brand: item.brand,
        harga: item.price,
        stok: item.stock,
        material: item.material,
        fitur: List<String>.from(item.features),
        modelKompatibel: List<String>.from(item.compatibleModelIds),
        kategori: item.category,
        cameraCutoutType: item.cameraCutoutType,
        deskripsi: item.description,
        rating: item.rating,
        gambarUrl: item.imageUrl,
      ),
    )
    .toList();

/// Daftar jam pengambilan untuk dropdown Form Pesanan.
const List<String> daftarJamPengambilan = <String>[
  '08.00',
  '09.00',
  '10.00',
  '11.00',
  '13.00',
  '14.00',
  '15.00',
  '16.00',
];
