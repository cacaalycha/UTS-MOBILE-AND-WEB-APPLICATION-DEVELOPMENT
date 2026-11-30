import 'dart:async';

import '../data/data_simulasi.dart';
import 'layanan_data.dart';

/// Implementasi [LayananData] berbasis memori untuk **widget test**.
///
/// Padanan `class LayananMemori` pada modul Minggu 10. Tidak mengimpor
/// Firebase sama sekali, sehingga `flutter test` tetap cepat dan hijau tanpa
/// project Firebase (lihat "Masalah umum → Widget test gagal karena Firebase").
///
/// Seluruh [Stream] bersifat broadcast dan selalu mengirim nilai terkini
/// begitu ada subscriber, mirip perilaku `.snapshots()` Firestore.
class LayananMemori implements LayananData {
  // ignore: prefer_initializing_formals
  LayananMemori({String uid = 'uid-uji'}) : _uid = uid;

  String _uid;
  bool _ditutup = false;

  /// Aktifkan untuk menguji keadaan `snapshot.hasError` pada StreamBuilder.
  bool simulasiError = false;

  final Map<String, PenggunaFirestore> _pengguna = {};
  final List<CaseKatalog> _cases = [];
  final List<PesananFirestore> _pesanan = [];

  final StreamController<PenggunaFirestore?> _profilController =
      StreamController<PenggunaFirestore?>.broadcast();
  final StreamController<List<CaseKatalog>> _caseController =
      StreamController<List<CaseKatalog>>.broadcast();
  final StreamController<List<PesananFirestore>> _pesananController =
      StreamController<List<PesananFirestore>>.broadcast();

  /// Mengganti pengguna aktif — dipakai untuk menguji isolasi antar akun.
  void gantiPengguna(String uid) {
    _uid = uid;
    _kirimProfil();
    _kirimPesanan();
  }

  String get uidSaatIni => _uid;

  List<CaseKatalog> get casesTersimpan => List.unmodifiable(_cases);
  List<PesananFirestore> get pesananTersimpan => List.unmodifiable(_pesanan);
  Map<String, PenggunaFirestore> get penggunaTersimpan =>
      Map.unmodifiable(_pengguna);

  // -------------------------------------------------------------------------
  // Stream: kirim snapshot awal lalu dengarkan perubahan berikutnya.
  // -------------------------------------------------------------------------

  Stream<T> _aliran<T>(T awal, Stream<T> perubahan) async* {
    if (simulasiError) {
      throw StateError('Simulasi gangguan koneksi Firestore.');
    }
    yield awal;
    yield* perubahan;
  }

  @override
  Stream<PenggunaFirestore?> streamProfilSaya() => _aliran(
        _pengguna[_uid],
        _profilController.stream,
      );

  @override
  Stream<List<CaseKatalog>> streamDaftarCase() => _aliran(
        List<CaseKatalog>.unmodifiable(_cases),
        _caseController.stream,
      );

  @override
  Stream<List<PesananFirestore>> streamSemuaPesanan() => _aliran(
        List<PesananFirestore>.unmodifiable(_pesanan),
        _pesananController.stream.map((_) => List<PesananFirestore>.unmodifiable(_pesanan)),
      );

  @override
  Future<void> ubahStatusPesanan(String idPesanan, String status) async {
    final statusBersih = status.trim();
    if (!daftarStatusAdmin.contains(statusBersih)) {
      throw OperasiDitolakException('Status "$status" tidak dikenal.');
    }
    final index = _pesanan.indexWhere((item) => item.idPesanan == idPesanan);
    if (index == -1) {
      throw const OperasiDitolakException('Pesanan tidak ditemukan.');
    }
    final lama = _pesanan[index];
    _pesanan[index] = PesananFirestore(
      idPesanan: lama.idPesanan,
      idPengguna: lama.idPengguna,
      idCase: lama.idCase,
      namaCase: lama.namaCase,
      namaModelIphone: lama.namaModelIphone,
      jumlah: lama.jumlah,
      hargaSatuan: lama.hargaSatuan,
      totalHarga: lama.totalHarga,
      tanggal: lama.tanggal,
      jam: lama.jam,
      status: statusBersih,
      catatan: lama.catatan,
      dibuatPada: lama.dibuatPada,
      diubahPada: DateTime.now(),
    );
    _kirimPesanan();
  }

