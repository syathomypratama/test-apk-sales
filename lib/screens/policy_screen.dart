import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/app_prefs.dart';

/// Kebijakan privasi lengkap (CONTOH — ganti dengan teks resmi perusahaan
/// yang sudah ditinjau legal sebelum rilis).
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key});

  static const _sections = [
    (
      '1. Data yang dikumpulkan',
      '• Lokasi GPS (lintang, bujur, akurasi, waktu) saat check-in dan saat tracking rute aktif.\n'
          '• Foto yang diambil pengguna lewat aplikasi, beserta waktu dan lokasi pengambilan.\n'
          '• Rekaman suara yang dibuat pengguna lewat tombol rekam.\n'
          '• ID pengguna, versi aplikasi, dan log persetujuan.'
    ),
    (
      '2. Tujuan penggunaan',
      'Data digunakan hanya untuk keperluan operasional penjualan: verifikasi kunjungan toko, '
          'laporan rute harian, dokumentasi kondisi toko, dan catatan hasil kunjungan.'
    ),
    (
      '3. Kapan data diambil',
      'Lokasi hanya dibaca saat aplikasi dibuka dan pengguna melakukan check-in atau menyalakan '
          'tracking. Kamera dan mikrofon hanya aktif setelah pengguna menekan tombol terkait. '
          'Aplikasi tidak merekam atau memotret secara diam-diam.'
    ),
    (
      '4. Penyimpanan & akses',
      'Pada versi uji coba ini, seluruh data disimpan di perangkat. Pada versi produksi, data '
          'dikirim terenkripsi ke server perusahaan dan hanya dapat diakses oleh supervisor dan '
          'tim yang berwenang.'
    ),
    (
      '5. Masa simpan',
      'Data disimpan selama diperlukan untuk keperluan operasional dan pelaporan, sesuai '
          'kebijakan retensi perusahaan, lalu dihapus.'
    ),
    (
      '6. Hak pengguna',
      'Pengguna dapat menolak izin perangkat satu per satu, mencabut persetujuan kapan saja '
          'lewat menu "Izin & Data", serta meminta salinan atau penghapusan data melalui HR / admin. '
          'Pemrosesan data pribadi mengikuti UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi.'
    ),
    (
      '7. Kontak',
      'Pertanyaan terkait data dapat diajukan ke: privacy@perusahaan-anda.co.id (ganti dengan kontak resmi).'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kebijakan Privasi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(
            'Versi ${AppPrefs.policyVersion}  •  Contoh untuk aplikasi uji coba',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          for (final s in _sections) ...[
            Text(s.$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(s.$2, style: const TextStyle(fontSize: 14.5, height: 1.55, color: Color(0xFF334155))),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}
