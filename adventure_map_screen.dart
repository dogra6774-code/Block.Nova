import 'dart:math';
import 'package:flutter/material.dart';
import '../models/block_models.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/block_widgets.dart';
import 'game_screen.dart';

class AdventureMapScreen extends StatefulWidget {
  const AdventureMapScreen({super.key});

  @override
  State<AdventureMapScreen> createState() => _AdventureMapScreenState();
}

class _AdventureMapScreenState extends State<AdventureMapScreen> {
  late int _chapterIndex;

  @override
  void initState() {
    super.initState();
    _chapterIndex = (GameData.instance.highestAdventureLevel - 1) ~/ 15;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameData.instance,
      builder: (context, _) {
        final data = GameData.instance;
        final startLevel = _chapterIndex * 15 + 1;
        final chapterStars = data.getChapterStars(_chapterIndex);

        return Scaffold(
          body: CosmicBackground(
            boardTheme: 'nebula_violet',
            child: SafeArea(
              child: Column(
                children: [
                  // TOP CHAPTER HEADER
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF241B4A).withAlpha(220),
                      border: const Border(
                        bottom: BorderSide(color: Color(0xFF7B61FF), width: 1.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black38,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.star_rounded, color: Color(0xFFFFD54F), size: 18),
                              const SizedBox(width: 4),
                              Text(
                                '$chapterStars / 45',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Column(
                          children: [
                            Text(
                              'CHAPTER ${_chapterIndex + 1}:',
                              style: const TextStyle(
                                color: Color(0xFFFFCA28),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              AdventureLevelConfig.getChapterName(_chapterIndex),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _chapterIndex > 0
                                  ? () => setState(() => _chapterIndex--)
                                  : null,
                              icon: const Icon(Icons.chevron_left, color: Colors.white),
                            ),
                            IconButton(
                              onPressed: _chapterIndex < 65
                                  ? () => setState(() => _chapterIndex++)
                                  : null,
                              icon: const Icon(Icons.chevron_right, color: Colors.white),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // WINDING NEON LEVEL PATH (15 Levels per Chapter up to 1,000!)
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        const rowHeight = 96.0;
                        final totalHeight = 15 * rowHeight + 80;
                        final width = constraints.maxWidth;

                        List<Offset> nodeCenters() {
                          return List.generate(15, (i) {
                            // Bottom (level 1) to Top (level 15)
                            final y = totalHeight - 70 - i * rowHeight;
                            final x = width * 0.5 + sin(i * 0.95) * (width * 0.28);
                            return Offset(x, y);
                          });
                        }

                        final centers = nodeCenters();
                        return SingleChildScrollView(
                          reverse: true,
                          child: SizedBox(
                            height: totalHeight,
                            width: width,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(
                                    painter: _PathPainter(
                                      centers: centers,
                                      unlockedCount:
                                          (data.highestAdventureLevel - startLevel + 1)
                                              .clamp(0, 15),
                                    ),
                                  ),
                                ),
                                ...List.generate(15, (i) {
                                  final lvl = startLevel + i;
                                  final pt = centers[i];
                                  final isCompleted = lvl < data.highestAdventureLevel;
                                  final isCurrent = lvl == data.highestAdventureLevel;
                                  final isLocked = lvl > data.highestAdventureLevel;
                                  final isChest = lvl % 10 == 0;
                                  final stars = data.levelStars[lvl] ?? 0;

                                  return Positioned(
                                    left: pt.dx - 38,
                                    top: pt.dy - 38,
                                    child: GestureDetector(
                                      onTap: isLocked
                                          ? null
                                          : () {
                                              SoundService.instance.play('click');
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => GameScreen(
                                                    isAdventure: true,
                                                    adventureLevel: lvl,
                                                  ),
                                                ),
                                              );
                                            },
                                      child: SizedBox(
                                        width: 76,
                                        child: Column(
                                          children: [
                                            if (isCurrent)
                                              const Icon(
                                                Icons.workspace_premium_rounded,
                                                color: Color(0xFFFFD54F),
                                                size: 24,
                                              ),
                                            Container(
                                              width: isCurrent ? 64 : 56,
                                              height: isCurrent ? 64 : 56,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: isCurrent
                                                    ? const LinearGradient(
                                                        colors: [
                                                          Color(0xFF40E0FF),
                                                          Color(0xFF0288D1)
                                                        ],
                                                      )
                                                    : isCompleted
                                                        ? const LinearGradient(
                                                            colors: [
                                                              Color(0xFFFFE066),
                                                              Color(0xFFD98200)
                                                            ],
                                                          )
                                                        : LinearGradient(
                                                            colors: [
                                                              const Color(0xFF3E4A70)
                                                                  .withAlpha(200),
                                                              const Color(0xFF1F2744)
                                                                  .withAlpha(220),
                                                            ],
                                                          ),
                                                border: Border.all(
                                                  color: isCurrent
                                                      ? const Color(0xFF80F5FF)
                                                      : isCompleted
                                                          ? const Color(0xFFFFF59D)
                                                          : Colors.white30,
                                                  width: isCurrent ? 3.5 : 2,
                                                ),
                                                boxShadow: [
                                                  if (isCurrent || isChest)
                                                    BoxShadow(
                                                      color: (isCurrent
                                                              ? const Color(0xFF00E5FF)
                                                              : const Color(0xFFFFD54F))
                                                          .withAlpha(170),
                                                      blurRadius: 18,
                                                      spreadRadius: 2,
                                                    ),
                                                ],
                                              ),
                                              child: Center(
                                                child: isChest && isLocked
                                                    ? const Icon(
                                                        Icons.inventory_2_rounded,
                                                        color: Color(0xFFFFD54F),
                                                        size: 28,
                                                      )
                                                    : isLocked
                                                        ? Column(
                                                            mainAxisSize: MainAxisSize.min,
                                                            children: [
                                                              const Icon(Icons.lock,
                                                                  color: Colors.white54,
                                                                  size: 16),
                                                              Text(
                                                                '$lvl',
                                                                style: const TextStyle(
                                                                  color: Colors.white60,
                                                                  fontWeight: FontWeight.w800,
                                                                  fontSize: 13,
                                                                ),
                                                              ),
                                                            ],
                                                          )
                                                        : Text(
                                                            '$lvl',
                                                            style: const TextStyle(
                                                              color: Colors.white,
                                                              fontWeight: FontWeight.w900,
                                                              fontSize: 22,
                                                              shadows: [
                                                                Shadow(
                                                                    color: Colors.black45,
                                                                    blurRadius: 4)
                                                              ],
                                                            ),
                                                          ),
                                              ),
                                            ),
                                            if (isCompleted)
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: List.generate(
                                                  3,
                                                  (s) => Icon(
                                                    Icons.star_rounded,
                                                    size: 16,
                                                    color: s < stars
                                                        ? const Color(0xFFFFD54F)
                                                        : Colors.white24,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PathPainter extends CustomPainter {
  final List<Offset> centers;
  final int unlockedCount;

  _PathPainter({required this.centers, required this.unlockedCount});

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < centers.length - 1; i++) {
      final p1 = centers[i];
      final p2 = centers[i + 1];
      final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(p1.dx, mid.dy, mid.dx, mid.dy)
        ..quadraticBezierTo(p2.dx, mid.dy, p2.dx, p2.dy);

      final isLit = i < unlockedCount - 1;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = isLit
            ? const Color(0xFFFFE082).withAlpha(200)
            : const Color(0xFF7B61FF).withAlpha(90);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
