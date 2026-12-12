import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/app_flow.dart';

/// 1. Splash animation (~3,8 detik), non-interaktif, lalu pindah otomatis.
/// Animasi digambar langsung dengan Flutter (mobil box salesman melaju di
/// jalan + progress bar). Bisa diganti file Lottie — lihat README.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3800))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _go();
      })
      ..forward();
  }

  Future<void> _go() async {
    final next = await AppFlow.afterSplash();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(fadeRoute(next));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final logoIn = Curves.easeOutBack.transform((t / 0.3).clamp(0.0, 1.0));
          final textIn = Curves.easeOut.transform(((t - 0.15) / 0.3).clamp(0.0, 1.0));
          return SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),
                Transform.scale(
                  scale: 0.6 + 0.4 * logoIn,
                  child: Opacity(
                    opacity: logoIn.clamp(0.0, 1.0),
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.storefront_rounded, size: 54, color: AppColors.primaryDark),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Opacity(
                  opacity: textIn,
                  child: Transform.translate(
                    offset: Offset(0, 12 * (1 - textIn)),
                    child: const Column(
                      children: [
                        Text(
                          'SALES FIELD',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Kunjungan rapi, laporan cepat',
                          style: TextStyle(color: Color(0xFFBFDBFE), fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 2),
                SizedBox(
                  height: 130,
                  width: double.infinity,
                  child: CustomPaint(painter: _VanPainter(t)),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 64),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: Curves.easeInOut.transform(t),
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.15),
                      valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _loadingText(t),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12),
                ),
                const Spacer(),
              ],
            ),
          );
        },
      ),
    );
  }

  String _loadingText(double t) {
    if (t < 0.35) return 'Menyiapkan rute…';
    if (t < 0.7) return 'Memuat barang…';
    return 'Siap berangkat!';
  }
}

/// Mobil box salesman melaju dari kiri ke kanan, roda berputar,
/// garis jalan bergerak, paket kecil memantul di atap.
class _VanPainter extends CustomPainter {
  _VanPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final roadY = size.height - 24;

    // Jalan
    final road = Paint()..color = Colors.white.withValues(alpha: 0.12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, roadY - 2, size.width, 26), const Radius.circular(4)),
      road,
    );
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final offset = (t * 900) % 48;
    for (double x = -offset; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, roadY + 11), Offset(x + 22, roadY + 11), dash);
    }

    // Posisi van
    final move = Curves.easeInOutCubic.transform(t);
    final x = -140 + (size.width + 160) * move;
    final bounce = math.sin(t * math.pi * 14).abs() * 2.5;
    final baseY = roadY - 6 - bounce;

    // Garis kecepatan
    final speed = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final y = baseY - 40 + i * 12;
      canvas.drawLine(Offset(x - 18 - i * 8, y), Offset(x - 48 - i * 8, y), speed);
    }

    // Bak box
    final body = Paint()..color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x, baseY - 58, 88, 50), const Radius.circular(6)),
      body,
    );
    // Logo di bak
    final logo = Paint()..color = AppColors.accent;
    canvas.drawCircle(Offset(x + 44, baseY - 33), 13, logo);
    final tp = TextPainter(
      text: const TextSpan(
        text: 'S',
        style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w900, fontSize: 16),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(x + 44 - tp.width / 2, baseY - 33 - tp.height / 2));

    // Kabin
    final cab = Paint()..color = AppColors.accent;
    final cabPath = Path()
      ..moveTo(x + 90, baseY - 8)
      ..lineTo(x + 90, baseY - 44)
      ..lineTo(x + 112, baseY - 44)
      ..lineTo(x + 126, baseY - 26)
      ..lineTo(x + 126, baseY - 8)
      ..close();
    canvas.drawPath(cabPath, cab);
    final window = Paint()..color = const Color(0xFFBFDBFE);
    final winPath = Path()
      ..moveTo(x + 96, baseY - 28)
      ..lineTo(x + 96, baseY - 39)
      ..lineTo(x + 109, baseY - 39)
      ..lineTo(x + 118, baseY - 28)
      ..close();
    canvas.drawPath(winPath, window);
    // Lampu
    canvas.drawCircle(Offset(x + 124, baseY - 15), 2.5, Paint()..color = Colors.yellow.shade200);

    // Paket memantul di atap
    final hop = math.sin(t * math.pi * 7).abs() * 6;
    final box = Paint()..color = const Color(0xFFD97706);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + 20, baseY - 74 - hop, 18, 14), const Radius.circular(2)),
      box,
    );
    canvas.drawLine(
      Offset(x + 29, baseY - 74 - hop),
      Offset(x + 29, baseY - 60 - hop),
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..strokeWidth = 2,
    );

    // Roda
    _wheel(canvas, Offset(x + 22, baseY - 4));
    _wheel(canvas, Offset(x + 106, baseY - 4));
  }

  void _wheel(Canvas canvas, Offset c) {
    canvas.drawCircle(c, 11, Paint()..color = const Color(0xFF0F172A));
    canvas.drawCircle(c, 5, Paint()..color = const Color(0xFF94A3B8));
    final spoke = Paint()
      ..color = const Color(0xFF94A3B8)
      ..strokeWidth = 2;
    final a = t * math.pi * 24;
    for (var i = 0; i < 3; i++) {
      final ang = a + i * math.pi * 2 / 3;
      canvas.drawLine(c, c + Offset(math.cos(ang) * 9, math.sin(ang) * 9), spoke);
    }
  }

  @override
  bool shouldRepaint(covariant _VanPainter old) => old.t != t;
}