  @override
  Stream<List<PesananFirestore>> streamPesananSaya() => _aliran(
        _pesananSaya(),
        _pesananController.stream,
      );

  List<PesananFirestore> _pesananSaya() {
    final daftar = _pesanan
        .where((item) => item.idPengguna == _uid)
        .toList()
      ..sort(
        (a, b) => (b.dibuatPada ?? DateTime(0))
            .compareTo(a.dibuatPada ?? DateTime(0)),
      );
    return List.unmodifiable(daftar);
  }

  void _kirimProfil() {
    if (!_ditutup && !_profilController.isClosed) {
      _profilController.add(_pengguna[_uid]);
    }
  }

  void _kirimCase() {
    if (!_ditutup && !_caseController.isClosed) {
      _caseController.add(List<CaseKatalog>.unmodifiable(_cases));
    }
  }

  void _kirimPesanan() {
    if (!_ditutup && !_pesananController.isClosed) {
      _pesananController.add(_pesananSaya());
    }
  }

  // -------------------------------------------------------------------------
  // Operasi tulis (Create + Read) sesuai batas Minggu 10.
  // -------------------------------------------------------------------------

  @override
  Future<void> simpanPenggunaSaatLogin({
    required String uid,
    required String email,
    String? namaLengkap,
  }) async {
    if (_pengguna.containsKey(uid)) return; // idempoten
    final namaBersih = (namaLengkap ?? '').trim();
    _pengguna[uid] = PenggunaFirestore(
      idPengguna: uid,
      namaLengkap: namaBersih.isNotEmpty ? namaBersih : email.split('@').first,
      email: email,
      dibuatPada: DateTime.now(),
    );
    _kirimProfil();
  }

  @override
  Future<void> ubahProfilSaya({
    required String namaLengkap,
    required String nomorTelepon,
  }) async {
    final lama = _pengguna[_uid];
    if (lama == null) {
      throw const OperasiDitolakException('Profil belum dibuat.');
    }
    final bersih = namaLengkap.trim();
    if (bersih.isEmpty) {
      throw const OperasiDitolakException('Nama lengkap tidak boleh kosong.');
    }
    _pengguna[_uid] = PenggunaFirestore(
      idPengguna: lama.idPengguna,
      namaLengkap: bersih,
      email: lama.email,
      nomorTelepon: nomorTelepon.trim(),
      peran: lama.peran,
      dibuatPada: lama.dibuatPada,
    );
    _kirimProfil();
  }

  @override
  Future<void> isiCaseAwalJikaKosong() async {
    if (_cases.isNotEmpty) return;
    _cases.addAll(daftarCaseAwal);
    _kirimCase();
  }

  @override
  Future<CaseKatalog> tambahCase(CaseKatalog caseItem) async {
    if (_cases.any((item) => item.idCase == caseItem.idCase)) {
      throw const OperasiDitolakException(
        'ID case sudah digunakan.',
      );
    }
    _cases.add(caseItem);
    _kirimCase();
    return caseItem;
  }

  @override
  Future<CaseKatalog> ubahCase(CaseKatalog caseItem) async {
    final index = _cases.indexWhere((item) => item.idCase == caseItem.idCase);
    if (index == -1) {
      throw const OperasiDitolakException('Case tidak ditemukan.');
    }
    final lama = _cases[index];
    final hasil = CaseKatalog(
      idCase: lama.idCase,
      namaCase: caseItem.namaCase,
      brand: caseItem.brand,
      harga: caseItem.harga,
      stok: caseItem.stok,
      material: caseItem.material,
      fitur: caseItem.fitur,
      modelKompatibel: caseItem.modelKompatibel,
      kategori: caseItem.kategori,
      status: caseItem.status,
      dibuatPada: lama.dibuatPada,
      cameraCutoutType: caseItem.cameraCutoutType,
      deskripsi: caseItem.deskripsi,
      rating: caseItem.rating,
      gambarUrl: caseItem.gambarUrl,
    );
    _cases[index] = hasil;
    _kirimCase();
    return hasil;
  }

