import 'package:go_router/go_router.dart';

import '../data/data_simulasi.dart';
import '../pages/admin/admin_dashboard_page.dart';
import '../pages/admin/admin_orders_page.dart';
import '../pages/admin/admin_product_form_page.dart';
import '../pages/admin/admin_products_page.dart';
import '../pages/auth/login_page.dart';
import '../pages/auth/register_page.dart';
import '../pages/cart/checkout_page.dart';
import '../pages/cart/keranjang_page.dart';
import '../pages/catalog/detail_case_page.dart';
import '../pages/catalog/katalog_page.dart';
import '../pages/home/beranda_page.dart';
import '../pages/minggu10/beranda_firestore_page.dart';
import '../pages/minggu10/daftar_case_page.dart';
import '../pages/minggu10/form_pesanan_page.dart';
import '../pages/minggu10/pesanan_saya_page.dart';
import '../pages/model/pilih_model_page.dart';
import '../pages/order/detail_pesanan_page.dart';
import '../pages/order/konfirmasi_page.dart';
import '../pages/order/pesanan_saya_page.dart';
import '../pages/profil/profil_page.dart';
import '../pages/profil/ubah_profil_page.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_status.dart';
import '../services/layanan_data.dart';
import '../widgets/layouts/app_shell.dart';

/// Membuat konfigurasi routing aplikasi.
///
/// [auth] dipakai sebagai `refreshListenable` agar redirect otomatis
/// dijalankan ulang saat status login berubah.
GoRouter createRouter(
  AuthProvider auth, {
  String initialLocation = '/login',
  bool firebaseMode = false,
  LayananData? layananMinggu10,
  FirestoreStatus? statusMinggu10,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: auth,
    redirect: (context, state) {
      final location = state.matchedLocation;

      // Mode Minggu 9/10: status login sudah dijaga `CekStatusLogin` di luar
      // router, jadi jangan pernah mengalihkan ke halaman login mock.
      // Peran berasal dari FIREBASE_ADMIN_EMAILS (bukan dari Firebase Auth).
      if (firebaseMode) {
        final isAuthPage = location == '/login' || location == '/register';
        final isAdminArea =
            location == '/admin' || location.startsWith('/admin/');
        final tujuanAwal = auth.isAdmin ? '/admin' : '/beranda';

        if (isAuthPage) return tujuanAwal;
        if (isAdminArea && !auth.isAdmin) return '/beranda';

        // Admin memakai shell admin (2 tab). Jangan biarkan admin membuka
        // shell pembeli (4 tab) karena AppShell memilih item navigasi
        // berdasarkan peran, bukan berdasarkan shell yang sedang aktif.
        if (auth.isAdmin) {
          const buyerRoots = [
            '/beranda',
            '/katalog',
            '/keranjang',
            '/pesanan',
          ];
          final isBuyerRoot = buyerRoots.any(
            (root) => location == root || location.startsWith('$root/detail'),
          );
          if (isBuyerRoot ||
              location == '/pilih-model' ||
              location == '/checkout') {
            return '/admin';
          }
        }
        return null;
      }

      final isAuthPage = location == '/login' || location == '/register';

      // Belum login → hanya boleh di halaman auth.
      if (!auth.isLoggedIn) {
        return isAuthPage ? null : '/login';
      }

      // Sudah login tapi masih di halaman auth → arahkan ke beranda peran.
      if (isAuthPage) {
        return auth.isAdmin ? '/admin' : '/beranda';
      }

      // Penjaga peran: admin tidak masuk halaman pembeli utama.
      const buyerRoots = ['/beranda', '/katalog', '/keranjang', '/pesanan'];
      if (auth.isAdmin) {
        final isBuyerRoot = buyerRoots.any(
          (root) => location == root || location.startsWith('$root/detail'),
        );
        if (isBuyerRoot || location == '/pilih-model' || location == '/checkout') {
          return '/admin';
        }
        return null;
      }

      // Pembeli tidak boleh masuk area admin.
      if (location.startsWith('/admin')) {
        return '/beranda';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),

      // ===== Shell pembeli =====
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/beranda',
                builder: (context, state) => BerandaPage(
                  tampilkanPintasanFirestore: firebaseMode,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/katalog',
                builder: (context, state) => const KatalogPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/keranjang',
                builder: (context, state) => const KeranjangPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/pesanan',
                builder: (context, state) => const PesananSayaPage(),
              ),
            ],
          ),
        ],
      ),

      // ===== Shell admin =====
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin',
                builder: (context, state) => AdminDashboardPage(
                  tampilkanPintasanFirestore: firebaseMode,
                  layanan: firebaseMode ? layananMinggu10 : null,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/produk',
                builder: (context, state) => const AdminProductsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/admin/pesanan',
                builder: (context, state) => AdminOrdersPage(
                  layanan: firebaseMode ? layananMinggu10 : null,
                ),
              ),
            ],
          ),
        ],
      ),

      // ===== Halaman di luar shell =====
      GoRoute(
        path: '/pilih-model',
        builder: (context, state) => const PilihModelPage(),
      ),
      GoRoute(
        path: '/katalog/detail/:id',
        builder: (context, state) =>
            DetailCasePage(caseId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/checkout',
        builder: (context, state) =>
            CheckoutPage(kurangiStokLokal: !firebaseMode),
      ),
      GoRoute(
        path: '/konfirmasi/:orderId',
        builder: (context, state) =>
            KonfirmasiPage(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/pesanan/:orderId',
        builder: (context, state) =>
            DetailPesananPage(orderId: state.pathParameters['orderId']!),
      ),
      GoRoute(
        path: '/profil',
        builder: (context, state) => ProfilPage(
          layanan: firebaseMode ? layananMinggu10 : null,
        ),
      ),
      GoRoute(
        path: '/ubah-profil',
        builder: (context, state) => UbahProfilPage(
          layanan: layananMinggu10!,
        ),
      ),
      GoRoute(
        path: '/admin/produk/form',
        builder: (context, state) =>
            AdminProductFormPage(caseId: state.uri.queryParameters['id']),
      ),

      // ===== Praktikum Minggu 10 — Cloud Firestore (Create + Read) =====
      // Rute di luar shell agar tidak mengubah jumlah branch navigasi UTS.
      GoRoute(
        path: '/firestore',
        builder: (context, state) => BerandaFirestorePage(
          layanan: layananMinggu10,
          status: statusMinggu10,
          namaCadangan: auth.user?.name ?? 'Pengguna',
        ),
      ),
      GoRoute(
        path: '/firestore/case',
        builder: (context, state) =>
            DaftarCasePage(layanan: layananMinggu10),
      ),
      GoRoute(
        path: '/firestore/form',
        builder: (context, state) => FormPesananPage(
          layanan: layananMinggu10,
          // Dikirim PesananSayaFirestorePage lewat context.push(extra: ...)
          // saat menu Ubah dipilih. Null = mode tambah.
          pesananAwal: state.extra is PesananFirestore
              ? state.extra as PesananFirestore
              : null,
        ),
      ),
      GoRoute(
        path: '/firestore/pesanan',
        builder: (context, state) =>
            PesananSayaFirestorePage(layanan: layananMinggu10),
      ),
    ],
  );
}
