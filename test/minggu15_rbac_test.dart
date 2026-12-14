import 'package:case_iphone_caca/data/repositories/impl/mock_auth_repo.dart';
import 'package:case_iphone_caca/providers/auth_provider.dart';
import 'package:case_iphone_caca/utils/peran_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RBAC peran Firestore', () {
    test('mengenali hanya nilai peran admin', () {
      expect(peranFirestoreAdalahAdmin('admin'), isTrue);
      expect(peranFirestoreAdalahAdmin(' ADMIN '), isTrue);
      expect(peranFirestoreAdalahAdmin('pembeli'), isFalse);
      expect(peranFirestoreAdalahAdmin(null), isFalse);
      expect(peranFirestoreAdalahAdmin(''), isFalse);
    });

    test('peran users/{uid} menggantikan peran bootstrap di klien', () async {
      final auth = AuthProvider(MockAuthRepository());
      final masuk = await auth.login(
        email: 'pembeli@caca.test',
        password: '123456',
      );

      expect(masuk, isTrue);
      expect(auth.isAdmin, isFalse);

      // Admin ditetapkan lewat Firebase Console, lalu terbaca saat login.
      auth.terapkanPeranDariFirestore('admin');
      expect(auth.isAdmin, isTrue);
      expect(auth.user?.email, 'pembeli@caca.test');

      auth.terapkanPeranDariFirestore('pembeli');
      expect(auth.isAdmin, isFalse);
    });
  });
}
