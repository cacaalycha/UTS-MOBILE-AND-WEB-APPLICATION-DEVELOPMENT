import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:case_iphone_caca/data/data_simulasi.dart';
import 'package:case_iphone_caca/data/repositories/impl/firestore_product_repo.dart';
import 'package:case_iphone_caca/models/case_model.dart';
import 'package:case_iphone_caca/pages/masuk_page.dart';
import 'package:case_iphone_caca/services/layanan_data.dart';
import 'package:case_iphone_caca/services/layanan_memori.dart';

CaseKatalog _caseUji({
  String id = 'c-uji',
  String nama = 'Case Uji',
  int stok = 4,
}) =>
    CaseKatalog(
      idCase: id,
      namaCase: nama,
      brand: 'Caca',
      harga: 99000,
      stok: stok,
      material: 'TPU',
      fitur: const ['Shockproof'],
      modelKompatibel: const ['iphone-15'],
      kategori: 'Terbaru',
      dibuatPada: DateTime(2026, 11, 1),
      cameraCutoutType: 'triple_square',
    );

void main() {
  group('CRUD case di LayananMemori', () {
    test('tambah, ubah, dan hapus case', () async {
      final layanan = LayananMemori();
      addTearDown(layanan.dispose);

      await layanan.isiCaseAwalJikaKosong();
      final awal = layanan.casesTersimpan.length;

      final ditambah = await layanan.tambahCase(_caseUji());
      expect(ditambah.idCase, 'c-uji');
      expect(layanan.casesTersimpan.length, awal + 1);

      final diubah = await layanan.ubahCase(
        _caseUji(nama: 'Case Uji Edit', stok: 9),
      );
      expect(diubah.namaCase, 'Case Uji Edit');
      expect(diubah.stok, 9);
      // Field audit tidak berubah saat update.
      expect(diubah.dibuatPada, DateTime(2026, 11, 1));

      await layanan.hapusCase('c-uji');
      expect(layanan.casesTersimpan.any((item) => item.idCase == 'c-uji'), isFalse);
    });

    test('menolak ID case ganda', () async {
      final layanan = LayananMemori();
      addTearDown(layanan.dispose);

      await layanan.tambahCase(_caseUji());
      expect(
        layanan.tambahCase(_caseUji()),
        throwsA(isA<OperasiDitolakException>()),
      );
    });
  });

  group('FirestoreProductRepository', () {
    test('membaca dan menyimpan CaseModel dari LayananData', () async {
      final LayananData layanan = LayananMemori();
      addTearDown(layanan.dispose);
      await layanan.tambahCase(_caseUji());

      final repo = FirestoreProductRepository(layanan);
      final daftar = await repo.getCases();
      expect(daftar, hasLength(1));
      expect(daftar.first.name, 'Case Uji');
      expect(daftar.first.cameraCutoutType, 'triple_square');

      await repo.saveCase(
        CaseModel(
          id: 'c-uji',
          name: 'Case Uji Edit',
          brand: 'Caca',
          price: 99000,
          stock: 7,
          material: 'TPU',
          features: const ['Shockproof'],
          compatibleModelIds: const ['iphone-15'],
          cameraCutoutType: 'triple_square',
          category: 'Terbaru',
        ),
      );

      final sesudah = await repo.getCaseById('c-uji');
      expect(sesudah?.name, 'Case Uji Edit');
      expect(sesudah?.stock, 7);

      await repo.deleteCase('c-uji');
      expect(await repo.getCases(), isEmpty);
    });
  });

  testWidgets('halaman login punya tombol demo tanpa akun', (tester) async {
    var demoDibuka = false;

    await tester.pumpWidget(
      MaterialApp(
        home: MasukPage(onDemo: () => demoDibuka = true),
      ),
    );

    final tombol = find.byKey(const Key('tombol_demo_tanpa_akun'));
    expect(tombol, findsOneWidget);

    await tester.tap(tombol);
    await tester.pump();

    expect(demoDibuka, isTrue);
  });
}
