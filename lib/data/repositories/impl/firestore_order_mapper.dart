import '../../../data/data_simulasi.dart';
import '../../../models/order_model.dart';

/// Konversi murni (tanpa Firebase) antara [OrderModel] hasil checkout dan
/// dokumen `orders` di Firestore.
///
/// Field `nama_case`, `jumlah`, `total_harga`, `tanggal`, dan `jam` sengaja
/// tetap diisi supaya dokumen checkout juga terbaca oleh
/// `PesananFirestore.fromMap()` — sumber data halaman admin dan halaman
/// pesanan Firestore. Field `items`, `nama_pelanggan`, dll. adalah tambahan
/// agar detail checkout tidak hilang.

/// Dokumen Firestore untuk pesanan yang baru dibuat dari keranjang.
Map<String, dynamic> dataCheckoutFirestore({
  required OrderModel order,
  required String uid,
  required String docId,
}) {
  String dua(int nilai) => nilai.toString().padLeft(2, '0');

  final tanggal =
      '${order.orderDate.year}-${dua(order.orderDate.month)}-'
      '${dua(order.orderDate.day)}';
  final jam = '${dua(order.orderDate.hour)}:${dua(order.orderDate.minute)}';
  final jumlah = order.totalQuantity == 0 ? 1 : order.totalQuantity;

  final namaCase = order.items
      .map(
        (item) => item.quantity > 1
            ? '${item.caseName} ×${item.quantity}'
            : item.caseName,
      )
      .join(', ');
  final modelIphone = order.items
      .map((item) => item.forIphoneModelName)
      .toSet()
      .join(', ');

  final catatan = <String>[
    if (order.note.trim().isNotEmpty) order.note.trim(),
    'Penerima: ${order.customerName}',
    'Telepon: ${order.customerPhone}',
    'Alamat: ${order.shippingAddress}',
    'Pembayaran: ${order.paymentMethod}',
    'Ongkir: Rp${order.shippingCost.toStringAsFixed(0)}',
  ].join(' | ');

  return <String, dynamic>{
    'id_pesanan': docId,
    'id_pengguna': uid,
    'id_case': order.items.isEmpty ? '' : order.items.first.caseId,
    'nama_case': namaCase.isEmpty ? 'Pesanan case iPhone' : namaCase,
    'nama_model_iphone': modelIphone,
    'jumlah': jumlah,
    'harga_satuan': order.subtotal / jumlah,
    'total_harga': order.total,
    'tanggal': tanggal,
    'jam': jam,
    // Rules mengharuskan status awal Menunggu untuk create oleh pelanggan.
    'status': statusMenunggu,
    'catatan': catatan,
    'nama_pelanggan': order.customerName,
    'nomor_telepon': order.customerPhone,
    'alamat_pengiriman': order.shippingAddress,
    'metode_pembayaran': order.paymentMethod,
    'subtotal': order.subtotal,
    'ongkir': order.shippingCost,
    'items': order.items.map((item) => item.toMap()).toList(),
    'sumber': 'checkout',
  };
}

/// Membaca dokumen `orders` menjadi [OrderModel] untuk OrderProvider.
///
/// Dokumen dari form Firestore Minggu 10 tidak punya field `items`; untuk itu
/// dibuat satu item dari field denormalisasi lama agar tetap tampil.
OrderModel orderDariFirestore(Map<String, dynamic> data, String docId) {
  final items = <OrderItem>[];
  final rawItems = data['items'];

  if (rawItems is List) {
    for (final value in rawItems) {
      if (value is! Map) continue;
      final item = Map<String, dynamic>.from(value);
      items.add(
        OrderItem(
          caseId: (item['caseId'] as String?) ?? '',
          caseName: (item['caseName'] as String?) ?? '',
          price: ((item['price'] as num?) ?? 0).toDouble(),
          quantity: (item['quantity'] as num?)?.toInt() ?? 1,
          forIphoneModelName: (item['forIphoneModelName'] as String?) ?? '',
          imageUrl: item['imageUrl'] as String?,
        ),
      );
    }
  }

  if (items.isEmpty) {
    items.add(
      OrderItem(
        caseId: (data['id_case'] as String?) ?? '',
        caseName: (data['nama_case'] as String?) ?? '',
        price: ((data['harga_satuan'] as num?) ?? 0).toDouble(),
        quantity: (data['jumlah'] as num?)?.toInt() ?? 1,
        forIphoneModelName: (data['nama_model_iphone'] as String?) ?? '',
      ),
    );
  }

  final subtotal = (data['subtotal'] as num?)?.toDouble() ??
      items.fold<double>(0.0, (sum, item) => sum + item.lineTotal);
  final ongkir = (data['ongkir'] as num?)?.toDouble() ?? 0;
  final total =
      (data['total_harga'] as num?)?.toDouble() ?? subtotal + ongkir;

  return OrderModel(
    id: (data['id_pesanan'] as String?) ?? docId,
    orderDate: bacaWaktu(data['dibuat_pada']) ?? DateTime.now(),
    items: items,
    subtotal: subtotal,
    shippingCost: ongkir,
    total: total,
    status: OrderStatus.fromLabel(
      (data['status'] as String?) ?? statusMenunggu,
    ),
    customerName: (data['nama_pelanggan'] as String?) ?? '',
    customerPhone: (data['nomor_telepon'] as String?) ?? '',
    shippingAddress: (data['alamat_pengiriman'] as String?) ?? '',
    paymentMethod: (data['metode_pembayaran'] as String?) ?? '',
    note: (data['catatan'] as String?) ?? '',
    alasanPembatalan: (data['alasan_pembatalan'] as String?) ?? '',
  );
}
