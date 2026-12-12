import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_theme.dart';
import '../services/app_flow.dart';
import '../services/app_prefs.dart';
import 'policy_screen.dart';

/// 3. Consent screen — terpisah dari animasi/onboarding, eksplisit.
/// Menyimpan log persetujuan (user_id, timestamp, versi kebijakan).
class ConsentScreen extends StatefulWidget {
  const ConsentScreen({super.key});

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _busy = false;
  String? _userId;

  @override
  void initState() {
    super.initState();
    AppPrefs.userId().then((id) {
      if (mounted) setState(() => _userId = id);
    });
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    await AppPrefs.logConsent('accepted');
    final next = await AppFlow.afterConsent();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(next));
  }

  Future<void> _decline() async {
    await AppPrefs.logConsent('declined');
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Persetujuan diperlukan'),
        content: const Text(
          'Tanpa persetujuan ini, fitur kunjungan (lokasi, foto, dan catatan suara) '
          'tidak bisa digunakan. Kamu bisa membuka aplikasi lagi kapan saja '
          'untuk meninjau dan menyetujui.',
        ),
        actions: [
          TextButton(
            onPressed: () => SystemNavigator.pop(),
            child: const Text('Keluar Aplikasi'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tinjau Lagi'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 30),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Persetujuan Penggunaan Data',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sebelum mulai, mohon baca data apa saja yang dikumpulkan aplikasi ini '
                    'dan untuk apa digunakan.',
                    style: TextStyle(fontSize: 15, height: 1.5, color: AppColors.muted),
                  ),
                  const SizedBox(height: 20),
                  const _DataItem(
                    icon: Icons.location_on_rounded,
                    color: Color(0xFF2563EB),
                    title: 'Lokasi GPS',
                    desc: 'Koordinat saat kamu check-in di toko dan saat kamu menyalakan '
                        'tracking rute. Hanya selama aplikasi dibuka.',
                  ),
                  const _DataItem(
                    icon: Icons.photo_camera_rounded,
                    color: Color(0xFF7C3AED),
                    title: 'Foto kunjungan',
                    desc: 'Foto yang kamu ambil sendiri lewat tombol "Ambil Foto", '
                        'beserta waktu dan lokasi pengambilan.',
                  ),
                  const _DataItem(
                    icon: Icons.mic_rounded,
                    color: Color(0xFFDB2777),
                    title: 'Rekaman suara',
                    desc: 'Hanya saat kamu menekan tombol rekam. Tidak ada perekaman di latar belakang.',
                  ),
                  const _DataItem(
                    icon: Icons.badge_rounded,
                    color: Color(0xFF0D9488),
                    title: 'ID pengguna & waktu',
                    desc: 'Untuk mencatat siapa melakukan kunjungan dan kapan, '
                        'termasuk log persetujuan ini.',
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    color: const Color(0xFFFFFBEB),
                    padding: const EdgeInsets.all(14),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Kamu bisa mencabut persetujuan kapan saja di menu "Izin & Data". '
                            'Izin perangkat (lokasi, kamera, mikrofon) tetap bisa kamu tolak '
                            'satu per satu di langkah berikutnya.',
                            style: TextStyle(fontSize: 13, height: 1.45, color: Color(0xFF78350F)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Versi kebijakan ${AppPrefs.policyVersion}'
                    '${_userId != null ? '  •  ID: ${_userId!.substring(0, 8)}' : ''}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Column(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const PolicyScreen()),
                    ),
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Baca Kebijakan Lengkap'),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _busy ? null : _accept,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                        : const Text('Saya Setuju'),
                  ),
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: _busy ? null : _decline,
                    child: const Text('Tidak Setuju', style: TextStyle(color: AppColors.muted)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DataItem extends StatelessWidget {
  const _DataItem({required this.icon, required this.color, required this.title, required this.desc});
  final IconData icon;
  final Color color;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 4),
                  Text(desc, style: const TextStyle(color: AppColors.muted, fontSize: 13.5, height: 1.45)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
