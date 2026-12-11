import 'dart:math';
import 'package:flutter/material.dart';

enum CellType { normal, rainbow, ice, bomb, star }

class GridCell {
  final int colorIndex; // 0..5
  final CellType type;
  int hp; // For ice blocks (2 hits) or bomb countdown moves

  GridCell({
    required this.colorIndex,
    this.type = CellType.normal,
    this.hp = 1,
  });

  GridCell copy() => GridCell(colorIndex: colorIndex, type: type, hp: hp);
}

class BlockPiece {
  List<List<int>> shape; // 1 = filled, 0 = empty
  int colorIndex;
  CellType specialType;

  BlockPiece({
    required this.shape,
    required this.colorIndex,
    this.specialType = CellType.normal,
  });

  int get rows => shape.length;
  int get cols => shape[0].length;

  int get cellCount {
    int c = 0;
    for (final row in shape) {
      for (final v in row) {
        if (v == 1) c++;
      }
    }
    return c;
  }

  void rotateClockwise() {
    final r = rows;
    final c = cols;
    final rotated = List.generate(c, (i) => List.generate(r, (j) => shape[r - 1 - j][i]));
    shape = rotated;
  }

  BlockPiece copy() => BlockPiece(
        shape: shape.map((r) => List<int>.from(r)).toList(),
        colorIndex: colorIndex,
        specialType: specialType,
      );
}

class PieceLibrary {
  static final List<List<List<int>>> allShapes = [
    // Single & lines
    [[1]],
    [[1, 1]],
    [[1], [1]],
    [[1, 1, 1]],
    [[1], [1], [1]],
    [[1, 1, 1, 1]],
    [[1], [1], [1], [1]],
    [[1, 1, 1, 1, 1]],
    [[1], [1], [1], [1], [1]],
    // Squares
    [[1, 1], [1, 1]],
    [[1, 1, 1], [1, 1, 1], [1, 1, 1]],
    [[1, 1, 1], [1, 1, 1]],
    [[1, 1], [1, 1], [1, 1]],
    // L shapes
    [[1, 0], [1, 1]],
    [[0, 1], [1, 1]],
    [[1, 1], [1, 0]],
    [[1, 1], [0, 1]],
    [[1, 0], [1, 0], [1, 1]],
    [[0, 1], [0, 1], [1, 1]],
    [[1, 1, 1], [1, 0, 0]],
    [[1, 1, 1], [0, 0, 1]],
    [[1, 0, 0], [1, 0, 0], [1, 1, 1]],
    [[0, 0, 1], [0, 0, 1], [1, 1, 1]],
    // T shapes
    [[1, 1, 1], [0, 1, 0]],
    [[0, 1, 0], [1, 1, 1]],
    [[1, 0], [1, 1], [1, 0]],
    [[0, 1], [1, 1], [0, 1]],
    // Z / S shapes
    [[1, 1, 0], [0, 1, 1]],
    [[0, 1, 1], [1, 1, 0]],
    [[1, 0], [1, 1], [0, 1]],
    [[0, 1], [1, 1], [1, 0]],
  ];

  static BlockPiece randomPiece(Random rng, {bool allowSpecial = false}) {
    final shape = allShapes[rng.nextInt(allShapes.length)]
        .map((r) => List<int>.from(r))
        .toList();
    CellType special = CellType.normal;
    if (allowSpecial && rng.nextDouble() < 0.08) {
      special = rng.nextBool() ? CellType.rainbow : CellType.star;
    }
    return BlockPiece(
      shape: shape,
      colorIndex: rng.nextInt(6),
      specialType: special,
    );
  }
}

class AdventureLevelConfig {
  final int levelNumber;
  final String chapterName;
  final int targetScore;
  final int maxMoves;
  final List<List<GridCell?>> initialGrid;

  AdventureLevelConfig({
    required this.levelNumber,
    required this.chapterName,
    required this.targetScore,
    required this.maxMoves,
    required this.initialGrid,
  });

  static const List<String> chapterTitles = [
    'NEON SKY',
    'COSMIC NEBULA',
    'CRYSTAL ABYSS',
    'SOLAR CORE',
    'QUANTUM DRIFT',
    'STARLIGHT CITADEL',
    'ASTRAL VORTEX',
    'NOVA HORIZON',
  ];

