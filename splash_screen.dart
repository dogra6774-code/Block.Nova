import 'dart:math';
import 'package:flutter/material.dart';
import '../services/sound_service.dart';
import 'loading_screen.dart';

class ProStudioSplashScreen extends StatefulWidget {
  const ProStudioSplashScreen({super.key});

  @override
  State<ProStudioSplashScreen> createState() => _ProStudioSplashScreenState();
}

class _ProStudioSplashScreenState extends State<ProStudioSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  late final Animation<double> _flareWidth;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    // 0.0-0.15 pure black -> 0.15-0.45 fade in -> 0.45-0.80 hold -> 0.80-1.0 fade out
    _opacity = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 15),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 30,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 35),
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 0.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
    ]).animate(_controller);

    _scale = Tween<double>(begin: 0.92, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _flareWidth = TweenSequence<double>([
      TweenSequenceItem(tween: ConstantTween(0.0), weight: 20),
      TweenSequenceItem(
        tween: Tween(begin: 0.0, end: 1.0).chain(CurveTween(curve: Curves.easeOutExpo)),
        weight: 35,
      ),
      TweenSequenceItem(tween: ConstantTween(1.0), weight: 45),
    ]).animate(_controller);

    Future.delayed(const Duration(milliseconds: 450), () {
      SoundService.instance.play('splash');
    });

    _controller.forward().whenComplete(() {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) => const LoadingScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Pure pitch-black AMOLED
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Opacity(
              opacity: _opacity.value,
              child: Transform.scale(
                scale: _scale.value,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Glowing Hexagonal Prism Emblem
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: CustomPaint(painter: _HexPrismPainter()),
                    ),
                    const SizedBox(height: 20),
                    // PRO STUDIO metallic + glowing cyan text
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.white,
                              Color(0xFFD0D7E2),
                              Color(0xFF8C96A8),
                              Colors.white,
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            'PRO ',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Color(0xFFB2F7FF),
                              Color(0xFF29D3FF),
                              Color(0xFF0288D1),
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            'STUDIO',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  color: Color(0xFF00E5FF),
                                  blurRadius: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Thin horizontal neon cyan light flare
                    Container(
                      width: 280 * _flareWidth.value,
                      height: 2.5,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Colors.transparent,
                            Color(0xFF00E5FF),
                            Colors.white,
                            Color(0xFF00E5FF),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF00E5FF).withAlpha(180),
                            blurRadius: 14,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HexPrismPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.44;
    final innerR = size.width * 0.24;

    List<Offset> hexPoints(double r) => List.generate(6, (i) {
          final a = (pi / 3) * i - pi / 2;
          return Offset(center.dx + r * cos(a), center.dy + r * sin(a));
        });

    final outer = hexPoints(outerR);
    final inner = hexPoints(innerR);

    final glowPaint = Paint()
      ..color = const Color(0xFF00E5FF).withAlpha(120)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    final linePaint = Paint()
      ..color = const Color(0xFFD6FAFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final outerPath = Path()..addPolygon(outer, true);
    final innerPath = Path()..addPolygon(inner, true);

    canvas.drawPath(outerPath, glowPaint);
    canvas.drawPath(outerPath, linePaint);
    canvas.drawPath(innerPath, linePaint);

    // Facet spokes
    for (int i = 0; i < 6; i++) {
      canvas.drawLine(outer[i], inner[i], linePaint);
      canvas.drawLine(
        outer[i],
        inner[(i + 1) % 6],
        linePaint..color = const Color(0xFF7BE8FF).withAlpha(140),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
