import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:case_iphone_caca/data/data_simulasi.dart';
import 'package:case_iphone_caca/models/order_model.dart';
import 'package:case_iphone_caca/pages/profil/profil_page.dart';
import 'package:case_iphone_caca/pages/profil/ubah_profil_page.dart';
import 'package:case_iphone_caca/services/layanan_data.dart';
import 'package:case_iphone_caca/services/layanan_memori.dart';

void main() {
  group('Pesanan Firestore untuk admin', () {
    test('stream semua pesanan dan ubah status', () async {
      final LayananData layanan = LayananMemori(uid: 'admin');
      addTearDown(layanan.dispose);

      await layanan.tambahPesanan(
        caseItem: daftarCaseAwal.first,
        namaModelIphone: 'iPhone 15',
        jumlah: 1,
        tanggal: '2026-12-01',
        jam: daftarJamPengambilan.first,
      );

      final semua = await layanan.streamSemuaPesanan().first;
      expect(semua, hasLength(1));
      final id = semua.first.idPesanan;

      await layanan.ubahStatusPesanan(id, statusDiproses);
      final sesudah = await layanan.streamSemuaPesanan().first;
      expect(sesudah.first.status, statusDiproses);
      expect(sesudah.first.diubahPada, isNotNull);

      expect(
        layanan.ubahStatusPesanan(id, 'Status Aneh'),
        throwsA(isA<OperasiDitolakException>()),
      );
    });

    test('pembatalan wajib alasan minimal 5 karakter', () async {
      final LayananData layanan = LayananMemori(uid: 'admin');
      addTearDown(layanan.dispose);

      await layanan.tambahPesanan(
        caseItem: daftarCaseAwal.first,
        namaModelIphone: 'iPhone 15',
        jumlah: 1,
        tanggal: '2026-12-02',
        jam: daftarJamPengambilan.first,
      );
      final id = (await layanan.streamSemuaPesanan().first).first.idPesanan;

      expect(
        layanan.ubahStatusPesanan(id, statusDibatalkan, alasan: 'x'),
        throwsA(isA<OperasiDitolakException>()),
      );
      expect(
        (await layanan.streamSemuaPesanan().first).first.status,
        statusMenunggu,
      );

      await layanan.ubahStatusPesanan(
        id,
        statusDibatalkan,
        alasan: 'Stok habis',
      );
      final dibatalkan = (await layanan.streamSemuaPesanan().first).first;
      expect(dibatalkan.status, statusDibatalkan);
      expect(dibatalkan.alasanPembatalan, 'Stok habis');
      expect(dibatalkan.namaPelanggan, isNotNull);
    });
  });

  testWidgets('halaman profil menampilkan nama Vanya dari Firestore', (
    tester,
  ) async {
    final layanan = LayananMemori(uid: 'vanya-uid');
    addTearDown(layanan.dispose);
    await layanan.simpanPenggunaSaatLogin(
      uid: 'vanya-uid',
      email: 'vanya@gmail.com',
      namaLengkap: 'Vanya',
    );

    await tester.pumpWidget(
      MaterialApp(home: ProfilPage(layanan: layanan)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Vanya'), findsWidgets);
    expect(find.text('PELANGGAN'), findsOneWidget);
    expect(find.textContaining('vanya@gmail.com'), findsWidgets);
  });

  test('ubahProfilSaya menyimpan nama dan nomor telepon', () async {
    final layanan = LayananMemori(uid: 'vanya-uid');
    addTearDown(layanan.dispose);
    await layanan.simpanPenggunaSaatLogin(
      uid: 'vanya-uid',
      email: 'vanya@gmail.com',
      namaLengkap: 'Vanya',
    );

    await layanan.ubahProfilSaya(
      namaLengkap: 'Vanya Syafiya',
      nomorTelepon: '081234567890',
    );

    final profil = await layanan.streamProfilSaya().first;
    expect(profil?.namaLengkap, 'Vanya Syafiya');
    expect(profil?.nomorTelepon, '081234567890');
    expect(profil?.peran, 'mahasiswa');
  });

  testWidgets('form ubah profil terisi data lama', (tester) async {
    final layanan = LayananMemori(uid: 'vanya-uid');
    addTearDown(layanan.dispose);
    await layanan.simpanPenggunaSaatLogin(
      uid: 'vanya-uid',
      email: 'vanya@gmail.com',
      namaLengkap: 'Vanya',
    );

    await tester.pumpWidget(
      MaterialApp(home: UbahProfilPage(layanan: layanan)),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Vanya'), findsWidgets);
    expect(find.text('Simpan Perubahan'), findsOneWidget);
  });

  test('status Dikirim tersedia untuk admin dan pelanggan', () {
    expect(daftarStatusAdmin, contains(statusDikirim));
    expect(OrderStatus.fromName('dikirim'), OrderStatus.dikirim);
    expect(OrderStatus.dikirim.label, 'Dikirim');
  });
}
