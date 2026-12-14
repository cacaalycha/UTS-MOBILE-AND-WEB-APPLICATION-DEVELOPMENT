import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/utils/validators.dart';
import '../../data/data_simulasi.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../../services/layanan_data.dart';

/// Dialog alasan wajib saat admin membatalkan pesanan (Minggu 15).
/// Mengembalikan `null` bila admin membatalkan dialog.
Future<String?> mintaAlasanPembatalan(
  BuildContext context, {
  required String namaCase,
}) async {
  final pengontrol = TextEditingController();
  final kunciForm = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Batalkan pesanan?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Pesanan $namaCase akan dibatalkan.'),
          const SizedBox(height: AppSpacing.sm),
          Form(
            key: kunciForm,
            child: TextFormField(
              key: const Key('field_alasan_pembatalan'),
              controller: pengontrol,
              maxLines: 3,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Alasan pembatalan',
                hintText: 'Minimal 5 karakter, cth: Stok habis',
                helperText: 'Alasan ini tampil di Pesanan Saya pelanggan.',
                border: OutlineInputBorder(),
              ),
              validator: (nilai) {
                final bersih = (nilai ?? '').trim();
                if (bersih.length < 5) return 'Alasan minimal 5 karakter';
                return null;
              },
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('tombol_konfirmasi_pembatalan'),
          onPressed: () {
            if (kunciForm.currentState?.validate() ?? false) {
              Navigator.pop(dialogContext, pengontrol.text.trim());
            }
          },
          child: const Text('Batalkan pesanan'),
        ),
      ],
    ),
  );
}

/// Halaman admin untuk mengelola pesanan: pencarian, filter status, dan ubah status.
///
/// Pada mode Firebase memakai `streamSemuaPesanan()` dari Firestore secara real-time.
/// Pada mode prototipe memakai [OrderProvider] dengan data simulasi.
class AdminOrdersPage extends StatefulWidget {
  const AdminOrdersPage({super.key, this.layanan});

