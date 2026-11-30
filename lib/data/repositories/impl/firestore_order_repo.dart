import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;

import '../../../models/order_model.dart';
import '../order_repository.dart';
import 'firestore_order_mapper.dart';

/// Penyimpanan pesanan yang benar-benar memakai koleksi `orders` Firestore.
///
/// Dipakai menggantikan [MockOrderRepository] saat aplikasi berjalan dengan
/// Firebase. Sebelumnya checkout hanya menulis ke memori, sehingga pesanan
/// pelanggan tidak pernah muncul di halaman Kelola Pesanan admin.
class FirestoreOrderRepository implements OrderRepository {
  FirestoreOrderRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _orders =>
      _db.collection('orders');

  @override
  Future<List<OrderModel>> getOrders() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const <OrderModel>[];

    final snap = await _orders.where('id_pengguna', isEqualTo: uid).get();
    final daftar = snap.docs
        .map((doc) => orderDariFirestore(doc.data(), doc.id))
        .toList()
      ..sort((a, b) => b.orderDate.compareTo(a.orderDate));
    return daftar;
  }

  @override
  Future<OrderModel> createOrder(OrderModel order) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      throw StateError('Pengguna belum login. Pesanan tidak dapat disimpan.');
    }

    // ID dokumen dibuat Firestore (bukan ORD-... lokal) agar dua pelanggan
    // yang checkout bersamaan tidak saling menimpa.
    final doc = _orders.doc();

    // Satu transaksi: cek stok → tulis pesanan → kurangi stok.
    // Bila stok tidak cukup, seluruh operasi dibatalkan (tidak ada order
    // yang tersimpan tanpa stok yang berkurang).
    final jumlahPerCase = <DocumentReference<Map<String, dynamic>>, int>{};
    for (final item in order.items) {
      if (item.caseId.isEmpty) continue;
      final ref = _db.collection('cases').doc(item.caseId);
      jumlahPerCase[ref] = (jumlahPerCase[ref] ?? 0) + item.quantity;
    }

    await _db.runTransaction((transaction) async {
      final entri = jumlahPerCase.entries.toList();
      final snapshot = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final e in entri) {
        snapshot.add(await transaction.get(e.key));
      }

      for (var i = 0; i < entri.length; i++) {
        if (!snapshot[i].exists) {
          throw StateError(
            'Produk ${entri[i].key.id} tidak ditemukan. Silakan refresh katalog.',
          );
        }
        final data = snapshot[i].data() ?? <String, dynamic>{};
        final stok = (data['stok'] as num?)?.toInt() ?? 0;
        final diminta = entri[i].value;
        if (stok < diminta) {
          final nama = (data['nama_case'] as String?) ?? entri[i].key.id;
          throw StateError(
            'Stok $nama tidak cukup (ternyata $stok, diminta $diminta).',
          );
        }
      }

      transaction.set(doc, <String, dynamic>{
        ...dataCheckoutFirestore(order: order, uid: uid, docId: doc.id),
        'dibuat_pada': FieldValue.serverTimestamp(),
      });

      for (final e in entri) {
        transaction.update(
          e.key,
          <String, dynamic>{'stok': FieldValue.increment(-e.value)},
        );
      }
    });

    return order.copyWith(id: doc.id);
  }

  @override
  Future<OrderModel?> getOrderById(String id) async {
    final snap = await _orders.doc(id).get();
    if (!snap.exists || snap.data() == null) return null;
    return orderDariFirestore(snap.data()!, snap.id);
  }

  @override
  Future<void> updateStatus(String orderId, OrderStatus status) async {
    await _orders.doc(orderId).update(<String, dynamic>{
      'status': status.label,
      'diubah_pada': FieldValue.serverTimestamp(),
    });
  }
}
