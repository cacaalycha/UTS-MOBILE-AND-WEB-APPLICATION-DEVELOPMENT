import 'package:flutter_test/flutter_test.dart';

import 'package:case_iphone_caca/data/data_simulasi.dart';
import 'package:case_iphone_caca/data/repositories/impl/firestore_order_mapper.dart';
import 'package:case_iphone_caca/data/repositories/impl/mock_order_repo.dart';
import 'package:case_iphone_caca/data/repositories/impl/mock_product_repo.dart';
import 'package:case_iphone_caca/models/cart_item_model.dart';
import 'package:case_iphone_caca/models/case_model.dart';
import 'package:case_iphone_caca/models/order_model.dart';
import 'package:case_iphone_caca/providers/order_provider.dart';
import 'package:case_iphone_caca/providers/product_provider.dart';

CaseModel _case() => const CaseModel(
      id: 'c001',
      name: 'Caca Clear Shield Pro Max',
      brand: 'Caca',
      price: 189000,
      stock: 12,
      material: 'TPU',
      features: ['Shockproof'],
      compatibleModelIds: ['ip15pm'],
      cameraCutoutType: 'triple_square',
      category: 'Terlaris',
    );

CartItemModel _item({int quantity = 2}) => CartItemModel(
      caseItem: _case(),
      quantity: quantity,
      forIphoneModelId: 'ip15pm',
      forIphoneModelName: 'iPhone 15 Pro Max',
    );

OrderModel _order() => OrderModel(
      id: 'ORD-lokal',
      orderDate: DateTime(2026, 11, 30, 14, 35),
      items: const [
        OrderItem(
          caseId: 'c001',
          caseName: 'Caca Clear Shield Pro Max',
          price: 189000,
          quantity: 2,
          forIphoneModelName: 'iPhone 15 Pro Max',
        ),
      ],
      subtotal: 378000,
      shippingCost: 15000,
      total: 393000,
      status: OrderStatus.menunggu,
      customerName: 'Vanya',
      customerPhone: '081234567890',
      shippingAddress: 'Jl. Melati No. 12, Bandung',
      paymentMethod: 'Transfer Manual',
      note: 'Tolong bubble wrap',
    );

void main() {
  group('Checkout → Firestore orders', () {
    test('dokumen checkout memenuhi syarat Rules dan terbaca admin', () {
      final data = dataCheckoutFirestore(
        order: _order(),
        uid: 'uid-vanya',
        docId: 'doc-123',
      );

      expect(data['id_pengguna'], 'uid-vanya');
      expect(data['status'], statusMenunggu);
      expect(data['id_pesanan'], 'doc-123');
      expect(data['total_harga'], 393000);
      expect(data['nama_pelanggan'], 'Vanya');
      expect(data['items'], hasLength(1));

      // Admin memakai PesananFirestore.fromMap pada streamSemuaPesanan().
      final admin = PesananFirestore.fromMap(data, docId: 'doc-123');
      expect(admin.namaCase, contains('Caca Clear Shield Pro Max'));
      expect(admin.totalHarga, 393000);
      expect(admin.status, statusMenunggu);
      expect(admin.namaPelanggan, 'Vanya');
    });

    test('beberapa item digabung dan ongkir ikut total', () {
      final order = _order().copyWith();
      final duaItem = OrderModel(
        id: order.id,
        orderDate: order.orderDate,
        items: [
          ...order.items,
          const OrderItem(
            caseId: 'c002',
            caseName: 'Caca Matte Armor',
            price: 175000,
            quantity: 1,
            forIphoneModelName: 'iPhone 15',
          ),
        ],
        subtotal: 553000,
        shippingCost: 15000,
        total: 568000,
        status: OrderStatus.menunggu,
        customerName: 'Vanya',
        customerPhone: '081234567890',
        shippingAddress: 'Bandung',
        paymentMethod: 'COD',
      );

      final data = dataCheckoutFirestore(
        order: duaItem,
        uid: 'uid-vanya',
        docId: 'doc-456',
      );
      expect(data['jumlah'], 3);
      expect(data['nama_case'], contains('Caca Matte Armor'));
      expect(data['nama_model_iphone'], contains('iPhone 15'));
      expect(data['total_harga'], 568000);
    });

    test('round-trip dokumen Firestore kembali jadi OrderModel', () {
      final asli = _order();
      final data = dataCheckoutFirestore(
        order: asli,
        uid: 'uid-vanya',
        docId: 'doc-789',
      )..['dibuat_pada'] = asli.orderDate.toIso8601String();

      final hasil = orderDariFirestore(data, 'doc-789');
      expect(hasil.id, 'doc-789');
      expect(hasil.status, OrderStatus.menunggu);
      expect(hasil.items.single.quantity, 2);
      expect(hasil.total, asli.total);
      expect(hasil.customerName, 'Vanya');
      expect(hasil.shippingAddress, 'Jl. Melati No. 12, Bandung');
    });

    test('dokumen lama tanpa items tetap terbaca', () {
      final lama = <String, dynamic>{
        'id_pengguna': 'uid-lama',
        'nama_case': 'Case lama',
        'nama_model_iphone': 'iPhone 13',
        'harga_satuan': 150000,
        'jumlah': 1,
        'total_harga': 150000,
        'status': 'Diproses',
        'dibuat_pada': '2026-11-20T10:00:00',
      };
      final hasil = orderDariFirestore(lama, 'lama-1');
      expect(hasil.items, hasLength(1));
      expect(hasil.items.single.caseName, 'Case lama');
      expect(hasil.status, OrderStatus.diproses);
      expect(hasil.total, 150000);
    });

    test('fromLabel mengenali semua status Firestore', () {
      expect(OrderStatus.fromLabel('Menunggu'), OrderStatus.menunggu);
      expect(OrderStatus.fromLabel('Diproses'), OrderStatus.diproses);
      expect(OrderStatus.fromLabel('Dikirim'), OrderStatus.dikirim);
      expect(OrderStatus.fromLabel('Selesai'), OrderStatus.selesai);
      expect(OrderStatus.fromLabel('Dibatalkan'), OrderStatus.dibatalkan);
    });
  });

  test('checkout mode lokal mengurangi stok produk', () async {
    final products = ProductProvider(MockProductRepository());
    await products.loadInitialData();
    final sebelum = products.caseById('c001')!.stock;

    await products.kurangiStokLokal([_item()]);

    expect(products.caseById('c001')!.stock, sebelum - 2);
  });

  test('pesanan checkout masuk daftar dengan status Menunggu', () async {
    final orders = OrderProvider(MockOrderRepository());
    final dibuat = await orders.createOrder(
      cartItems: [_item()],
      shippingCost: 15000,
      customerName: 'Vanya',
      customerPhone: '081234567890',
      shippingAddress: 'Bandung',
      paymentMethod: 'Transfer Manual',
    );

    expect(dibuat.status, OrderStatus.menunggu);
    expect(orders.orders.any((o) => o.id == dibuat.id), isTrue);
    expect(orders.byStatus(OrderStatus.menunggu), isNotEmpty);
    expect(daftarStatusAdmin, contains(statusMenunggu));
  });
}
