import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/utils/validators.dart';
import '../../services/layanan_data.dart';

/// Halaman ubah profil pengguna (nama lengkap & nomor telepon).
///
/// Email dan peran sengaja tidak bisa diubah dari aplikasi supaya peran admin
/// tetap dikendalikan oleh `FIREBASE_ADMIN_EMAILS` dan Security Rules.
class UbahProfilPage extends StatefulWidget {
  const UbahProfilPage({super.key, required this.layanan});

  final LayananData layanan;

  @override
  State<UbahProfilPage> createState() => _UbahProfilPageState();
}

class _UbahProfilPageState extends State<UbahProfilPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _teleponController = TextEditingController();
  bool _siap = false;
  bool _menyimpan = false;

  @override
  void initState() {
    super.initState();
    _isiAwal();
  }

  Future<void> _isiAwal() async {
    final profil = await widget.layanan.streamProfilSaya().first;
    if (!mounted) return;
    _namaController.text = profil?.namaLengkap ?? '';
    _teleponController.text = profil?.nomorTelepon ?? '';
    setState(() => _siap = true);
  }

  @override
  void dispose() {
    _namaController.dispose();
    _teleponController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _menyimpan = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.layanan.ubahProfilSaya(
        namaLengkap: _namaController.text.trim(),
        nomorTelepon: _teleponController.text.trim(),
      );
      if (!mounted) return;
      setState(() => _menyimpan = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _menyimpan = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan profil: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ubah Profil')),
      body: SafeArea(
        child: !_siap
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Data Profil',
                            style: AppTypography.subtitle.copyWith(fontSize: 22),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Nama dan nomor telepon tersimpan di Firestore dan '
                            'langsung tampil di halaman Profil Saya.',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _namaController,
                            textInputAction: TextInputAction.next,
                            validator: Validators.name,
                            decoration: const InputDecoration(
                              labelText: 'Nama lengkap',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextFormField(
                            controller: _teleponController,
                            keyboardType: TextInputType.phone,
                            validator: (value) {
                              final teks = value?.trim() ?? '';
                              if (teks.isEmpty) return null;
                              if (teks.length < 8) {
                                return 'Nomor telepon terlalu pendek.';
                              }
                              return null;
                            },
                            decoration: const InputDecoration(
                              labelText: 'Nomor telepon',
                              prefixIcon: Icon(Icons.phone_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          FilledButton(
                            onPressed: _menyimpan ? null : _simpan,
                            child: _menyimpan
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child:
                                        CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Simpan Perubahan'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
      );
    }
  }
