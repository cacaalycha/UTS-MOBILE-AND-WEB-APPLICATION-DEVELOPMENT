import '../data/data_simulasi.dart';

/// Satu baris ranking produk terlaris pada Dashboard Admin.
class MetrikProdukTerlaris {
  const MetrikProdukTerlaris({
    required this.namaCase,
    required this.jumlah,
    required this.totalHarga,
  });

  final String namaCase;
  final int jumlah;
  final double totalHarga;
}

/// KPI bisnis hasil olahan pesanan Firestore (fungsi murni, mudah di-test).
///
/// Padanan `hitungMetrikBisnis()` pada modul Minggu 15: metrik dihitung di
/// berkas utilitas, bukan di widget, supaya konsisten dan bisa di-unit-test.
class MetrikBisnis {
  const MetrikBisnis({
    required this.totalPesanan,
    required this.menunggu,
    required this.diproses,
    required this.dikirim,
    required this.selesai,
    required this.dibatalkan,
    required this.totalOmzet,
    required this.tingkatPenyelesaian,
    required this.produkTerlaris,
  });

  final int totalPesanan;
  final int menunggu;
  final int diproses;
  final int dikirim;
  final int selesai;
  final int dibatalkan;
  final double totalOmzet;

  /// Persentase pesanan yang berakhir Selesai dari seluruh pesanan.
  final double tingkatPenyelesaian;

  /// Maksimal tiga produk dengan unit terbanyak.
  final List<MetrikProdukTerlaris> produkTerlaris;
}

MetrikBisnis hitungMetrikBisnis(List<PesananFirestore> pesanan) {
  var menunggu = 0;
  var diproses = 0;
  var dikirim = 0;
  var selesai = 0;
  var dibatalkan = 0;
  var totalOmzet = 0.0;
  final perProduk = <String, MetrikProdukTerlaris>{};

  for (final p in pesanan) {
    final status = p.status.trim().toLowerCase();
    if (status == statusMenunggu.toLowerCase()) {
      menunggu++;
    } else if (status == statusDiproses.toLowerCase()) {
      diproses++;
    } else if (status == statusDikirim.toLowerCase()) {
      dikirim++;
    } else if (status == statusSelesai.toLowerCase()) {
      selesai++;
    } else if (status == statusDibatalkan.toLowerCase()) {
      dibatalkan++;
    }

    // Pesanan dibatalkan tidak dihitung sebagai omzet.
    if (status != statusDibatalkan.toLowerCase()) {
      totalOmzet += p.totalHarga;
    }

    final nama = p.namaCase.trim().isEmpty ? 'Pesanan case iPhone' : p.namaCase;
    final lama = perProduk[nama];
    perProduk[nama] = MetrikProdukTerlaris(
      namaCase: nama,
      jumlah: (lama?.jumlah ?? 0) + p.jumlah,
      totalHarga: (lama?.totalHarga ?? 0) + p.totalHarga,
    );
  }

  final ranking = perProduk.values.toList()
    ..sort(
      (a, b) {
        final bandingUnit = b.jumlah.compareTo(a.jumlah);
        return bandingUnit != 0
            ? bandingUnit
            : b.totalHarga.compareTo(a.totalHarga);
      },
    );

  return MetrikBisnis(
    totalPesanan: pesanan.length,
    menunggu: menunggu,
    diproses: diproses,
    dikirim: dikirim,
    selesai: selesai,
    dibatalkan: dibatalkan,
    totalOmzet: totalOmzet,
    tingkatPenyelesaian: pesanan.isEmpty
        ? 0
        : (selesai / pesanan.length) * 100,
    produkTerlaris: ranking.take(3).toList(growable: false),
  );
}
