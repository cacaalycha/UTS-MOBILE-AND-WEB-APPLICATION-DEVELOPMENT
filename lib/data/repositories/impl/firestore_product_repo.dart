import '../../../data/data_simulasi.dart';
import '../../../models/case_model.dart';
import '../../../models/iphone_model.dart';
import '../../../services/layanan_data.dart';
import '../product_repository.dart';
import 'mock_product_repo.dart';

/// Implementasi [ProductRepository] yang menyimpan `cases` di **Cloud Firestore**.
///
/// Halaman admin tetap memakai [CaseModel] (model UTS), sedangkan praktikum
/// Minggu 10/11 memakai [CaseKatalog] dengan field berbahasa Indonesia. Repository
/// ini menjadi jembatan keduanya, sehingga perubahan produk dari halaman admin
/// benar-benar tersimpan dan tampil kembali setelah refresh.
///
/// Daftar model iPhone tetap diambil dari mock karena data perangkat bersifat
/// statis dan bukan bagian dari praktikum Firestore.
class FirestoreProductRepository implements ProductRepository {
  FirestoreProductRepository(
    this._layanan, {
    ProductRepository? fallback,
  }) : _fallback = fallback ?? MockProductRepository();

  final LayananData _layanan;
  final ProductRepository _fallback;

  @override
  Future<List<IphoneModel>> getIphones() => _fallback.getIphones();

  @override
  Future<IphoneModel?> getIphoneById(String id) => _fallback.getIphoneById(id);

  @override
  Future<List<CaseModel>> getCases() async {
    final daftar = await _layanan.streamDaftarCase().first;
    return daftar.map(_keCaseModel).toList(growable: false);
  }

  @override
  Future<CaseModel?> getCaseById(String id) async {
    final daftar = await getCases();
    for (final item in daftar) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  Future<List<CaseModel>> getCompatibleCases(IphoneModel device) async {
    final daftar = await getCases();
    return daftar.where((item) => item.isCompatibleWith(device)).toList();
  }

  @override
  Future<void> saveCase(CaseModel caseItem) async {
    final ada = await getCaseById(caseItem.id) != null;
    final data = _keCaseKatalog(caseItem);
    if (ada) {
      await _layanan.ubahCase(data);
    } else {
      await _layanan.tambahCase(data);
    }
  }

  @override
  Future<void> deleteCase(String id) => _layanan.hapusCase(id);

  CaseModel _keCaseModel(CaseKatalog item) => CaseModel(
        id: item.idCase,
        name: item.namaCase,
        brand: item.brand,
        price: item.harga,
        stock: item.stok,
        material: item.material,
        features: item.fitur,
        compatibleModelIds: item.modelKompatibel,
        cameraCutoutType: item.cameraCutoutType,
        category: item.kategori,
        imageUrl: item.gambarUrl,
        description: item.deskripsi,
        rating: item.rating,
      );

  CaseKatalog _keCaseKatalog(CaseModel item) => CaseKatalog(
        idCase: item.id,
        namaCase: item.name,
        brand: item.brand,
        harga: item.price,
        stok: item.stock,
        material: item.material,
        fitur: item.features,
        modelKompatibel: item.compatibleModelIds,
        kategori: item.category,
        status: item.stock > 0 ? 'Tersedia' : 'Habis',
        cameraCutoutType: item.cameraCutoutType,
        deskripsi: item.description,
        rating: item.rating,
        gambarUrl: item.imageUrl,
      );
}