  final LayananData? layanan;

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  final _cariController = TextEditingController();
  String _filterStatus = 'Semua';

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  bool _cocok(String teks) {
    final q = _cariController.text.trim().toLowerCase();
    return q.isEmpty || teks.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final layanan = widget.layanan;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Pesanan'),
        actions: [
          IconButton(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh data pesanan',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: TextField(
                    controller: _cariController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Cari pesanan',
                      hintText: 'Nomor, nama pelanggan, atau nama case',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _cariController.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _cariController.clear();
                                setState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                              tooltip: 'Hapus pencarian',
                            ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final status in <String>[
                        'Semua',
                        ...daftarStatusAdmin,
                      ])
                        ChoiceChip(
                          label: Text(status),
                          selected: _filterStatus == status,
                          onSelected: (_) =>
                              setState(() => _filterStatus = status),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Expanded(
                  child: layanan == null
                      ? _DaftarMock(
                          cocok: _cocok,
                          filterStatus: _filterStatus,
                        )
                      : _DaftarFirestore(
                          layanan: layanan,
                          cocok: _cocok,
                          filterStatus: _filterStatus,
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

class _DaftarFirestore extends StatefulWidget {
  const _DaftarFirestore({
    required this.layanan,
    required this.cocok,
    required this.filterStatus,
  });

  final LayananData layanan;
  final bool Function(String) cocok;
  final String filterStatus;

  @override
  State<_DaftarFirestore> createState() => _DaftarFirestoreState();
}

class _DaftarFirestoreState extends State<_DaftarFirestore> {
  int _percobaan = 0;

  void _cobaLagi() => setState(() => _percobaan++);

  @override
  Widget build(BuildContext context) {
    final layanan = widget.layanan;
    return StreamBuilder<List<PesananFirestore>>(
      key: ValueKey(_percobaan),
      stream: layanan.streamSemuaPesanan(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _Pesan(
            icon: Icons.cloud_off_outlined,
            teks: 'Gagal memuat pesanan: ${snapshot.error}',
            actionLabel: 'Coba Lagi',
            onAction: _cobaLagi,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final semua = snapshot.data!.where((p) {
          final lolosStatus = widget.filterStatus == 'Semua' ||
              p.status == widget.filterStatus;
          final teks =
              '${p.idPesanan} ${p.idPengguna} ${p.namaCase} '
              '${p.namaModelIphone} ${p.namaPelanggan} ${p.nomorTelepon}';
          return lolosStatus && widget.cocok(teks);
        }).toList();

        if (semua.isEmpty) {
          return const _Pesan(
            icon: Icons.receipt_long_outlined,
            teks: 'Belum ada pesanan masuk. Pesanan pelanggan akan muncul di sini secara realtime.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.sm),
          itemCount: semua.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
          itemBuilder: (context, index) {
            final p = semua[index];
            return _Kartu(
              judul: '${p.namaCase} · ${p.namaModelIphone}',
              subtitle:
                  '${p.idPesanan} · ${p.namaPelanggan.isEmpty ? p.idPengguna : p.namaPelanggan}\n'
                  '${p.idPengguna} · ${p.tanggal} ${p.jam} · ${p.jumlah} unit'
                  '${p.alasanPembatalan.isEmpty ? '' : '\nAlasan: ${p.alasanPembatalan}'}',
              total: formatRupiah(p.totalHarga),
              status: p.status,
              statuses: daftarStatusAdmin,
              onUbah: (status) async {
                String? alasan;
                if (status == statusDibatalkan) {
                  alasan = await mintaAlasanPembatalan(
                    context,
                    namaCase: p.namaCase,
                  );
                  if (alasan == null) return;
                }
                try {
                  await layanan.ubahStatusPesanan(
                    p.idPesanan,
                    status,
                    alasan: alasan,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          alasan == null
                              ? '${p.namaCase} → $status'
                              : '${p.namaCase} → $status · $alasan',
                        ),
                      ),
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    final ditolak = error.toString().contains(
                      'permission-denied',
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ditolak
                              ? 'Akses ditolak. Publish firestore.rules '
                                  'terbaru di Firebase Console, lalu coba lagi.'
                              : 'Gagal ubah status: $error',
                        ),
                        backgroundColor: AppColors.error,
                      ),
                    );
                  }
                }
              },
            );
          },
        );
      },
    );
  }
}

class _DaftarMock extends StatelessWidget {
  const _DaftarMock({required this.cocok, required this.filterStatus});

  final bool Function(String) cocok;
  final String filterStatus;

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrderProvider>();
    final semua = orders.orders.where((o) {
      final statusLabel = _label(o.status);
      final lolosStatus =
          filterStatus == 'Semua' || statusLabel == filterStatus;
      final namaCase = o.items.isEmpty ? 'Pesanan kosong' : o.items.first.caseName;
      final teks = '${o.id} ${o.customerName} $namaCase';
      return lolosStatus && cocok(teks);
    }).toList();

    if (semua.isEmpty) {
      return const _Pesan(
        icon: Icons.receipt_long_outlined,
        teks: 'Belum ada pesanan. Coba kata kunci atau filter lain.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: semua.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (context, index) {
        final o = semua[index];
        return _Kartu(
          judul: o.items.isEmpty ? 'Pesanan kosong' : o.items.first.caseName,
          subtitle:
              '${o.id} · ${o.customerName}\n${o.items.fold(0, (s, i) => s + i.quantity)} unit',
          total: formatRupiah(o.total),
          status: _label(o.status),
          statuses: daftarStatusAdmin,
          onUbah: (status) async {
            final enumStatus = _dariLabel(status);
            if (enumStatus == null) return;
            String? alasan;
            if (status == statusDibatalkan) {
              final namaCase =
                  o.items.isEmpty ? o.id : o.items.first.caseName;
              alasan = await mintaAlasanPembatalan(context, namaCase: namaCase);
              if (alasan == null) return;
            }
            await orders.updateStatus(o.id, enumStatus);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    alasan == null
                        ? '${o.id} → $status'
                        : '${o.id} → $status · $alasan',
                  ),
                ),
              );
            }
          },
        );
      },
    );
  }
}

String _label(OrderStatus status) => switch (status) {
      OrderStatus.menunggu => statusMenunggu,
      OrderStatus.diproses => statusDiproses,
      OrderStatus.dikirim => statusDikirim,
      OrderStatus.selesai => statusSelesai,
      OrderStatus.dibatalkan => statusDibatalkan,
    };

OrderStatus? _dariLabel(String label) => switch (label) {
      statusMenunggu => OrderStatus.menunggu,
      statusDiproses => OrderStatus.diproses,
      statusDikirim => OrderStatus.dikirim,
      statusSelesai => OrderStatus.selesai,
      statusDibatalkan => OrderStatus.dibatalkan,
      _ => null,
    };

class _Kartu extends StatelessWidget {
  const _Kartu({
    required this.judul,
    required this.subtitle,
    required this.total,
    required this.status,
    required this.statuses,
    required this.onUbah,
  });

  final String judul;
  final String subtitle;
  final String total;
  final String status;
  final List<String> statuses;
  final Future<void> Function(String) onUbah;

  @override
  Widget build(BuildContext context) {
    return Container(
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
                  judul,
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                total,
                style: AppTypography.caption.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.caption.copyWith(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(status, style: AppTypography.caption.copyWith(fontSize: 12)),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: statuses.contains(status) ? status : null,
                hint: const Text('Ubah status'),
                items: [
                  for (final s in statuses)
                    DropdownMenuItem<String>(value: s, child: Text(s)),
                ],
                onChanged: (s) {
                  if (s != null) onUbah(s);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan({
    required this.icon,
    required this.teks,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String teks;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: AppSpacing.sm),
            Text(
              teks,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                key: const Key('tombol_coba_lagi_pesanan'),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
