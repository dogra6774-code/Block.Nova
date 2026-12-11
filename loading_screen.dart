import 'dart:math';
import 'package:flutter/material.dart';
import '../models/block_models.dart';
import '../services/ad_service.dart';
import '../services/storage_service.dart';
import '../widgets/block_widgets.dart';
import 'home_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<String> _tips = [
    'TIP: Clear multiple lines at once for massive NOVA COMBO multipliers!',
    'TIP: Unlock Crystal Gem & Midnight Gold themes in the Themes Shop.',
    'TIP: Spin the Lucky Wheel daily for free Bombs, Hammers & Diamonds.',
    'TIP: Use Rotate or Hammer boosters whenever the board gets tight!',
  ];
  late final String _tip;

  @override
  void initState() {
    super.initState();
    _tip = _tips[Random().nextInt(_tips.length)];
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _boot();
  }

  Future<void> _boot() async {
    _controller.forward();
    await GameData.instance.init();
    await AdService.instance.init();
    await Future.delayed(const Duration(milliseconds: 2700));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CosmicBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Column(
              children: [
                const SizedBox(height: 16),
                const BlockNovaLogo(scale: 1.05),
                const Spacer(),
                // Dynamic Tilted 3D Crystal Board Artwork Preview
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final floatY = sin(_controller.value * 2 * pi) * 8;
                    return Transform.translate(
                      offset: Offset(0, floatY),
                      child: Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.0015)
                          ..rotateX(0.32)
                          ..rotateZ(-0.18),
                        child: Container(
                          width: 230,
                          height: 230,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF101938).withAlpha(220),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: const Color(0xFF42E8FF),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00E5FF).withAlpha(100),
                                blurRadius: 28,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 6,
                              mainAxisSpacing: 3,
                              crossAxisSpacing: 3,
                            ),
                            itemCount: 36,
                            itemBuilder: (_, idx) {
                              const filled = {
                                14: 3, 20: 3, 26: 3, 27: 1, 28: 1,
                                30: 4, 31: 0, 32: 1, 33: 1, 34: 2, 35: 2,
                                21: 5, 22: 5, 23: 5, 16: 5, 29: 2,
                              };
                              final c = filled[idx];
                              if (c == null) {
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white.withAlpha(14),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                );
                              }
                              return GlossyBlockTile(
                                cell: GridCell(colorIndex: c),
                                themeId: 'crystal_gem',
                                size: 32,
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const Spacer(),
                // Holographic Cyan Loading Bar
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final pct = (_controller.value * 100).round().clamp(0, 100);
                    return Column(
                      children: [
                        const Text(
                          'LOADING...',
                          style: TextStyle(
                            color: Color(0xFF7BE8FF),
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 28,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0B142E),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFF00E5FF),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF00E5FF).withAlpha(80),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              FractionallySizedBox(
                                widthFactor: _controller.value.clamp(0.05, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(10),
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF0288D1),
                                        Color(0xFF00E5FF),
                                        Color(0xFFB2F7FF),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Center(
                                child: Text(
                                  '$pct%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                    shadows: [
                                      Shadow(color: Colors.black, blurRadius: 4)
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _tip,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withAlpha(170),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
                Text(
                  'PRO STUDIO',
                  style: TextStyle(
                    color: Colors.white.withAlpha(110),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
