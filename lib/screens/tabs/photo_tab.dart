import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app_theme.dart';
import '../../services/app_prefs.dart';
import '../../services/perms.dart';
import '../home_screen.dart';

const _kPhotos = 'photos';

/// Tab Foto: ambil foto bukti kunjungan dari kamera (bukan galeri),
/// disimpan bersama waktu + lokasi (kalau izin lokasi ada).
class PhotoTab extends StatefulWidget {
  const PhotoTab({super.key});

  @override
  State<PhotoTab> createState() => _PhotoTabState();
}

class _PhotoTabState extends State<PhotoTab> {
  final _picker = ImagePicker();
  List<Map<String, dynamic>> _photos = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AppPrefs.readList(_kPhotos);
    // Buang entri yang filenya sudah tidak ada.
    final valid = list.where((m) => File(m['path'] as String).existsSync()).toList();
    if (mounted) setState(() => _photos = valid.reversed.toList());
  }

  Future<void> _save() => AppPrefs.writeList(_kPhotos, _photos.reversed.toList());

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  Future<void> _takePhoto() async {
    if (_busy) return;
    if (!await ensurePermission(context, PermInfo.camera)) return;
    setState(() => _busy = true);
    try {
      final shot = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 75,
        maxWidth: 1600,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (shot == null) return; // user batal

      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
      if (!dir.existsSync()) dir.createSync(recursive: true);
      final now = DateTime.now();
      final dest = '${dir.path}/visit_${now.millisecondsSinceEpoch}.jpg';
      await shot.saveTo(dest);

      // Geotag hanya kalau izin lokasi SUDAH diberikan — tidak memaksa minta.
      double? lat, lng;
      if (await Permission.locationWhenInUse.isGranted) {
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 8),
            ),
          );
          lat = pos.latitude;
          lng = pos.longitude;
        } catch (_) {
          final last = await Geolocator.getLastKnownPosition();
          lat = last?.latitude;
          lng = last?.longitude;
        }
      }

      setState(() {
        _photos.insert(0, {
          'path': dest,
          'time': now.toIso8601String(),
          'lat': lat,
          'lng': lng,
        });
      });
      await _save();
      _toast(lat != null ? 'Foto tersimpan dengan lokasi' : 'Foto tersimpan (tanpa lokasi)');
    } catch (e) {
      _toast('Gagal mengambil foto: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final f = File(item['path'] as String);
    if (f.existsSync()) await f.delete();
    setState(() => _photos.remove(item));
    await _save();
  }

  void _open(Map<String, dynamic> item) {
    final time = DateTime.parse(item['time'] as String);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(child: InteractiveViewer(child: Image.file(File(item['path'] as String)))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_fmt(time)}\n'
                      '${item['lat'] != null ? '${(item['lat'] as num).toStringAsFixed(6)}, ${(item['lng'] as num).toStringAsFixed(6)}' : 'Tanpa lokasi'}',
                      style: const TextStyle(fontSize: 13, height: 1.4),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _delete(item);
                    },
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: TabHeader(
            title: 'Foto Kunjungan',
            subtitle: '${_photos.length} foto tersimpan',
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: PermInfo.camera.color),
              onPressed: _busy ? null : _takePhoto,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.photo_camera_rounded),
              label: Text(_busy ? 'Menyimpan…' : 'Ambil Foto'),
            ),
          ),
        ),
        if (_photos.isEmpty)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: Column(
                children: [
                  Icon(Icons.photo_library_outlined, size: 56, color: Color(0xFFCBD5E1)),
                  SizedBox(height: 10),
                  Text('Belum ada foto.\nFoto display, stok, atau nota toko.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              delegate: SliverChildBuilderDelegate(
                childCount: _photos.length,
                (context, i) {
                  final item = _photos[i];
                  final time = DateTime.parse(item['time'] as String);
                  return GestureDetector(
                    onTap: () => _open(item),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(File(item['path'] as String), fit: BoxFit.cover, cacheWidth: 300),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              color: Colors.black.withValues(alpha: 0.45),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(color: Colors.white, fontSize: 11),
                                    ),
                                  ),
                                  if (item['lat'] != null)
                                    const Icon(Icons.place, size: 12, color: Colors.white),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

String _fmt(DateTime d) {
  String t(int n) => n.toString().padLeft(2, '0');
  return '${t(d.day)}/${t(d.month)}/${d.year} ${t(d.hour)}:${t(d.minute)}';
}
