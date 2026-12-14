import 'package:case_iphone_caca/core/utils/validators.dart';
import 'package:case_iphone_caca/data/data_simulasi.dart';
import 'package:case_iphone_caca/data/repositories/impl/mock_auth_repo.dart';
import 'package:case_iphone_caca/data/repositories/impl/mock_order_repo.dart';
import 'package:case_iphone_caca/data/repositories/impl/mock_product_repo.dart';
import 'package:case_iphone_caca/pages/admin/admin_dashboard_page.dart';
import 'package:case_iphone_caca/providers/auth_provider.dart';
import 'package:case_iphone_caca/providers/order_provider.dart';
import 'package:case_iphone_caca/providers/product_provider.dart';
import 'package:case_iphone_caca/services/layanan_memori.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('dashboard admin menampilkan KPI dari pesanan Firestore', (
    tester,
  ) async {
    final layanan = LayananMemori(uid: 'admin');
    addTearDown(layanan.dispose);
    final produk = daftarCaseAwal.first;

    await layanan.tambahPesanan(
      caseItem: produk,
      namaModelIphone: 'iPhone 15',
      jumlah: 2,
      tanggal: '2026-12-04',
      jam: daftarJamPengambilan.first,
    );
    final id = (await layanan.streamSemuaPesanan().first).first.idPesanan;
    await layanan.ubahStatusPesanan(id, statusSelesai);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => AuthProvider(MockAuthRepository()),
          ),
          ChangeNotifierProvider(
            create: (_) => ProductProvider(MockProductRepository()),
          ),
          ChangeNotifierProvider(
            create: (_) => OrderProvider(MockOrderRepository()),
          ),
        ],
        child: MaterialApp(home: AdminDashboardPage(layanan: layanan)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ringkasan bisnis'), findsOneWidget);
    expect(find.text('Perlu keputusan'), findsOneWidget);
    expect(find.text('Tingkat selesai'), findsOneWidget);
    expect(find.text(formatRupiah(produk.harga * 2)), findsWidgets);
    expect(find.text('Produk terlaris'), findsOneWidget);
  });
}
