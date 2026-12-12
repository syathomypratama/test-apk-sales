import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/app_flow.dart';
import '../services/app_prefs.dart';

class _Slide {
  const _Slide(this.icon, this.title, this.desc, this.color, this.mood);
  final IconData icon;
  final String title;
  final String desc;
  final Color color;

  /// Ekspresi maskot per slide (gamifikasi ringan).
  final _Mood mood;
}

enum _Mood { wave, walk, snap, talk }

const _slides = [
  _Slide(
    Icons.storefront_rounded,
    'Catat Kunjungan',
    'Check-in di setiap toko — lokasi dan waktu tercatat otomatis, tanpa isi form panjang.',
    Color(0xFF2563EB),
    _Mood.wave,
  ),
  _Slide(
    Icons.route_rounded,
    'Lihat Rute Harian',
    'Pantau titik perjalananmu sepanjang hari kerja dan jarak yang sudah ditempuh.',
    Color(0xFF0D9488),
    _Mood.walk,
  ),
  _Slide(
    Icons.photo_camera_rounded,
    'Upload Foto Toko',
    'Ambil foto bukti kunjungan: display produk, stok di rak, atau nota.',
    Color(0xFF7C3AED),
    _Mood.snap,
  ),
  _Slide(
    Icons.mic_rounded,
    'Catatan Suara',
    'Rekam ringkasan obrolan dengan pemilik toko. Lebih cepat dari mengetik.',
    Color(0xFFDB2777),
    _Mood.talk,
  ),
];

