import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../app_theme.dart';
import '../services/app_prefs.dart';
import '../services/perms.dart';
import 'home_screen.dart';

/// 4. Permission request — satu per satu. Tiap langkah menampilkan rationale
/// custom dulu, lalu tombol "Lanjutkan" memicu dialog NATIVE OS (tidak di-skin).
/// User boleh melewati izin mana pun.
class PermissionFlowScreen extends StatefulWidget {
  const PermissionFlowScreen({super.key});

  @override
  State<PermissionFlowScreen> createState() => _PermissionFlowScreenState();
}

class _PermissionFlowScreenState extends State<PermissionFlowScreen> with WidgetsBindingObserver {
  int _step = 0;
  bool _requesting = false;
  final Map<Permission, PermissionStatus> _status = {};

  bool get _summary => _step >= PermInfo.all.length;
  PermInfo get _info => PermInfo.all[_step];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Refresh saat kembali dari Pengaturan.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    for (final p in PermInfo.all) {
      _status[p.permission] = await p.permission.status;
    }
    if (mounted) setState(() {});
  }

  Future<void> _request() async {
    setState(() => _requesting = true);
    final result = await _info.permission.request(); // dialog native
    _status[_info.permission] = result;
    setState(() => _requesting = false);
    if (result.isGranted || result.isLimited) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      _next();
    }
  }

  void _next() {
    if (!mounted) return;
    setState(() => _step++);
  }

  Future<void> _finish() async {
    await AppPrefs.setPermissionFlowDone(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(const HomeScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(anim),
              child: child,
            ),
          ),
          child: _summary ? _buildSummary() : _buildStep(),
        ),
      ),
    );
  }

  Widget _buildStep() {
    final info = _info;
    final status = _status[info.permission];
    final granted = status != null && (status.isGranted || status.isLimited);
    final permanent = status != null && (status.isPermanentlyDenied || status.isRestricted);
    final deniedOnce = status != null && status.isDenied && !_requesting;

    return Padding(
      key: ValueKey('step$_step'),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (var i = 0; i < PermInfo.all.length; i++)
                Expanded(
                  child: Container(
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i <= _step ? info.color : const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Izin ${_step + 1} dari ${PermInfo.all.length}',
            style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
          ),
          const Spacer(),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.6, end: 1),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: info.color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(granted ? Icons.check_rounded : info.icon, size: 60, color: info.color),
              ),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Akses ${info.name}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          Text(
            info.rationale,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, height: 1.45, color: AppColors.ink),
          ),
          const SizedBox(height: 10),
          Text(
            info.detail,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.muted),
          ),
          if (status != null) ...[
            const SizedBox(height: 16),
            Center(
              child: Chip(
                avatar: Icon(Icons.circle, size: 10, color: statusColor(status)),
                label: Text('Status: ${statusLabel(status)}'),
              ),
            ),
          ],
          const Spacer(),
          if (granted)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.success),
              onPressed: _next,
              child: const Text('Diizinkan ✓  Lanjut'),
            )
          else if (permanent) ...[
            Text(
              'Izin ini sudah ditolak permanen. Aktifkan lewat Pengaturan bila diperlukan.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.danger.withValues(alpha: 0.9), fontSize: 13),
            ),
            const SizedBox(height: 10),
            FilledButton(onPressed: openAppSettings, child: const Text('Buka Pengaturan')),
          ] else
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: info.color),
              onPressed: _requesting ? null : _request,
              child: Text(deniedOnce ? 'Coba Lagi' : 'Lanjutkan'),
            ),
          if (!granted)
            TextButton(
              onPressed: _next,
              child: const Text('Nanti saja', style: TextStyle(color: AppColors.muted)),
            ),
        ],
      ),
    );
  }

  Widget _buildSummary() {
    return Padding(
      key: const ValueKey('summary'),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.task_alt_rounded, size: 64, color: AppColors.success),
          const SizedBox(height: 16),
          const Text(
            'Semua siap!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ringkasan izin perangkat. Izin yang dilewati akan ditanyakan lagi '
            'saat kamu memakai fiturnya.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 24),
          for (final p in PermInfo.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(p.icon, color: p.color),
                    const SizedBox(width: 12),
                    Expanded(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600))),
                    Text(
                      _status[p.permission] == null ? '-' : statusLabel(_status[p.permission]!),
                      style: TextStyle(
                        color: _status[p.permission] == null
                            ? AppColors.muted
                            : statusColor(_status[p.permission]!),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const Spacer(),
          FilledButton(onPressed: _finish, child: const Text('Masuk ke Aplikasi')),
        ],
      ),
    );
  }
}
