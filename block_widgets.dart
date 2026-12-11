import 'dart:math';
import 'package:flutter/material.dart';
import '../models/block_models.dart';

/// Draws a single ultra-glossy 3D beveled puzzle tile matching all 4 themes + special blocks
class GlossyBlockTile extends StatelessWidget {
  final GridCell cell;
  final String themeId;
  final double size;
  final bool ghost;
  final bool highlightClear;

  const GlossyBlockTile({
    super.key,
    required this.cell,
    required this.themeId,
    required this.size,
    this.ghost = false,
    this.highlightClear = false,
  });

  @override
  Widget build(BuildContext context) {
    final pair = BlockPalettes.getPair(themeId, cell.colorIndex);
    final isMidnight = themeId == 'midnight_gold';
    final isNeon = themeId == 'neon_cyber';
    final isCrystal = themeId == 'crystal_gem';

    Gradient bgGradient;
    if (cell.type == CellType.rainbow) {
      bgGradient = const SweepGradient(
        colors: [
          Color(0xFFFF4B6E),
          Color(0xFFFFD54F),
          Color(0xFF39E66C),
          Color(0xFF2CEEF0),
          Color(0xFFC06BFF),
          Color(0xFFFF4B6E),
        ],
      );
    } else if (cell.type == CellType.ice) {
      bgGradient = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD6F7FF), Color(0xFF5BC8F5)],
      );
    } else if (cell.type == CellType.bomb) {
      bgGradient = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF424756), Color(0xFF1A1D24)],
      );
    } else if (cell.type == CellType.star) {
      bgGradient = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFEE88), Color(0xFFD98200)],
      );
    } else {
      bgGradient = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: highlightClear
            ? [Colors.white, pair[0]]
            : [pair[0], pair[1]],
      );
    }

    return Opacity(
      opacity: ghost ? 0.42 : 1.0,
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.04),
        child: Container(
          decoration: BoxDecoration(
            gradient: bgGradient,
            borderRadius: BorderRadius.circular(size * 0.2),
            border: Border.all(
              color: highlightClear
                  ? Colors.white
                  : isMidnight
                      ? const Color(0xFFFFD54F)
                      : isNeon
                          ? pair[0].withAlpha(235)
                          : Colors.white.withAlpha(110),
              width: isMidnight ? 1.6 : 1.2,
            ),
            boxShadow: ghost
                ? null
                : [
                    BoxShadow(
                      color: (highlightClear
                              ? const Color(0xFFFFE57F)
                              : isMidnight
                                  ? const Color(0xFFFFD54F)
                                  : pair[0])
                          .withAlpha(highlightClear ? 200 : 105),
                      blurRadius: highlightClear ? 12 : 6,
                      spreadRadius: highlightClear ? 1 : 0,
                    ),
                  ],
          ),
          child: Stack(
            children: [
              // 3D Beveled inner facet
              Positioned.fill(
                child: Container(
                  margin: EdgeInsets.all(size * 0.14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.1),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withAlpha(isCrystal ? 140 : 85),
                        Colors.transparent,
                        Colors.black.withAlpha(55),
                      ],
                    ),
                    border: isMidnight
                        ? Border.all(
                            color: const Color(0xFFFFD54F).withAlpha(150),
                            width: 0.8,
                          )
                        : null,
                  ),
                ),
              ),
              // Top glossy specular highlight
              Positioned(
                top: size * 0.08,
                left: size * 0.14,
                right: size * 0.14,
                height: size * 0.22,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(size * 0.1),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withAlpha(isCrystal ? 170 : 110),
                        Colors.white.withAlpha(0),
                      ],
                    ),
                  ),
                ),
              ),
              // Special block overlays
              if (cell.type == CellType.star)
                Center(
                  child: Icon(
                    Icons.star_rounded,
                    color: Colors.white,
                    size: size * 0.62,
                  ),
                ),
              if (cell.type == CellType.ice)
                Center(
                  child: Icon(
                    Icons.ac_unit_rounded,
                    color: Colors.white.withAlpha(220),
                    size: size * 0.52,
                  ),
                ),
              if (cell.type == CellType.bomb)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: const Color(0xFFFF5252), width: 1),
                    ),
                    child: Text(
                      '${cell.hp}',
                      style: TextStyle(
                        color: const Color(0xFFFF5252),
                        fontSize: size * 0.34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders a whole multi-cell piece (for tray, dragging, or theme previews)
class BlockPieceWidget extends StatelessWidget {
  final BlockPiece piece;
  final String themeId;
  final double cellSize;

  const BlockPieceWidget({
    super.key,
    required this.piece,
    required this.themeId,
    required this.cellSize,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(piece.rows, (r) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(piece.cols, (c) {
            if (piece.shape[r][c] == 0) {
              return SizedBox(width: cellSize, height: cellSize);
            }
            return GlossyBlockTile(
              cell: GridCell(
                colorIndex: piece.colorIndex,
                type: piece.specialType,
              ),
              themeId: themeId,
              size: cellSize,
            );
          }),
        );
      }),
    );
  }
}

