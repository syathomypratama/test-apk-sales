import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app_theme.dart';
import '../../services/app_prefs.dart';
import '../../services/perms.dart';
import '../consent_screen.dart';
import '../home_screen.dart';
import '../splash_screen.dart';

/// Tab Izin & Data: status izin real-time, log consent, cabut persetujuan,
/// dan tombol reset untuk keperluan testing.
class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> with WidgetsBindingObserver {
  final Map<Permission, PermissionStatus> _status = {};
  List<ConsentRecord> _log = [];
  String _userId = '';
  String? _version;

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    for (final p in PermInfo.all) {
      _status[p.permission] = await p.permission.status;
    }
    _log = await AppPrefs.consentLog();
    _userId = await AppPrefs.userId();
    _version = await AppPrefs.acceptedPolicyVersion();
    if (mounted) setState(() {});
  }

  Future<void> _revoke() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cabut persetujuan?'),
        content: const Text(
          'Kamu akan diarahkan kembali ke layar persetujuan. Untuk mematikan izin '
          'perangkat sepenuhnya, nonaktifkan juga lewat Pengaturan Android.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cabut', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AppPrefs.logConsent('revoked');
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(fadeRoute(const ConsentScreen()), (_) => false);
  }

  Future<void> _resetFlow() async {
    await AppPrefs.resetFlow();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(fadeRoute(const SplashScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const TabHeader(title: 'Izin & Data', subtitle: 'Kontrol penuh ada di tanganmu'),
          _section('Izin Perangkat'),
          for (final p in PermInfo.all) _permTile(p),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: TextButton.icon(
              onPressed: openAppSettings,
              icon: const Icon(Icons.settings_outlined),
              label: const Text('Buka Pengaturan Aplikasi'),
            ),
          ),
          _section('Persetujuan'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _kv('User ID', _userId),
                  _kv('Versi disetujui', _version ?? '-'),
                  _kv('Versi kebijakan saat ini', AppPrefs.policyVersion),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                    onPressed: _revoke,
                    icon: const Icon(Icons.block_rounded),
                    label: const Text('Cabut Persetujuan'),
                  ),
                ],
              ),
            ),
          ),
          _section('Log Persetujuan (${_log.length})'),
          for (final r in _log)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      r.action == 'accepted'
                          ? Icons.check_circle_rounded
                          : r.action == 'revoked'
                              ? Icons.undo_rounded
                              : Icons.cancel_rounded,
                      color: r.action == 'accepted' ? AppColors.success : AppColors.danger,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${r.action.toUpperCase()}  •  v${r.policyVersion}\n${r.timestamp.toIso8601String()}',
                        style: const TextStyle(fontSize: 12.5, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          _section('Testing'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: OutlinedButton.icon(
              onPressed: _resetFlow,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Ulangi Splash + Onboarding'),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              'Untuk mengulang dialog izin native dari nol, hapus data aplikasi atau '
              'uninstall–install ulang (Android tidak menampilkan dialog lagi setelah ditolak 2x).',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      );

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 150, child: Text(k, style: const TextStyle(color: AppColors.muted, fontSize: 13))),
            Expanded(child: SelectableText(v, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
          ],
        ),
      );

  Widget _permTile(PermInfo p) {
    final s = _status[p.permission];
    final granted = s != null && (s.isGranted || s.isLimited);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
        child: Row(
          children: [
            Icon(p.icon, color: p.color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    s == null ? '…' : statusLabel(s),
                    style: TextStyle(color: s == null ? AppColors.muted : statusColor(s), fontSize: 12.5),
                  ),
                ],
              ),
            ),
            if (!granted)
              TextButton(
                onPressed: () async {
                  await ensurePermission(context, p);
                  await _refresh();
                },
                child: const Text('Izinkan'),
              ),
          ],
        ),
      ),
    );
  }
}