  @override
  Future<void> hapusCase(String idCase) async {
    final sebelum = _cases.length;
    _cases.removeWhere((item) => item.idCase == idCase);
    if (_cases.length == sebelum) {
      throw const OperasiDitolakException('Case tidak ditemukan.');
    }
    _kirimCase();
  }

  @override
  Future<PesananFirestore> tambahPesanan({
    required CaseKatalog caseItem,
    required String namaModelIphone,
    required int jumlah,
    required String tanggal,
    required String jam,
    String catatan = '',
  }) async {
    if (adaBentrokPesanan(
      daftar: _pesanan.where((item) => item.idPengguna == _uid),
      idCase: caseItem.idCase,
      tanggal: tanggal,
      jam: jam,
    )) {
      throw PesananBentrokException(
        pesanBentrok(
          namaCase: caseItem.namaCase,
          tanggal: tanggal,
          jam: jam,
        ),
      );
    }

    final sekarang = DateTime.now();
    final pesanan = PesananFirestore(
      idPesanan: 'ORD-M10-${_pesanan.length + 1}',
      idPengguna: _uid,
      idCase: caseItem.idCase,
      namaCase: caseItem.namaCase,
      namaModelIphone: namaModelIphone,
      jumlah: jumlah,
      hargaSatuan: caseItem.harga,
      totalHarga: caseItem.harga * jumlah,
      tanggal: tanggal,
      jam: jam,
      catatan: catatan,
      dibuatPada: sekarang,
    );
    _pesanan.add(pesanan);
    _kirimPesanan();
    return pesanan;
  }

  @override
  Future<PesananFirestore> ubahPesanan({
    required String idPesanan,
    required CaseKatalog caseItem,
    required String namaModelIphone,
    required int jumlah,
    required String tanggal,
    required String jam,
    String catatan = '',
  }) async {
    final index = _pesanan.indexWhere((item) => item.idPesanan == idPesanan);
    if (index == -1) {
      throw const OperasiDitolakException('Pesanan tidak ditemukan.');
    }

    final lama = _pesanan[index];
    pastikanBolehDiubah(data: lama.toMap(), uidAktif: _uid, aksi: 'ubah');

    if (adaBentrokPesanan(
      daftar: _pesanan.where((item) => item.idPengguna == _uid),
      idCase: caseItem.idCase,
      tanggal: tanggal,
      jam: jam,
      abaikanId: idPesanan,
    )) {
      throw PesananBentrokException(
        pesanBentrok(
          namaCase: caseItem.namaCase,
          tanggal: tanggal,
          jam: jam,
        ),
      );
    }

    final hasil = PesananFirestore(
      idPesanan: lama.idPesanan,
      idPengguna: lama.idPengguna,
      idCase: caseItem.idCase,
      namaCase: caseItem.namaCase,
      namaModelIphone: namaModelIphone,
      jumlah: jumlah,
      hargaSatuan: caseItem.harga,
      totalHarga: caseItem.harga * jumlah,
      tanggal: tanggal,
      jam: jam,
      status: lama.status,
      catatan: catatan,
      dibuatPada: lama.dibuatPada,
      diubahPada: DateTime.now(),
    );
    _pesanan[index] = hasil;
    _kirimPesanan();
    return hasil;
  }

  @override
  Future<void> hapusPesanan(String idPesanan) async {
    final index = _pesanan.indexWhere((item) => item.idPesanan == idPesanan);
    if (index == -1) {
      throw const OperasiDitolakException('Pesanan tidak ditemukan.');
    }

    pastikanBolehDiubah(
      data: _pesanan[index].toMap(),
      uidAktif: _uid,
      aksi: 'hapus',
    );

    _pesanan.removeAt(index);
    _kirimPesanan();
  }

  /// Hanya untuk keperluan test: menyuntik data awal tanpa menunggu seed.
  void isiUntukTest({
    Iterable<CaseKatalog>? cases,
    Iterable<PesananFirestore>? pesanan,
  }) {
    if (cases != null) {
      _cases
        ..clear()
        ..addAll(cases);
      _kirimCase();
    }
    if (pesanan != null) {
      _pesanan
        ..clear()
        ..addAll(pesanan);
      _kirimPesanan();
    }
  }

  @override
  void dispose() {
    _ditutup = true;
    _profilController.close();
    _caseController.close();
    _pesananController.close();
  }
}