  static String getChapterName(int chapterIndex) {
    return chapterTitles[chapterIndex % chapterTitles.length];
  }

  /// Deterministic procedural generator for Levels 1 to 1,000!
  static AdventureLevelConfig generate(int level) {
    final rng = Random(level * 9973 + 42);
    final chapterIdx = (level - 1) ~/ 15;
    final targetScore = 1200 + (level * 420);
    final maxMoves = (22 + (level % 10) * 2).clamp(20, 42);

    final grid = List.generate(8, (_) => List<GridCell?>.filled(8, null));

    // Pre-populate artistic symmetrical starter pattern for variety
    final prefillCount = (6 + (level % 14)).clamp(6, 20);
    for (int i = 0; i < prefillCount; i++) {
      final r = 1 + rng.nextInt(6);
      final c = 1 + rng.nextInt(6);
      if (grid[r][c] != null) continue;
      CellType type = CellType.normal;
      int hp = 1;
      if (level >= 5 && i == 0) {
        type = CellType.ice;
        hp = 2;
      } else if (level >= 10 && i == 1) {
        type = CellType.star;
      } else if (level >= 15 && i == 2) {
        type = CellType.bomb;
        hp = 10;
      }
      grid[r][c] = GridCell(
        colorIndex: rng.nextInt(6),
        type: type,
        hp: hp,
      );
    }

    return AdventureLevelConfig(
      levelNumber: level,
      chapterName: getChapterName(chapterIdx),
      targetScore: targetScore,
      maxMoves: maxMoves,
      initialGrid: grid,
    );
  }
}

class BlockPalettes {
  static const List<List<Color>> neonCyber = [
    [Color(0xFFFF4B6E), Color(0xFFB71C3A)], // Ruby Red
    [Color(0xFF3DA9FC), Color(0xFF1557B0)], // Sapphire Blue
    [Color(0xFF39E66C), Color(0xFF118A3B)], // Emerald Green
    [Color(0xFFFFD54F), Color(0xFFD98200)], // Amber Gold
    [Color(0xFFC06BFF), Color(0xFF6B21A8)], // Amethyst Purple
    [Color(0xFF2CEEF0), Color(0xFF008B9E)], // Electric Cyan
  ];

  static const List<List<Color>> luxuryWood = [
    [Color(0xFFD28A4E), Color(0xFF8C4E20)],
    [Color(0xFFB8743E), Color(0xFF703A14)],
    [Color(0xFFE0A463), Color(0xFF9E6126)],
    [Color(0xFFC98249), Color(0xFF7E4518)],
    [Color(0xFFA86432), Color(0xFF633210)],
    [Color(0xFFD9985B), Color(0xFF915622)],
  ];

  static const List<List<Color>> crystalGem = [
    [Color(0xFFFF7EB3), Color(0xFFBF1E6C)],
    [Color(0xFF7AD7F0), Color(0xFF1A73E8)],
    [Color(0xFF7BF1A8), Color(0xFF00A86B)],
    [Color(0xFFFFE680), Color(0xFFE59800)],
    [Color(0xFFD99BFF), Color(0xFF7B2CBF)],
    [Color(0xFF90F1EF), Color(0xFF0096C7)],
  ];

  static const List<List<Color>> midnightGold = [
    [Color(0xFF3B3E4A), Color(0xFF14161D)],
    [Color(0xFF32394A), Color(0xFF121621)],
    [Color(0xFF423E33), Color(0xFF1B1810)],
    [Color(0xFF4A422B), Color(0xFF1E1A0E)],
    [Color(0xFF3D344A), Color(0xFF181221)],
    [Color(0xFF2E3F47), Color(0xFF10191E)],
  ];

  static List<Color> getPair(String themeId, int index) {
    final i = index.abs() % 6;
    switch (themeId) {
      case 'luxury_wood':
        return luxuryWood[i];
      case 'crystal_gem':
        return crystalGem[i];
      case 'midnight_gold':
        return midnightGold[i];
      default:
        return neonCyber[i];
    }
  }
}
