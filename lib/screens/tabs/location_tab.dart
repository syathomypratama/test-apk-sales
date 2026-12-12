import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_theme.dart';
import '../../services/app_prefs.dart';
import '../../services/perms.dart';
import '../home_screen.dart';

const _kCheckins = 'checkins';

/// Tab Lokasi: check-in kunjungan (ambil lokasi sekarang) + tracking rute
/// selama aplikasi dibuka (foreground).
class LocationTab extends StatefulWidget {
  const LocationTab({super.key});

  @override
  State<LocationTab> createState() => _LocationTabState();
}

class _LocationTabState extends State<LocationTab> {
  final _storeCtrl = TextEditingController();
  List<Map<String, dynamic>> _checkins = [];
  final List<Position> _track = [];
  StreamSubscription<Position>? _sub;
  bool _busy = false;
  DateTime? _trackStart;

  bool get _tracking => _sub != null;

  @override
  void initState() {
    super.initState();
    AppPrefs.readList(_kCheckins).then((v) {
      if (mounted) setState(() => _checkins = v.reversed.toList());
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _storeCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  /// Izin + GPS aktif.
  Future<bool> _ready() async {
    if (!await ensurePermission(context, PermInfo.location)) return false;
    if (!await Geolocator.isLocationServiceEnabled()) {
      if (!mounted) return false;
      final open = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('GPS tidak aktif'),
          content: const Text('Nyalakan Lokasi/GPS di perangkat untuk melanjutkan.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buka Pengaturan')),
          ],
        ),
      );
      if (open == true) await Geolocator.openLocationSettings();
      return false;
    }
    return true;
  }

  Future<void> _checkIn() async {
    if (_busy) return;
    if (!await _ready()) return;
    setState(() => _busy = true);
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final item = {
        'store': _storeCtrl.text.trim().isEmpty ? 'Toko tanpa nama' : _storeCtrl.text.trim(),
        'lat': pos.latitude,
        'lng': pos.longitude,
        'acc': pos.accuracy,
        'time': DateTime.now().toIso8601String(),
        'mocked': pos.isMocked,
      };
      _checkins.insert(0, item);
      await AppPrefs.writeList(_kCheckins, _checkins.reversed.toList());
      _storeCtrl.clear();
      if (mounted) FocusScope.of(context).unfocus();
      _toast(pos.isMocked
          ? '⚠️ Check-in tersimpan, tapi lokasi terdeteksi palsu (mock).'
          : 'Check-in tersimpan (akurasi ±${pos.accuracy.toStringAsFixed(0)} m)');
    } on TimeoutException {
      _toast('Gagal mendapat lokasi (timeout). Coba di area terbuka.');
    } catch (e) {
      _toast('Gagal mengambil lokasi: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleTracking() async {
    if (_tracking) {
      await _sub?.cancel();
      setState(() => _sub = null);
      return;
    }
    if (!await _ready()) return;
    setState(() {
      _track.clear();
      _trackStart = DateTime.now();
      _sub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5, // meter
        ),
      ).listen(
        (p) => setState(() => _track.insert(0, p)),
        onError: (Object e) {
          _toast('Tracking berhenti: $e');
          setState(() => _sub = null);
        },
      );
    });
  }

  double get _distance {
    double d = 0;
    for (var i = 0; i < _track.length - 1; i++) {
      d += Geolocator.distanceBetween(
        _track[i].latitude,
        _track[i].longitude,
        _track[i + 1].latitude,
        _track[i + 1].longitude,
      );
    }
    return d;
  }

  Future<void> _openMap(double lat, double lng) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      _toast('Tidak bisa membuka peta');
    }
  }

  Future<void> _deleteCheckin(int i) async {
    setState(() => _checkins.removeAt(i));
    await AppPrefs.writeList(_kCheckins, _checkins.reversed.toList());
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const TabHeader(title: 'Lokasi', subtitle: 'Check-in kunjungan & tracking rute'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Check-in Kunjungan', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 12),
                TextField(
                  controller: _storeCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'Nama toko (opsional)',
                    prefixIcon: const Icon(Icons.storefront_outlined),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _busy ? null : _checkIn,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.my_location_rounded),
                  label: Text(_busy ? 'Mencari lokasi…' : 'Check-in Sekarang'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AppCard(
            color: _tracking ? const Color(0xFFEFF6FF) : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Tracking Rute', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                    if (_tracking) const _LiveDot(),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Mencatat titik tiap pindah ±5 m, hanya selama aplikasi dibuka.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _Stat(label: 'Titik', value: '${_track.length}'),
                    _Stat(label: 'Jarak', value: '${(_distance / 1000).toStringAsFixed(2)} km'),
                    _Stat(
                      label: 'Akurasi',
                      value: _track.isEmpty ? '-' : '±${_track.first.accuracy.toStringAsFixed(0)} m',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _tracking ? AppColors.danger : AppColors.primary,
                  ),
                  onPressed: _toggleTracking,
                  icon: Icon(_tracking ? Icons.stop_rounded : Icons.play_arrow_rounded),
                  label: Text(_tracking ? 'Stop Tracking' : 'Mulai Tracking'),
                ),
                if (_trackStart != null && _track.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final p in _track.take(5))
                    _CoordRow(
                      lat: p.latitude,
                      lng: p.longitude,
                      sub: '${_hm(p.timestamp.toLocal())}  •  ±${p.accuracy.toStringAsFixed(0)} m'
                          '  •  ${(p.speed * 3.6).toStringAsFixed(0)} km/j',
                      onTap: () => _openMap(p.latitude, p.longitude),
                    ),
                  if (_track.length > 5)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('+ ${_track.length - 5} titik lainnya',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ),
                ],
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text('Riwayat Check-in', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ),
        if (_checkins.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Belum ada check-in.', style: TextStyle(color: AppColors.muted)),
          ),
        for (var i = 0; i < _checkins.length; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(
                children: [
                  Icon(
                    _checkins[i]['mocked'] == true ? Icons.warning_amber_rounded : Icons.place_rounded,
                    color: _checkins[i]['mocked'] == true ? AppColors.accent : AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_checkins[i]['store']}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          '${_fmtDate(DateTime.parse(_checkins[i]['time'] as String))}\n'
                          '${(_checkins[i]['lat'] as num).toStringAsFixed(6)}, '
                          '${(_checkins[i]['lng'] as num).toStringAsFixed(6)}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Buka di peta',
                    icon: const Icon(Icons.map_outlined),
                    onPressed: () => _openMap(
                      (_checkins[i]['lat'] as num).toDouble(),
                      (_checkins[i]['lng'] as num).toDouble(),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _deleteCheckin(i),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

String _two(int n) => n.toString().padLeft(2, '0');
String _hm(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}:${_two(d.second)}';
String _fmtDate(DateTime d) => '${_two(d.day)}/${_two(d.month)}/${d.year} ${_two(d.hour)}:${_two(d.minute)}';

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _CoordRow extends StatelessWidget {
  const _CoordRow({required this.lat, required this.lng, required this.sub, required this.onTap});
  final double lat;
  final double lng;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            const Icon(Icons.fiber_manual_record, size: 10, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
                      style: const TextStyle(fontWeight: FontWeight.w500)),
                  Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.open_in_new_rounded, size: 16, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot();

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.3, end: 1.0).animate(_c),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: AppColors.danger),
          SizedBox(width: 6),
          Text('LIVE', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w800, fontSize: 12)),
        ],
      ),
    );
  }
}