/// Deep cosmic starfield & nebula background matching uploaded mockups
class CosmicBackground extends StatelessWidget {
  final Widget child;
  final String boardTheme;

  const CosmicBackground({
    super.key,
    required this.child,
    this.boardTheme = 'cosmic_dark',
  });

  @override
  Widget build(BuildContext context) {
    final colors = boardTheme == 'midnight_obsidian'
        ? [const Color(0xFF0A0C12), const Color(0xFF151924), const Color(0xFF07080D)]
        : boardTheme == 'nebula_violet'
            ? [const Color(0xFF160E35), const Color(0xFF28134A), const Color(0xFF0D0B24)]
            : [const Color(0xFF0E1535), const Color(0xFF141D44), const Color(0xFF0B1026)];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _StarfieldPainter()),
          ),
          child,
        ],
      ),
    );
  }
}

class _StarfieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(2026);
    final starPaint = Paint();
    for (int i = 0; i < 65; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final r = 0.6 + rng.nextDouble() * 1.6;
      starPaint.color = Colors.white.withAlpha(45 + rng.nextInt(140));
      canvas.drawCircle(Offset(x, y), r, starPaint);
    }

    // Subtle soft cosmic glows
    final glow1 = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFF6B21A8).withAlpha(45), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.2, size.height * 0.25),
        radius: size.width * 0.55,
      ));
    canvas.drawCircle(Offset(size.width * 0.2, size.height * 0.25), size.width * 0.55, glow1);

    final glow2 = Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFF00B4D8).withAlpha(35), Colors.transparent],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.85, size.height * 0.72),
        radius: size.width * 0.5,
      ));
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.72), size.width * 0.5, glow2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Bold 3D Glossy "BLOCK NOVA" Title Logo matching loading & home mockups
class BlockNovaLogo extends StatelessWidget {
  final double scale;
  const BlockNovaLogo({super.key, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: scale,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _GradientStrokeText(
            text: 'BLOCK',
            fontSize: 54,
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF7DF9FF), Color(0xFF38BDF8), Color(0xFFC084FC)],
            ),
            strokeColor: const Color(0xFF192452),
          ),
          Transform.translate(
            offset: const Offset(0, -14),
            child: _GradientStrokeText(
              text: 'NOVA',
              fontSize: 60,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFF59D), Color(0xFFFFB300), Color(0xFFFF6F00)],
              ),
              strokeColor: const Color(0xFF281845),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientStrokeText extends StatelessWidget {
  final String text;
  final double fontSize;
  final Gradient gradient;
  final Color strokeColor;

  const _GradientStrokeText({
    required this.text,
    required this.fontSize,
    required this.gradient,
    required this.strokeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Text(
          text,
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
            letterSpacing: 3,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 9
              ..color = strokeColor,
            shadows: [
              Shadow(
                color: const Color(0xFF00E5FF).withAlpha(110),
                blurRadius: 18,
              ),
            ],
          ),
        ),
        ShaderMask(
          shaderCallback: (bounds) => gradient.createShader(bounds),
          child: Text(
            text,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              letterSpacing: 3,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// Juicy 3D Rounded Play Store Button
class JuicyButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final List<Color> colors;
  final Color borderColor;
  final VoidCallback onTap;
  final double height;

  const JuicyButton({
    super.key,
    required this.label,
    required this.icon,
    required this.colors,
    required this.borderColor,
    required this.onTap,
    this.height = 68,
  });

  @override
  State<JuicyButton> createState() => _JuicyButtonState();
}

class _JuicyButtonState extends State<JuicyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 90),
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: widget.colors,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: widget.borderColor, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: widget.colors.last.withAlpha(150),
                offset: const Offset(0, 6),
                blurRadius: 14,
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 4,
                left: 14,
                right: 14,
                height: widget.height * 0.34,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withAlpha(110),
                        Colors.white.withAlpha(0),
                      ],
                    ),
                  ),
                ),
              ),
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(widget.icon, color: Colors.white, size: 30),
                    const SizedBox(width: 10),
                    Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        shadows: [
                          Shadow(
                            color: Colors.black45,
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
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
