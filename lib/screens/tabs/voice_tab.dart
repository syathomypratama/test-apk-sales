import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../app_theme.dart';
import '../../services/perms.dart';
import '../home_screen.dart';

/// Tab Suara: rekam catatan kunjungan (AAC .m4a), lihat level suara
/// real-time, putar ulang, dan hapus.
class VoiceTab extends StatefulWidget {
  const VoiceTab({super.key});

  @override
  State<VoiceTab> createState() => _VoiceTabState();
}

class _VoiceTabState extends State<VoiceTab> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();

  bool _recording = false;
  Duration _elapsed = Duration.zero;
  double _level = 0; // 0..1
  Timer? _timer;
  StreamSubscription<Amplitude>? _ampSub;
  StreamSubscription<void>? _doneSub;

  List<FileSystemEntity> _files = [];
  String? _playingPath;

  @override
  void initState() {
    super.initState();
    _loadFiles();
    _doneSub = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingPath = null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ampSub?.cancel();
    _doneSub?.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<Directory> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/recordings');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  Future<void> _loadFiles() async {
    final d = await _dir();
    final files = d.listSync().whereType<File>().where((f) => f.path.endsWith('.m4a')).toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    if (mounted) setState(() => _files = files);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  Future<void> _toggleRecord() async {
    if (_recording) {
      await _stop();
    } else {
      await _start();
    }
  }

  Future<void> _start() async {
    if (!await ensurePermission(context, PermInfo.microphone)) return;
    try {
      await _player.stop();
      final path = '${(await _dir()).path}/note_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 96000, sampleRate: 44100, numChannels: 1),
        path: path,
      );
      _ampSub = _recorder.onAmplitudeChanged(const Duration(milliseconds: 120)).listen((a) {
        // a.current dalam dBFS (-160..0) → normalisasi kasar ke 0..1
        final v = ((a.current + 50) / 50).clamp(0.0, 1.0);
        if (mounted) setState(() => _level = v);
      });
      _elapsed = Duration.zero;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _elapsed += const Duration(seconds: 1));
      });
      setState(() {
        _recording = true;
        _playingPath = null;
      });
    } catch (e) {
      _toast('Gagal mulai merekam: $e');
    }
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await _ampSub?.cancel();
    _ampSub = null;
    final path = await _recorder.stop();
    setState(() {
      _recording = false;
      _level = 0;
    });
    await _loadFiles();
    if (path != null) _toast('Rekaman tersimpan (${_fmtDur(_elapsed)})');
  }

  Future<void> _togglePlay(String path) async {
    if (_recording) return;
    if (_playingPath == path) {
      await _player.stop();
      setState(() => _playingPath = null);
    } else {
      await _player.stop();
      await _player.play(DeviceFileSource(path));
      setState(() => _playingPath = path);
    }
  }

  Future<void> _delete(File f) async {
    if (_playingPath == f.path) {
      await _player.stop();
      _playingPath = null;
    }
    await f.delete();
    await _loadFiles();
  }

  @override
  Widget build(BuildContext context) {
    final color = PermInfo.microphone.color;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        TabHeader(title: 'Catatan Suara', subtitle: '${_files.length} rekaman tersimpan'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: AppCard(
            color: _recording ? const Color(0xFFFDF2F8) : null,
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Column(
              children: [
                Text(
                  _fmtDur(_elapsed),
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: _recording ? color : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _recording ? '● Sedang merekam' : 'Tekan tombol untuk mulai merekam',
                  style: TextStyle(
                    color: _recording ? AppColors.danger : AppColors.muted,
                    fontWeight: _recording ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        width: 96 + 54 * _level,
                        height: 96 + 54 * _level,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: color.withValues(alpha: _recording ? 0.18 : 0.0),
                        ),
                      ),
                      Material(
                        color: _recording ? AppColors.danger : color,
                        shape: const CircleBorder(),
                        elevation: 4,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _toggleRecord,
                          child: SizedBox(
                            width: 88,
                            height: 88,
                            child: Icon(
                              _recording ? Icons.stop_rounded : Icons.mic_rounded,
                              color: Colors.white,
                              size: 42,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _LevelBars(level: _level, active: _recording, color: color),
              ],
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text('Rekaman', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        ),
        if (_files.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Belum ada rekaman.', style: TextStyle(color: AppColors.muted)),
          ),
        for (final f in _files.whereType<File>())
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(6, 4, 4, 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      _playingPath == f.path ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                      color: color,
                      size: 34,
                    ),
                    onPressed: () => _togglePlay(f.path),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_titleFor(f), style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(
                          '${(f.lengthSync() / 1024).toStringAsFixed(0)} KB',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(f)),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _titleFor(File f) {
    final name = f.uri.pathSegments.last;
    final ms = int.tryParse(name.replaceAll(RegExp(r'[^0-9]'), ''));
    if (ms == null) return name;
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String t(int n) => n.toString().padLeft(2, '0');
    return 'Catatan ${t(d.day)}/${t(d.month)} ${t(d.hour)}:${t(d.minute)}:${t(d.second)}';
  }
}

String _fmtDur(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}

class _LevelBars extends StatelessWidget {
  const _LevelBars({required this.level, required this.active, required this.color});
  final double level;
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const n = 15;
    return SizedBox(
      height: 32,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(n, (i) {
          // bentuk "gunung": tengah paling tinggi
          final center = 1 - ((i - n / 2).abs() / (n / 2));
          final h = active ? 4 + 28 * level * (0.35 + 0.65 * center) : 4.0;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            margin: const EdgeInsets.symmetric(horizontal: 2),
            width: 5,
            height: h,
            decoration: BoxDecoration(
              color: active ? color : const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }),
      ),
    );
  }
}
