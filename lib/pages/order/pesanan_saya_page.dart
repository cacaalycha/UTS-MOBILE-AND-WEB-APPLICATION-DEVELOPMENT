import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/utils/validators.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../widgets/components/badges.dart';
import '../../widgets/components/empty_state.dart';

/// Halaman Pesanan Saya (H7) dengan tab status.
class PesananSayaPage extends StatefulWidget {
  const PesananSayaPage({super.key, this.tampilkanPintasanFirestore = false});

  /// Mode Firebase: tampilkan pintasan ke pesanan yang tersimpan di Firestore.
  final bool tampilkanPintasanFirestore;

  @override
  State<PesananSayaPage> createState() => _PesananSayaPageState();
}

class _PesananSayaPageState extends State<PesananSayaPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pesanan Saya'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Semua'),
            Tab(text: 'Menunggu'),
            Tab(text: 'Diproses'),
            Tab(text: 'Dikirim'),
            Tab(text: 'Selesai'),
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              children: [
                if (widget.tampilkanPintasanFirestore)
                  _PintasanFirestorePesanan(),
                Expanded(
                  child: orderProvider.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _OrderList(orders: orderProvider.byStatus(null)),
                            _OrderList(
                              orders:
                                  orderProvider.byStatus(OrderStatus.menunggu),
                              emptyTitle: 'Belum ada pesanan menunggu',
                              emptyMessage:
                                  'Pesanan baru akan muncul di tab ini sampai admin memprosesnya.',
                            ),
                            _OrderList(
                              orders:
                                  orderProvider.byStatus(OrderStatus.diproses),
                              emptyTitle: 'Tidak ada pesanan diproses',
                              emptyMessage:
                                  'Semua pesananmu sudah selesai. Buat pesanan baru dari katalog.',
                            ),
                            _OrderList(
                              orders:
                                  orderProvider.byStatus(OrderStatus.dikirim),
                              emptyTitle: 'Belum ada pesanan dikirim',
                              emptyMessage:
                                  'Pesanan yang sudah dikirim akan muncul di tab ini.',
                            ),
                            _OrderList(
                              orders:
                                  orderProvider.byStatus(OrderStatus.selesai),
                              emptyTitle: 'Belum ada pesanan selesai',
                              emptyMessage:
                                  'Pesanan yang sudah selesai akan muncul di tab ini.',
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  const _OrderList({
    required this.orders,
    this.emptyTitle = 'Belum ada pesanan',
    this.emptyMessage =
        'Kamu belum memiliki pesanan. Mulai dari memilih case di katalog.',
  });

  final List<OrderModel> orders;
  final String emptyTitle;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return EmptyState(
        title: emptyTitle,
        message: emptyMessage,
        icon: Icons.receipt_long_outlined,
        actionLabel: 'Lihat katalog',
        onAction: () => context.go('/katalog'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) => _OrderCard(order: orders[index]),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final firstItem = order.items.isEmpty ? null : order.items.first;
    final extraCount = order.items.length - 1;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: () => context.push('/pesanan/${order.id}'),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.id,
                          style: AppTypography.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          _formatDate(order.orderDate),
                          style: AppTypography.caption.copyWith(
                            fontSize: 14,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(status: order.status),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Divider(),
              ),
              if (firstItem != null)
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: AppColors.placeholder,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusSm,
                        ),
                      ),
                      child: const Icon(
                        Icons.phone_iphone_rounded,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            firstItem.caseName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            '${firstItem.forIphoneModelName} · '
                            '${firstItem.quantity} item'
                            '${extraCount > 0 ? ' (+$extraCount lainnya)' : ''}',
                            style: AppTypography.caption.copyWith(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatRupiah(order.total),
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.xs),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => context.push('/pesanan/${order.id}'),
                  icon: const Icon(Icons.visibility_outlined, size: 18),
                  label: const Text('Lihat Detail'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year} · $hour:$minute';
  }
}

/// Pintasan ke pesanan yang tersimpan permanen di Firestore.
class _PintasanFirestorePesanan extends StatelessWidget {
  const _PintasanFirestorePesanan();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Material(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          onTap: () => context.push('/firestore/pesanan'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                const Icon(Icons.cloud_done_outlined,
                    color: AppColors.primaryDark),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pesanan Firestore',
                        style: AppTypography.caption
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Lihat pesanan asli yang bertahan setelah refresh.',
                        style: AppTypography.caption.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
