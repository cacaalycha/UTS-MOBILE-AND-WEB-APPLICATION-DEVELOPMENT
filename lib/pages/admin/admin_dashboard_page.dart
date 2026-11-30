import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/utils/validators.dart';
import '../../data/data_simulasi.dart';
import '../../providers/auth_provider.dart';
import '../../providers/order_provider.dart';
import '../../providers/product_provider.dart';
import '../../services/layanan_data.dart';
import '../../widgets/components/buttons.dart';
import '../../widgets/components/section_header.dart';

/// Halaman Dashboard Admin.
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({
    super.key,
    this.tampilkanPintasanFirestore = false,
  });

  /// Hanya aktif pada mode Firebase, karena halaman Minggu 10 membutuhkan
  /// `Provider<LayananData>` yang tidak disediakan oleh mode mock UTS.
  final bool tampilkanPintasanFirestore;

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final orders = context.watch<OrderProvider>();
    final auth = context.watch<AuthProvider>();
    final isWide = MediaQuery.sizeOf(context).width >= 700;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Admin'),
        actions: [
          IconButton(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Keluar',
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${auth.user?.name ?? 'Admin'}',
                    style: AppTypography.title.copyWith(fontSize: 28),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ringkasan katalog dan pesanan toko.',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 900
                          ? 4
                          : constraints.maxWidth >= 560
                          ? 2
                          : 1;
                      final cards = [
                        _StatCard(
                          label: 'Total produk',
                          value: '${products.totalProducts}',
                          icon: Icons.inventory_2_outlined,
                          color: AppColors.primaryDark,
                        ),
                        _StatCard(
                          label: 'Total stok',
                          value: '${products.totalStock}',
                          icon: Icons.warehouse_outlined,
                          color: AppColors.success,
                        ),
                        _StatCard(
                          label: 'Stok menipis',
                          value: '${products.lowStockCount}',
                          icon: Icons.warning_amber_rounded,
                          color: AppColors.pending,
                        ),
                        _StatCard(
                          label: 'Stok habis',
                          value: '${products.outOfStockCount}',
                          icon: Icons.remove_shopping_cart_outlined,
                          color: AppColors.error,
                        ),
                      ];
                      final width = columns == 1
                          ? constraints.maxWidth
                          : (constraints.maxWidth -
                                    AppSpacing.sm * (columns - 1)) /
                                columns;
                      return Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          for (final card in cards)
                            SizedBox(width: width, child: card),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SectionHeader(
                    title: 'Pesanan terbaru',
                    subtitle: '${orders.orders.length} pesanan tercatat',
                    actionLabel: 'Kelola produk',
                    onAction: () => context.go('/admin/produk'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (orders.orders.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusMd,
                        ),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'Belum ada pesanan masuk.',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    for (final order in orders.orders.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusMd,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      order.id,
                                      style: AppTypography.caption.copyWith(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      '${order.customerName} · '
                                      '${order.totalQuantity} item',
                                      style: AppTypography.caption.copyWith(
                                        fontSize: 14,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isWide)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    right: AppSpacing.sm,
                                  ),
                                  child: Text(
                                    order.status.label,
                                    style: AppTypography.caption.copyWith(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              IconButton(
                                onPressed: () =>
                                    context.push('/pesanan/${order.id}'),
                                icon: const Icon(
                                  Icons.visibility_outlined,
                                  size: 20,
                                ),
                                tooltip: 'Lihat detail',
                              ),
                            ],
                          ),
                        ),
                      ),
                  if (tampilkanPintasanFirestore) ...[
                    const SizedBox(height: AppSpacing.md),
                    const SectionHeader(
                      title: 'Pesanan Firestore',
                      subtitle: 'Real-time dari collection orders · ubah status',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    const _PesananFirestoreAdmin(),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  PrimaryButton(
                    label: 'Tambah Produk Baru',
                    icon: Icons.add_rounded,
                    onPressed: () => context.push('/admin/produk/form'),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SecondaryButton(
                    label: 'Kelola Pesanan',
                    icon: Icons.receipt_long_outlined,
                    onPressed: () => context.go('/admin/pesanan'),
                  ),
                  if (tampilkanPintasanFirestore) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SecondaryButton(
                      label: 'Praktikum Minggu 10 — Firestore',
                      icon: Icons.cloud_outlined,
                      onPressed: () => context.go('/firestore'),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    tampilkanPintasanFirestore
                        ? 'Mode Firebase: produk dan pesanan dibaca dari '
                            'Firestore. Gunakan menu status untuk memproses '
                            'pesanan pembeli.'
                        : 'Mode prototipe UTS: ringkasan ini memakai data mock '
                            'yang hanya berlaku selama aplikasi berjalan.',
                    style: AppTypography.caption.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar akun?'),
        content: const Text('Kamu akan kembali ke halaman login.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
      if (context.mounted) context.go('/login');
    }
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.title.copyWith(fontSize: 28),
          ),
          Text(
            label,
            style: AppTypography.caption.copyWith(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Daftar pesanan nyata dari collection `orders` untuk panel admin.
class _PesananFirestoreAdmin extends StatelessWidget {
  const _PesananFirestoreAdmin();

  @override
  Widget build(BuildContext context) {
    final layanan = context.read<LayananData>();

    return StreamBuilder<List<PesananFirestore>>(
      stream: layanan.streamSemuaPesanan(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Gagal memuat pesanan Firestore: ${snapshot.error}',
              style: AppTypography.caption.copyWith(color: AppColors.error),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final daftar = snapshot.data!;
        if (daftar.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Belum ada pesanan di Firestore. Pesanan dari Vanya akan muncul di sini.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          );
        }

        return Column(
          children: [
            for (final pesanan in daftar.take(8))
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${pesanan.namaCase} · ${pesanan.namaModelIphone}',
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          formatRupiah(pesanan.totalHarga),
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${pesanan.idPengguna} · ${pesanan.tanggal} ${pesanan.jam}',
                          style: AppTypography.caption.copyWith(fontSize: 12),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySurface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            pesanan.status,
                            style: AppTypography.caption
                                .copyWith(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final status in daftarStatusAdmin)
                          if (status != pesanan.status)
                            TextButton(
                              onPressed: () =>
                                  _ubahStatus(context, layanan, pesanan, status),
                              child: Text(status),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Future<void> _ubahStatus(
    BuildContext context,
    LayananData layanan,
    PesananFirestore pesanan,
    String status,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await layanan.ubahStatusPesanan(pesanan.idPesanan, status);
      messenger.showSnackBar(
        SnackBar(content: Text('Pesanan ${pesanan.namaCase} → $status')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal mengubah status: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
}
