import 'package:case_iphone_caca/data/data_simulasi.dart';
import 'package:case_iphone_caca/pages/admin/admin_orders_page.dart';
import 'package:case_iphone_caca/services/layanan_memori.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<LayananMemori> siapakanLayanan() async {
    final layanan = LayananMemori(uid: 'admin');
    await layanan.tambahPesanan(
      caseItem: daftarCaseAwal.first,
      namaModelIphone: 'iPhone 15',
      jumlah: 1,
      tanggal: '2026-12-03',
      jam: daftarJamPengambilan.first,
    );
    return layanan;
  }

  Future<void> pilihStatusDibatalkan(WidgetTester tester) async {
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    final item = find.byWidgetPredicate(
      (widget) =>
          widget is DropdownMenuItem<String> && widget.value == statusDibatalkan,
    );
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  testWidgets('admin wajib mengisi alasan saat membatalkan pesanan', (
    tester,
  ) async {
    final layanan = await siapakanLayanan();
    addTearDown(layanan.dispose);

    await tester.pumpWidget(MaterialApp(home: AdminOrdersPage(layanan: layanan)));
    await tester.pumpAndSettle();

    await pilihStatusDibatalkan(tester);
    expect(find.byKey(const Key('field_alasan_pembatalan')), findsOneWidget);

    // Alasan kurang dari 5 karakter ditolak form.
    await tester.enterText(
      find.byKey(const Key('field_alasan_pembatalan')),
      'x',
    );
    await tester.tap(find.byKey(const Key('tombol_konfirmasi_pembatalan')));
    await tester.pumpAndSettle();
    expect(find.text('Alasan minimal 5 karakter'), findsOneWidget);
    expect(
      (await layanan.streamSemuaPesanan().first).first.status,
      statusMenunggu,
    );

    await tester.enterText(
      find.byKey(const Key('field_alasan_pembatalan')),
      'Stok habis',
    );
    await tester.tap(find.byKey(const Key('tombol_konfirmasi_pembatalan')));
    await tester.pumpAndSettle();

    final dibatalkan = (await layanan.streamSemuaPesanan().first).first;
    expect(dibatalkan.status, statusDibatalkan);
    expect(dibatalkan.alasanPembatalan, 'Stok habis');
  });

  testWidgets('admin bisa membatalkan dialog tanpa mengubah status', (
    tester,
  ) async {
    final layanan = await siapakanLayanan();
    addTearDown(layanan.dispose);

    await tester.pumpWidget(MaterialApp(home: AdminOrdersPage(layanan: layanan)));
    await tester.pumpAndSettle();

    await pilihStatusDibatalkan(tester);
    await tester.tap(find.text('Batal').last);
    await tester.pumpAndSettle();

    expect(
      (await layanan.streamSemuaPesanan().first).first.status,
      statusMenunggu,
    );
    expect(
      (await layanan.streamSemuaPesanan().first).first.alasanPembatalan,
      isEmpty,
    );
  });
}
