import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../app_theme.dart';

/// Definisi izin + teks rationale yang ditampilkan SEBELUM dialog native OS.
class PermInfo {
  const PermInfo({
    required this.permission,
    required this.icon,
    required this.name,
    required this.rationale,
    required this.detail,
    required this.color,
  });

  final Permission permission;
  final IconData icon;
  final String name;
  final String rationale;
  final String detail;
  final Color color;

  static const location = PermInfo(
    permission: Permission.locationWhenInUse,
    icon: Icons.location_on_rounded,
    name: 'Lokasi',
    rationale: 'Untuk mencatat kunjungan ke toko, aplikasi butuh akses Lokasi.',
    detail: 'Lokasi hanya dibaca saat kamu check-in atau menyalakan tracking, '
        'dan hanya selama aplikasi sedang dibuka.',
    color: Color(0xFF2563EB),
  );

  static const camera = PermInfo(
    permission: Permission.camera,
    icon: Icons.photo_camera_rounded,
    name: 'Kamera',
    rationale: 'Untuk mengambil foto bukti kunjungan, aplikasi butuh akses Kamera.',
    detail: 'Kamera hanya terbuka saat kamu menekan tombol "Ambil Foto". '
        'Tidak ada foto yang diambil di latar belakang.',
    color: Color(0xFF7C3AED),
  );

  static const microphone = PermInfo(
    permission: Permission.microphone,
    icon: Icons.mic_rounded,
    name: 'Mikrofon',
    rationale: 'Untuk merekam catatan suara kunjungan, aplikasi butuh akses Mikrofon.',
    detail: 'Rekaman hanya berjalan saat kamu menekan tombol rekam, '
        'dan indikator merah selalu terlihat selama merekam.',
    color: Color(0xFFDB2777),
  );

  static const all = [location, camera, microphone];
}

String statusLabel(PermissionStatus s) {
  if (s.isGranted) return 'Diizinkan';
  if (s.isLimited) return 'Terbatas';
  if (s.isPermanentlyDenied) return 'Ditolak permanen';
  if (s.isRestricted) return 'Dibatasi sistem';
  if (s.isProvisional) return 'Sementara';
  return 'Belum / ditolak';
}

Color statusColor(PermissionStatus s) {
  if (s.isGranted || s.isLimited) return AppColors.success;
  if (s.isPermanentlyDenied || s.isRestricted) return AppColors.danger;
  return AppColors.muted;
}

/// Dipakai di dalam fitur: kalau izin belum ada, tampilkan rationale dulu,
/// baru panggil dialog native. Kalau ditolak permanen, arahkan ke Pengaturan.
Future<bool> ensurePermission(BuildContext context, PermInfo info) async {
  final status = await info.permission.status;
  if (status.isGranted || status.isLimited) return true;
  if (!context.mounted) return false;

  if (status.isPermanentlyDenied || status.isRestricted) {
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(info.icon, color: info.color, size: 36),
        title: Text('Izin ${info.name} ditolak'),
        content: Text(
          '${info.rationale}\n\nIzin ini sebelumnya ditolak permanen. '
          'Kamu bisa mengaktifkannya lewat Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (open == true) await openAppSettings();
    return false;
  }

  final proceed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(info.icon, color: info.color, size: 36),
      title: Text('Akses ${info.name}'),
      content: Text('${info.rationale}\n\n${info.detail}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nanti saja')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Lanjutkan'),
        ),
      ],
    ),
  );
  if (proceed != true) return false;

  // Dialog native OS — tidak di-skin ulang.
  final result = await info.permission.request();
  return result.isGranted || result.isLimited;
}
