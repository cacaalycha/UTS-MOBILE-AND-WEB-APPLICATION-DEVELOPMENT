import 'package:case_iphone_caca/data/data_simulasi.dart';
import 'package:case_iphone_caca/utils/metrik_bisnis.dart';
import 'package:flutter_test/flutter_test.dart';

PesananFirestore _pesanan({
  required String id,
  required String namaCase,
  required String status,
  required int jumlah,
  required double total,
}) =>
    PesananFirestore(
      idPesanan: id,
      idPengguna: 'uid-uji',
      idCase: 'c001',
      namaCase: namaCase,
      namaModelIphone: 'iPhone 15',
      jumlah: jumlah,
      hargaSatuan: total / jumlah,
      totalHarga: total,
      tanggal: '2026-12-01',
      jam: '10:00',
      status: status,
    );

void main() {
  group('hitungMetrikBisnis', () {
    test('daftar kosong menghasilkan semua nol', () {
      final m = hitungMetrikBisnis(const <PesananFirestore>[]);

      expect(m.totalPesanan, 0);
      expect(m.totalOmzet, 0);
      expect(m.tingkatPenyelesaian, 0);
      expect(m.produkTerlaris, isEmpty);
    });

    test('menghitung KPI dari pesanan nyata', () {
      final m = hitungMetrikBisnis([
        _pesanan(
          id: '1',
          namaCase: 'Case A',
          status: statusSelesai,
          jumlah: 2,
          total: 300,
        ),
        _pesanan(
          id: '2',
          namaCase: 'Case A',
          status: statusMenunggu,
          jumlah: 1,
          total: 150,
        ),
        _pesanan(
          id: '3',
          namaCase: 'Case B',
          status: statusDibatalkan,
          jumlah: 1,
          total: 200,
        ),
        _pesanan(
          id: '4',
          namaCase: 'Case C',
          status: statusDiproses,
          jumlah: 1,
          total: 120,
        ),
        _pesanan(
          id: '5',
          namaCase: 'Case B',
          status: statusDikirim,
          jumlah: 1,
          total: 180,
        ),
      ]);

      expect(m.totalPesanan, 5);
      expect(m.menunggu, 1);
      expect(m.diproses, 1);
      expect(m.dikirim, 1);
      expect(m.selesai, 1);
      expect(m.dibatalkan, 1);
      // 200 dari pesanan dibatalkan tidak masuk omzet.
      expect(m.totalOmzet, 750);
      expect(m.tingkatPenyelesaian, closeTo(20, 0.001));
      expect(m.produkTerlaris.first.namaCase, 'Case A');
      expect(m.produkTerlaris.first.jumlah, 3);
      expect(m.produkTerlaris.first.totalHarga, 450);
    });

    test('ranking dibatasi tiga produk dengan unit terbanyak', () {
      final m = hitungMetrikBisnis([
        for (var i = 1; i <= 5; i++)
          _pesanan(
            id: '$i',
            namaCase: 'Produk $i',
            status: statusSelesai,
            jumlah: i,
            total: i * 10.0,
          ),
      ]);

      expect(m.produkTerlaris, hasLength(3));
      expect(m.produkTerlaris.map((p) => p.namaCase), [
        'Produk 5',
        'Produk 4',
        'Produk 3',
      ]);
    });
  });
}
