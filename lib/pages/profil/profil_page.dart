import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../providers/auth_provider.dart';
import '../../services/layanan_data.dart';

/// Halaman profil pengguna.
///
/// Pada mode Firebase, seluruh data diambil real-time dari `users/{uid}` dan
/// jumlah pesanan dari `orders` milik uid tersebut. Pada mode prototipe,
/// halaman tetap bisa dibuka dengan data dari [AuthProvider].
class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key, this.layanan});

  /// Diisi router hanya saat mode Firebase aktif.
  final LayananData? layanan;

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  int _percobaan = 0;

  void _cobaLagi() => setState(() => _percobaan++);

  @override
  Widget build(BuildContext context) {
    final service = widget.layanan;
    if (service == null) return _ProfilMock();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        actions: [
          IconButton(
            onPressed: () => context.push('/ubah-profil'),
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Ubah profil',
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: StreamBuilder(
              key: ValueKey(_percobaan),
              stream: service.streamProfilSaya(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _Pesan(
                    ikon: Icons.cloud_off_outlined,
                    judul: 'Profil belum dapat dimuat',
                    detail: '${snapshot.error}',
                    actionLabel: 'Coba Lagi',
                    onAction: _cobaLagi,
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final profil = snapshot.data;
                if (profil == null) {
                  return const _Pesan(
                    ikon: Icons.person_off_outlined,
                    judul: 'Profil belum dibuat',
                    detail: 'Dokumen users/{uid} akan terbentuk saat login.',
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.primarySurface,
                        child: Text(
                          profil.namaTampil.isNotEmpty
                              ? profil.namaTampil[0].toUpperCase()
                              : '?',
                          style: AppTypography.title.copyWith(fontSize: 34),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        profil.namaTampil,
                        style: AppTypography.title.copyWith(fontSize: 26),
                      ),
                      const SizedBox(height: 4),
                      _BadgePeran(peran: profil.peran),
                      const SizedBox(height: AppSpacing.md),
                      _InfoBaris(ikon: Icons.mail_outline, label: 'Email', nilai: profil.email),
                      _InfoBaris(
                        ikon: Icons.phone_outlined,
                        label: 'Nomor telepon',
                        nilai: profil.nomorTelepon.isEmpty
                            ? '-'
                            : profil.nomorTelepon,
                      ),
                      _InfoBaris(
                        ikon: Icons.badge_outlined,
                        label: 'UID Firestore',
                        nilai: profil.idPengguna,
                      ),
                      _InfoBaris(
                        ikon: Icons.calendar_today_outlined,
                        label: 'Bergabung',
                        nilai: profil.dibuatPada == null
                            ? '-'
                            : '${profil.dibuatPada!.day}-'
                                '${profil.dibuatPada!.month}-'
                                '${profil.dibuatPada!.year}',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      StreamBuilder(
                        stream: service.streamPesananSaya(),
                        builder: (context, pesananSnapshot) {
                          final jumlah = pesananSnapshot.data?.length ?? 0;
                          return Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.primarySurface,
                              border: Border.all(color: AppColors.border),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.receipt_long_outlined,
                                    color: AppColors.primaryDark),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    'Total pesanan Anda',
                                    style: AppTypography.caption.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$jumlah',
                                  style: AppTypography.title
                                      .copyWith(fontSize: 24),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfilMock extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 46,
                  backgroundColor: AppColors.primarySurface,
                  child: Icon(Icons.person_outline, size: 44),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  user?.name ?? 'Pengguna',
                  style: AppTypography.title.copyWith(fontSize: 26),
                ),
                const SizedBox(height: AppSpacing.md),
                _InfoBaris(
                  ikon: Icons.mail_outline,
                  label: 'Email',
                  nilai: user?.email ?? '-',
                ),
                _InfoBaris(
                  ikon: Icons.phone_outlined,
                  label: 'Nomor telepon',
                  nilai: user?.phone ?? '-',
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Mode prototipe UTS memakai data simulasi.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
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

class _BadgePeran extends StatelessWidget {
  const _BadgePeran({required this.peran});

  final String peran;

  @override
  Widget build(BuildContext context) {
    final admin = peran.toLowerCase() == 'admin';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: admin ? AppColors.primarySurface : AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        admin ? 'ADMIN' : 'PELANGGAN',
        style: AppTypography.caption.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: admin ? AppColors.primaryDark : AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _InfoBaris extends StatelessWidget {
  const _InfoBaris({
    required this.ikon,
    required this.label,
    required this.nilai,
  });

  final IconData ikon;
  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        children: [
          Icon(ikon, color: AppColors.primaryDark, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.caption
                      .copyWith(fontSize: 12, color: AppColors.textSecondary),
                ),
                Text(
                  nilai,
                  style: AppTypography.caption.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan({
    required this.ikon,
    required this.judul,
    required this.detail,
    this.actionLabel,
    this.onAction,
  });

  final IconData ikon;
  final String judul;
  final String detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 48, color: AppColors.textSecondary),
          const SizedBox(height: AppSpacing.sm),
          Text(judul, style: AppTypography.subtitle),
          const SizedBox(height: 4),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              key: const Key('tombol_coba_lagi_profil'),
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