/// 2. Onboarding carousel interaktif: swipe antar slide, progress dots,
/// maskot bereaksi di tiap slide. Bisa dilewati kapan saja.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final _page = PageController();
  int _index = 0;
  late final AnimationController _react =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();
  late final AnimationController _loop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _page.dispose();
    _react.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _onPage(int i) {
    setState(() => _index = i);
    _react.forward(from: 0);
  }

  Future<void> _finish() async {
    await AppPrefs.setOnboardingDone(true);
    final next = await AppFlow.afterOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(next));
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [slide.color.withValues(alpha: 0.14), AppColors.surface],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                child: Row(
                  children: [
                    Text(
                      '${_index + 1}/${_slides.length}',
                      style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    if (!_isLast) TextButton(onPressed: _finish, child: const Text('Lewati')),
                    if (_isLast) const SizedBox(height: 48),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _page,
                  itemCount: _slides.length,
                  onPageChanged: _onPage,
                  itemBuilder: (context, i) {
                    final s = _slides[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 260,
                            child: AnimatedBuilder(
                              animation: Listenable.merge([_react, _loop]),
                              builder: (context, _) => CustomPaint(
                                size: const Size(260, 260),
                                painter: _MascotPainter(
                                  mood: s.mood,
                                  color: s.color,
                                  react: i == _index ? _react.value : 1.0,
                                  loop: _loop.value,
                                ),
                                child: SizedBox(
                                  width: 260,
                                  height: 260,
                                  child: Align(
                                    alignment: const Alignment(0.78, -0.62),
                                    child: Transform.scale(
                                      scale: i == _index
                                          ? Curves.elasticOut.transform(_react.value)
                                          : 1.0,
                                      child: Container(
                                        width: 64,
                                        height: 64,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: s.color.withValues(alpha: 0.3),
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Icon(s.icon, color: s.color, size: 32),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          Text(
                            s.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.desc,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.muted),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_slides.length, (i) {
                        final active = i == _index;
                        final done = i < _index;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 28 : 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: active
                                ? slide.color
                                : done
                                    ? slide.color.withValues(alpha: 0.5)
                                    : const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: slide.color),
                      onPressed: () {
                        if (_isLast) {
                          _finish();
                        } else {
                          _page.nextPage(
                            duration: const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      },
                      child: Text(_isLast ? 'Mulai' : 'Lanjut'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Maskot salesman sederhana (kepala bertopi + badan + tas) yang bereaksi
/// sesuai slide: melambai, berjalan, memotret, atau berbicara.
class _MascotPainter extends CustomPainter {
  _MascotPainter({required this.mood, required this.color, required this.react, required this.loop});

  final _Mood mood;
  final Color color;
  final double react; // 0..1, diputar ulang tiap ganti slide
  final double loop; // 0..1, berulang terus

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final wave = math.sin(loop * math.pi * 2);
    final hop = (1 - Curves.easeOut.transform(react)) * -24 + math.sin(react * math.pi) * -10;

    // Lingkaran latar
    canvas.drawCircle(Offset(cx, size.height / 2 + 6), 112, Paint()..color = color.withValues(alpha: 0.10));
    canvas.drawCircle(Offset(cx, size.height / 2 + 6), 84, Paint()..color = color.withValues(alpha: 0.12));

    // Bayangan
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, size.height - 30), width: 90 + hop, height: 12),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );

    canvas.save();
    final walkShift = mood == _Mood.walk ? wave * 4 : 0.0;
    canvas.translate(walkShift, hop);

    final skin = Paint()..color = const Color(0xFFF5C9A0);
    final shirt = Paint()..color = color;
    final pants = Paint()..color = const Color(0xFF1E293B);
    final limb = Paint()
      ..color = const Color(0xFFF5C9A0)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final legPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final bodyTop = size.height / 2 - 6;

    // Kaki
    final legSwing = mood == _Mood.walk ? wave * 10 : 0.0;
    canvas.drawLine(Offset(cx - 12, bodyTop + 62), Offset(cx - 14 + legSwing, bodyTop + 98), legPaint);
    canvas.drawLine(Offset(cx + 12, bodyTop + 62), Offset(cx + 14 - legSwing, bodyTop + 98), legPaint);

    // Badan
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - 30, bodyTop, 60, 68), const Radius.circular(18)),
      shirt,
    );
    canvas.drawRect(Rect.fromLTWH(cx - 30, bodyTop + 56, 60, 10), pants);
    // Dasi
    final tie = Path()
      ..moveTo(cx, bodyTop + 4)
      ..lineTo(cx - 5, bodyTop + 30)
      ..lineTo(cx, bodyTop + 38)
      ..lineTo(cx + 5, bodyTop + 30)
      ..close();
    canvas.drawPath(tie, Paint()..color = AppColors.accent);

    // Lengan kiri (pegang tas)
    canvas.drawLine(Offset(cx - 28, bodyTop + 12), Offset(cx - 44, bodyTop + 50), limb);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - 62, bodyTop + 46, 30, 22), const Radius.circular(4)),
      Paint()..color = const Color(0xFF78350F),
    );

    // Lengan kanan — berbeda per mood
    final shoulder = Offset(cx + 28, bodyTop + 12);
    Offset hand;
    switch (mood) {
      case _Mood.wave:
        final a = -math.pi / 2.6 + wave * 0.45;
        hand = shoulder + Offset(math.cos(a) * 40, math.sin(a) * 40);
        break;
      case _Mood.walk:
        hand = shoulder + Offset(10 - legSwing, 38);
        break;
      case _Mood.snap:
        hand = shoulder + const Offset(-14, -2);
        break;
      case _Mood.talk:
        hand = shoulder + Offset(8, 30 + wave * 4);
        break;
    }
    canvas.drawLine(shoulder, hand, limb);
    canvas.drawCircle(hand, 6, skin);

    // Kepala
    final headC = Offset(cx, bodyTop - 30);
    canvas.drawCircle(headC, 30, skin);

    // Topi
    final cap = Paint()..color = AppColors.primary;
    canvas.drawArc(Rect.fromCircle(center: headC.translate(0, -2), radius: 31), math.pi, math.pi, true, cap);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(headC.dx - 4, headC.dy - 6, 44, 7), const Radius.circular(4)),
      cap,
    );

    // Mata (berkedip)
    final blink = (loop > 0.9) ? 0.15 : 1.0;
    final eye = Paint()..color = const Color(0xFF0F172A);
    if (mood == _Mood.snap) {
      // satu mata menyipit saat memotret
      canvas.drawLine(
        headC.translate(-12, 6),
        headC.translate(-4, 6),
        Paint()
          ..color = const Color(0xFF0F172A)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawOval(Rect.fromCenter(center: headC.translate(-9, 6), width: 6, height: 8 * blink), eye);
    }
    canvas.drawOval(Rect.fromCenter(center: headC.translate(9, 6), width: 6, height: 8 * blink), eye);

    // Mulut
    final mouth = Paint()
      ..color = const Color(0xFF7C2D12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    if (mood == _Mood.talk) {
      final open = 3 + (wave.abs() * 5);
      canvas.drawOval(
        Rect.fromCenter(center: headC.translate(0, 18), width: 10, height: open),
        Paint()..color = const Color(0xFF7C2D12),
      );
      // gelembung suara
      final bubble = Paint()
        ..color = color.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 3; i++) {
        final r = 10.0 + i * 9 + loop * 6;
        canvas.drawArc(Rect.fromCircle(center: headC.translate(-30, 14), radius: r), math.pi * 0.75,
            math.pi * 0.5, false, bubble);
      }
    } else {
      canvas.drawArc(Rect.fromCenter(center: headC.translate(0, 12), width: 18, height: 12), 0.2, math.pi - 0.4,
          false, mouth);
    }

    // Kamera di tangan saat mood snap + kilat
    if (mood == _Mood.snap) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: hand.translate(0, -4), width: 30, height: 20),
            const Radius.circular(4)),
        Paint()..color = const Color(0xFF334155),
      );
      canvas.drawCircle(hand.translate(0, -4), 6, Paint()..color = const Color(0xFF93C5FD));
      if (loop < 0.15) {
        canvas.drawCircle(
          hand.translate(0, -4),
          30 + loop * 80,
          Paint()..color = Colors.white.withValues(alpha: (0.6 - loop * 4).clamp(0.0, 1.0)),
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MascotPainter old) =>
      old.react != react || old.loop != loop || old.mood != mood || old.color != color;
}
