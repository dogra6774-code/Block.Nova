import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/block_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/block_widgets.dart';
import '../widgets/dialogs.dart';

class _BurstParticle {
  double x, y, vx, vy, size, life;
  final Color color;
  _BurstParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    this.life = 1.0,
  });
}

class _FloatingPopup {
  final String text;
  final Offset pos;
  final Color color;
  double life = 1.0;
  _FloatingPopup({required this.text, required this.pos, required this.color});
}

class GameScreen extends StatefulWidget {
  final bool isAdventure;
  final int adventureLevel;

  const GameScreen({
    super.key,
    required this.isAdventure,
    this.adventureLevel = 1,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  static const int gridSize = 8;
  final Random _rng = Random();

  late List<List<GridCell?>> _grid;
  List<BlockPiece?> _tray = [null, null, null];

  int _score = 0;
  int _combo = 0;
  int _movesLeft = 25;
  int _targetScore = 2000;
  AdventureLevelConfig? _levelConfig;

  // Dragging state
  int? _draggingTrayIdx;
  Offset _dragGlobalPos = Offset.zero;
  int? _hoverRow;
  int? _hoverCol;
  Set<int> _previewClearRows = {};
  Set<int> _previewClearCols = {};

  // Active target booster ('hammer' or 'rocket' or 'bomb')
  String? _activeTool;

  // Board key for exact pixel-to-cell mapping
  final GlobalKey _boardKey = GlobalKey();
  double _cellPx = 38;

  // VFX state
  final List<_BurstParticle> _particles = [];
  final List<_FloatingPopup> _popups = [];
  String? _comboBannerText;
  String? _comboSubText;
  Timer? _vfxTimer;
  double _shakeOffset = 0;
  bool _gameEnded = false;

  @override
  void initState() {
    super.initState();
    _initGame();
    _vfxTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tickVfx());
  }

  @override
  void dispose() {
    _vfxTimer?.cancel();
    super.dispose();
  }

  void _initGame() {
    _score = 0;
    _combo = 0;
    _activeTool = null;
    _gameEnded = false;
    if (widget.isAdventure) {
      _levelConfig = AdventureLevelConfig.generate(widget.adventureLevel);
      _grid = _levelConfig!.initialGrid
          .map((row) => row.map((c) => c?.copy()).toList())
          .toList();
      _targetScore = _levelConfig!.targetScore;
      _movesLeft = _levelConfig!.maxMoves;
    } else {
      _grid = List.generate(gridSize, (_) => List<GridCell?>.filled(gridSize, null));
    }
    _refillTray();
  }

  void _refillTray() {
    _tray = List.generate(
      3,
      (_) => PieceLibrary.randomPiece(_rng, allowSpecial: widget.isAdventure),
    );
    setState(() {});
    _checkNoMoves();
  }

  bool _canPlace(BlockPiece piece, int startR, int startC) {
    for (int r = 0; r < piece.rows; r++) {
      for (int c = 0; c < piece.cols; c++) {
        if (piece.shape[r][c] == 1) {
          final nr = startR + r;
          final nc = startC + c;
          if (nr < 0 || nr >= gridSize || nc < 0 || nc >= gridSize) return false;
          if (_grid[nr][nc] != null) return false;
        }
      }
    }
    return true;
  }

  bool _hasAnyValidMove() {
    for (final piece in _tray) {
      if (piece == null) continue;
      for (int r = 0; r < gridSize; r++) {
        for (int c = 0; c < gridSize; c++) {
          if (_canPlace(piece, r, c)) return true;
        }
      }
    }
    return false;
  }

  void _updateHoverFromGlobal(Offset globalPos) {
    final piece = _draggingTrayIdx != null ? _tray[_draggingTrayIdx!] : null;
    final box = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (piece == null || box == null) return;

    final boardTopLeft = box.localToGlobal(Offset.zero);
    final boardSize = box.size.width;
    _cellPx = boardSize / gridSize;

    // Lift dragged piece slightly above finger so thumb never hides target cells
    final liftedPos = globalPos - Offset(0, _cellPx * 2.2);
    final pieceW = piece.cols * _cellPx;
    final pieceH = piece.rows * _cellPx;

    final relX = liftedPos.dx - boardTopLeft.dx - pieceW / 2;
    final relY = liftedPos.dy - boardTopLeft.dy - pieceH / 2;

    final col = (relX / _cellPx).round();
    final row = (relY / _cellPx).round();

    if (_canPlace(piece, row, col)) {
      if (_hoverRow != row || _hoverCol != col) {
        _hoverRow = row;
        _hoverCol = col;
        _computePreviewClears(piece, row, col);
      }
    } else {
      _hoverRow = null;
      _hoverCol = null;
      _previewClearRows = {};
      _previewClearCols = {};
    }
  }

  void _computePreviewClears(BlockPiece piece, int startR, int startC) {
    final rows = <int>{};
    final cols = <int>{};
    bool isFilled(int r, int c) {
      if (_grid[r][c] != null) return true;
      final pr = r - startR;
      final pc = c - startC;
      if (pr >= 0 && pr < piece.rows && pc >= 0 && pc < piece.cols) {
        return piece.shape[pr][pc] == 1;
      }
      return false;
    }

    for (int r = 0; r < gridSize; r++) {
      if (List.generate(gridSize, (c) => isFilled(r, c)).every((v) => v)) {
        rows.add(r);
      }
    }
    for (int c = 0; c < gridSize; c++) {
      if (List.generate(gridSize, (r) => isFilled(r, c)).every((v) => v)) {
        cols.add(c);
      }
    }
    _previewClearRows = rows;
    _previewClearCols = cols;
  }

  void _onDragEnd() {
    final idx = _draggingTrayIdx;
    final r = _hoverRow;
    final c = _hoverCol;
    if (idx != null && r != null && c != null && _tray[idx] != null) {
      _placePiece(idx, r, c);
    }
    setState(() {
      _draggingTrayIdx = null;
      _hoverRow = null;
      _hoverCol = null;
      _previewClearRows = {};
      _previewClearCols = {};
    });
  }

  void _placePiece(int trayIdx, int startR, int startC) {
    final piece = _tray[trayIdx]!;
    for (int r = 0; r < piece.rows; r++) {
      for (int c = 0; c < piece.cols; c++) {
        if (piece.shape[r][c] == 1) {
          _grid[startR + r][startC + c] = GridCell(
            colorIndex: piece.colorIndex,
            type: piece.specialType,
          );
        }
      }
    }
    _tray[trayIdx] = null;
    _score += piece.cellCount * 10;
    if (widget.isAdventure) _movesLeft--;

    SoundService.instance.play('place');
    SoundService.instance.hapticLight();

    // Tick bomb blocks in adventure mode
    bool bombExploded = false;
    for (int r = 0; r < gridSize; r++) {
      for (int c = 0; c < gridSize; c++) {
        final cell = _grid[r][c];
        if (cell != null && cell.type == CellType.bomb) {
          cell.hp--;
          if (cell.hp <= 0) bombExploded = true;
        }
      }
    }

    _resolveLineClears();

    // Update best score live in Classic Mode
    if (!widget.isAdventure && _score > GameData.instance.classicBestScore) {
      GameData.instance.recordClassicScore(_score);
    }

    // Check Adventure Victory
    if (widget.isAdventure && _score >= _targetScore && !_gameEnded) {
      _triggerAdventureWin();
      return;
    }

    // Refill tray if all 3 pieces placed
    if (_tray.every((e) => e == null)) {
      _refillTray();
    }

    if (bombExploded || (widget.isAdventure && _movesLeft <= 0)) {
      _triggerGameOver();
    } else {
      _checkNoMoves();
    }
  }

  void _resolveLineClears() {
    final fullRows = <int>[];
    final fullCols = <int>[];

    for (int r = 0; r < gridSize; r++) {
      if (_grid[r].every((cell) => cell != null)) fullRows.add(r);
    }
    for (int c = 0; c < gridSize; c++) {
      bool full = true;
      for (int r = 0; r < gridSize; r++) {
        if (_grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) fullCols.add(c);
    }

    final lines = fullRows.length + fullCols.length;
    if (lines == 0) {
      _combo = 0;
      return;
    }

    _combo++;
    final bonus = lines * 180 * _combo + (lines >= 2 ? 300 * lines : 0);
    _score += bonus;
    GameData.instance.addCoins(lines * 15 * _combo);

    // Spawn particles and clear cells
    final toClear = <Point<int>>{};
    for (final r in fullRows) {
      for (int c = 0; c < gridSize; c++) {
        toClear.add(Point(r, c));
      }
    }
    for (final c in fullCols) {
      for (int r = 0; r < gridSize; r++) {
        toClear.add(Point(r, c));
      }
    }

    final theme = GameData.instance.equippedBlockTheme;
    for (final pt in toClear) {
      final cell = _grid[pt.x][pt.y];
      if (cell != null) {
        final pair = BlockPalettes.getPair(theme, cell.colorIndex);
        _spawnBurst(pt.x, pt.y, pair[0]);
        if (cell.type == CellType.star) {
          _score += 500;
          GameData.instance.addDiamonds(2);
        }
        if (cell.type == CellType.ice && cell.hp > 1) {
          cell.hp--;
        } else {
          _grid[pt.x][pt.y] = null;
        }
      }
    }

    // Floating score popup
    final centerRow = fullRows.isNotEmpty ? fullRows.first : 3;
    final centerCol = fullCols.isNotEmpty ? fullCols.first : 3;
    _popups.add(_FloatingPopup(
      text: '+$bonus',
      pos: Offset((centerCol + 0.5) * _cellPx, (centerRow + 0.5) * _cellPx),
      color: const Color(0xFFFFE57F),
    ));

    // Combo Banner & Screen Shake
    if (_combo >= 2 || lines >= 2) {
      SoundService.instance.play('combo');
      SoundService.instance.hapticHeavy();
      _shakeOffset = 7.0;
      _comboBannerText = _combo >= 2 ? 'COMBO x$_combo!' : '${lines}x BLAST!';
      _comboSubText = lines >= 3 || _combo >= 4
          ? 'AMAZING!'
          : lines == 2 || _combo == 3
              ? 'EXCELLENT!'
              : 'GREAT!';
      Future.delayed(const Duration(milliseconds: 1100), () {
        if (mounted) {
          setState(() {
            _comboBannerText = null;
            _comboSubText = null;
          });
        }
      });
    } else {
      SoundService.instance.play('clear');
      SoundService.instance.hapticMedium();
    }
  }

  void _spawnBurst(int row, int col, Color color) {
    final cx = (col + 0.5) * _cellPx;
    final cy = (row + 0.5) * _cellPx;
    for (int i = 0; i < 6; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final speed = 1.5 + _rng.nextDouble() * 4.2;
      _particles.add(_BurstParticle(
        x: cx,
        y: cy,
        vx: cos(angle) * speed,
        vy: sin(angle) * speed - 1.0,
        size: 3.5 + _rng.nextDouble() * 4.5,
        color: i % 2 == 0 ? color : const Color(0xFFFFE57F),
      ));
    }
  }

  void _tickVfx() {
    if (_particles.isEmpty && _popups.isEmpty && _shakeOffset == 0) return;
    setState(() {
      for (final p in _particles) {
        p.x += p.vx;
        p.y += p.vy;
        p.vy += 0.16;
        p.life -= 0.032;
      }
      _particles.removeWhere((p) => p.life <= 0);

      for (final pop in _popups) {
        pop.life -= 0.025;
      }
      _popups.removeWhere((p) => p.life <= 0);

      if (_shakeOffset.abs() > 0.3) {
        _shakeOffset = -_shakeOffset * 0.72;
      } else {
        _shakeOffset = 0;
      }
    });
  }

  void _checkNoMoves() {
    if (_gameEnded) return;
    if (!_hasAnyValidMove()) {
      Future.delayed(const Duration(milliseconds: 450), () {
        if (mounted && !_gameEnded && !_hasAnyValidMove()) {
          _triggerGameOver();
        }
      });
    }
  }

  void _triggerAdventureWin() {
    _gameEnded = true;
    SoundService.instance.play('win');
    SoundService.instance.hapticHeavy();
    final stars = _movesLeft >= 8 ? 3 : (_movesLeft >= 3 ? 2 : 1);
    final rewardCoins = 120 + widget.adventureLevel * 20;
    GameData.instance.completeAdventureLevel(widget.adventureLevel, stars);
    GameData.instance.addCoins(rewardCoins);
    AdService.instance.maybeShowInterstitial();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141D38),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFFD54F), width: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                3,
                (i) => Icon(
                  Icons.star_rounded,
                  size: i == 1 ? 56 : 42,
                  color: i < stars ? const Color(0xFFFFD54F) : Colors.white24,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'LEVEL ${widget.adventureLevel} CLEARED!',
              style: const TextStyle(
                color: Color(0xFFFFE57F),
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Score: $_score\n+$rewardCoins Coins Earned',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 15),
            ),
            const SizedBox(height: 20),
            JuicyButton(
              label: 'NEXT LEVEL',
              icon: Icons.arrow_forward_rounded,
              colors: const [Color(0xFF4CE88A), Color(0xFF00B87C)],
              borderColor: const Color(0xFFA7F3D0),
              height: 54,
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GameScreen(
                      isAdventure: true,
                      adventureLevel: widget.adventureLevel + 1,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _triggerGameOver() {
    _gameEnded = true;
    SoundService.instance.play('fail');
    if (!widget.isAdventure) {
      GameData.instance.recordClassicScore(_score);
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ReviveGameOverDialog(
        currentScore: _score,
        bestScore: GameData.instance.classicBestScore,
        onRevive: () {
          // Clear 3 middle rows + refresh tray + extra moves
          setState(() {
            for (int r = 2; r <= 4; r++) {
              for (int c = 0; c < gridSize; c++) {
                if (_grid[r][c] != null) {
                  _spawnBurst(r, c, const Color(0xFF00E5FF));
                  _grid[r][c] = null;
                }
              }
            }
            if (widget.isAdventure) _movesLeft += 8;
            _gameEnded = false;
          });
          _refillTray();
          SoundService.instance.play('combo');
        },
        onPlayAgain: () {
          AdService.instance.maybeShowInterstitial();
          setState(() => _initGame());
        },
      ),
    );
  }

  // BOOSTER ACTIONS (Use inventory or Watch AdMob Rewarded Ad)
  void _useRotateBooster() {
    void apply() {
      SoundService.instance.play('booster');
      setState(() {
        for (final p in _tray) {
          p?.rotateClockwise();
        }
      });
    }

    if (GameData.instance.rotateCount > 0) {
      GameData.instance.rotateCount--;
      GameData.instance.save();
      apply();
    } else {
      AdService.instance.showRewardedAd(
        context: context,
        rewardLabel: 'Rotate Pieces',
        onRewardEarned: apply,
      );
    }
  }

  void _useRefreshBooster() {
    void apply() {
      SoundService.instance.play('booster');
      _refillTray();
    }

    if (GameData.instance.refreshCount > 0) {
      GameData.instance.refreshCount--;
      GameData.instance.save();
      apply();
    } else {
      AdService.instance.showRewardedAd(
        context: context,
        rewardLabel: 'Refresh Pieces',
        onRewardEarned: apply,
      );
    }
  }

  void _selectGridTool(String tool) {
    final data = GameData.instance;
    final hasStock = (tool == 'hammer' && data.hammerCount > 0) ||
        (tool == 'rocket' && data.rocketCount > 0) ||
        (tool == 'bomb' && data.bombCount > 0);

    if (hasStock) {
      setState(() => _activeTool = _activeTool == tool ? null : tool);
      SoundService.instance.play('click');
    } else {
      AdService.instance.showRewardedAd(
        context: context,
        rewardLabel: '${tool.toUpperCase()} Booster',
        onRewardEarned: () {
          if (tool == 'hammer') data.hammerCount++;
          if (tool == 'rocket') data.rocketCount++;
          if (tool == 'bomb') data.bombCount++;
          data.save();
          setState(() => _activeTool = tool);
        },
      );
    }
  }

  void _applyGridToolAt(int r, int c) {
    if (_activeTool == null) return;
    final tool = _activeTool!;
    final data = GameData.instance;

    if (tool == 'hammer') {
      if (_grid[r][c] == null) return;
      data.hammerCount = max(0, data.hammerCount - 1);
      _spawnBurst(r, c, const Color(0xFFFF5252));
      _grid[r][c] = null;
    } else if (tool == 'rocket') {
      data.rocketCount = max(0, data.rocketCount - 1);
      for (int i = 0; i < gridSize; i++) {
        if (_grid[r][i] != null) {
          _spawnBurst(r, i, const Color(0xFF00E5FF));
          _grid[r][i] = null;
        }
      }
    } else if (tool == 'bomb') {
      data.bombCount = max(0, data.bombCount - 1);
      for (int dr = -1; dr <= 1; dr++) {
        for (int dc = -1; dc <= 1; dc++) {
          final nr = r + dr;
          final nc = c + dc;
          if (nr >= 0 && nr < gridSize && nc >= 0 && nc < gridSize) {
            if (_grid[nr][nc] != null) {
              _spawnBurst(nr, nc, const Color(0xFFFFB300));
              _grid[nr][nc] = null;
            }
          }
        }
      }
    }

    data.save();
    SoundService.instance.play('combo');
    SoundService.instance.hapticHeavy();
    setState(() {
      _activeTool = null;
      _shakeOffset = 6.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    final theme = data.equippedBlockTheme;
    final progress = (_score / _targetScore).clamp(0.0, 1.0);

    return Scaffold(
      body: CosmicBackground(
        boardTheme: data.equippedBoardTheme,
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // TOP HUD (Classic or Adventure)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: widget.isAdventure
                        ? _buildAdventureHeader(progress)
                        : _buildClassicHeader(data.classicBestScore),
                  ),

                  // COMBO INDICATOR PILL
                  SizedBox(
                    height: 28,
                    child: _combo >= 2
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Color(0xFF283593),
                                  Colors.transparent,
                                ],
                              ),
                              border: Border.symmetric(
                                horizontal: BorderSide(
                                  color: const Color(0xFF00E5FF).withAlpha(150),
                                ),
                              ),
                            ),
                            child: Text(
                              'COMBO x$_combo',
                              style: const TextStyle(
                                color: Color(0xFFFFCA28),
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                          )
                        : (_activeTool != null
                            ? Text(
                                'TAP ANY BLOCK TO USE ${_activeTool!.toUpperCase()}!',
                                style: const TextStyle(
                                  color: Color(0xFFFF5252),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              )
                            : const SizedBox.shrink()),
                  ),

                  const Spacer(),

                  // 8x8 RECESSED DARK GLASS PUZZLE GRID
                  Transform.translate(
                    offset: Offset(_shakeOffset, 0),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          key: _boardKey,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F1830).withAlpha(235),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: _activeTool != null
                                  ? const Color(0xFFFF5252)
                                  : const Color(0xFF324C7A),
                              width: 2.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(160),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              _cellPx = constraints.maxWidth / gridSize;
                              return Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // Grid cells
                                  Column(
                                    children: List.generate(gridSize, (r) {
                                      return Expanded(
                                        child: Row(
                                          children: List.generate(gridSize, (c) {
                                            return Expanded(
                                              child: GestureDetector(
                                                onTap: () => _applyGridToolAt(r, c),
                                                child: _buildGridCell(r, c, theme),
                                              ),
                                            );
                                          }),
                                        ),
                                      );
                                    }),
                                  ),

                                  // Shattering Crystal Particles Layer
                                  IgnorePointer(
                                    child: CustomPaint(
                                      size: Size(constraints.maxWidth, constraints.maxHeight),
                                      painter: _ParticlesPainter(_particles),
                                    ),
                                  ),

                                  // Floating +Score Popups
                                  ..._popups.map((pop) => Positioned(
                                        left: (pop.pos.dx - 35).clamp(0, constraints.maxWidth - 80),
                                        top: (pop.pos.dy - (1 - pop.life) * 55)
                                            .clamp(0, constraints.maxHeight - 30),
                                        child: Opacity(
                                          opacity: pop.life.clamp(0.0, 1.0),
                                          child: Text(
                                            pop.text,
                                            style: TextStyle(
                                              color: pop.color,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              shadows: const [
                                                Shadow(color: Colors.black, blurRadius: 8)
                                              ],
                                            ),
                                          ),
                                        ),
                                      )),

                                  // Giant "COMBO x5! AMAZING!" Overlay
                                  if (_comboBannerText != null)
                                    IgnorePointer(
                                      child: Center(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _comboBannerText!,
                                              style: const TextStyle(
                                                color: Color(0xFFFFD54F),
                                                fontSize: 36,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 1.5,
                                                shadows: [
                                                  Shadow(color: Color(0xFFBF360C), blurRadius: 12),
                                                  Shadow(color: Colors.black, blurRadius: 18),
                                                ],
                                              ),
                                            ),
                                            if (_comboSubText != null)
                                              Text(
                                                _comboSubText!,
                                                style: const TextStyle(
                                                  color: Color(0xFF40E0FF),
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w900,
                                                  letterSpacing: 2,
                                                  shadows: [
                                                    Shadow(color: Colors.black, blurRadius: 12),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3-PIECE DRAG TRAY
                  Container(
                    height: 112,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF131E38).withAlpha(220),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF2B416E), width: 1.5),
                    ),
                    child: Row(
                      children: List.generate(3, (idx) {
                        final piece = _tray[idx];
                        final isDragging = _draggingTrayIdx == idx;
                        return Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onPanStart: piece == null
                                ? null
                                : (details) {
                                    SoundService.instance.play('pickup');
                                    SoundService.instance.hapticLight();
                                    setState(() {
                                      _draggingTrayIdx = idx;
                                      _dragGlobalPos = details.globalPosition;
                                      _updateHoverFromGlobal(details.globalPosition);
                                    });
                                  },
                            onPanUpdate: piece == null
                                ? null
                                : (details) {
                                    setState(() {
                                      _dragGlobalPos = details.globalPosition;
                                      _updateHoverFromGlobal(details.globalPosition);
                                    });
                                  },
                            onPanEnd: (_) => _onDragEnd(),
                            onPanCancel: () => _onDragEnd(),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withAlpha(8),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: piece != null
                                      ? BlockPalettes.getPair(theme, piece.colorIndex)[0]
                                          .withAlpha(90)
                                      : Colors.white10,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: piece == null || isDragging
                                  ? const SizedBox.shrink()
                                  : FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Padding(
                                        padding: const EdgeInsets.all(6),
                                        child: BlockPieceWidget(
                                          piece: piece,
                                          themeId: theme,
                                          cellSize: 20,
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // BOOSTERS ROW (Matching 23524.png & 23525.png with Video AD Badges)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _BoosterButton(
                        icon: Icons.rotate_right_rounded,
                        label: 'Rotate',
                        count: data.rotateCount,
                        colors: const [Color(0xFFFFB74D), Color(0xFFE65100)],
                        onTap: _useRotateBooster,
                      ),
                      const SizedBox(width: 18),
                      _BoosterButton(
                        icon: Icons.gavel_rounded,
                        label: 'Hammer',
                        count: data.hammerCount,
                        active: _activeTool == 'hammer',
                        colors: const [Color(0xFFFF5252), Color(0xFFB71C1C)],
                        onTap: () => _selectGridTool('hammer'),
                      ),
                      if (widget.isAdventure) ...[
                        const SizedBox(width: 18),
                        _BoosterButton(
                          icon: Icons.rocket_launch_rounded,
                          label: 'Rocket',
                          count: data.rocketCount,
                          active: _activeTool == 'rocket',
                          colors: const [Color(0xFF40C4FF), Color(0xFF01579B)],
                          onTap: () => _selectGridTool('rocket'),
                        ),
                        const SizedBox(width: 18),
                        _BoosterButton(
                          icon: Icons.brightness_7_rounded,
                          label: 'Bomb',
                          count: data.bombCount,
                          active: _activeTool == 'bomb',
                          colors: const [Color(0xFFAB47BC), Color(0xFF4A148C)],
                          onTap: () => _selectGridTool('bomb'),
                        ),
                      ] else ...[
                        const SizedBox(width: 18),
                        _BoosterButton(
                          icon: Icons.shuffle_rounded,
                          label: 'Refresh',
                          count: data.refreshCount,
                          colors: const [Color(0xFF4FC3F7), Color(0xFF1565C0)],
                          onTap: _useRefreshBooster,
                        ),
                      ],
                    ],
                  ),

                  const Spacer(),
                  const BannerAdSlot(),
                ],
              ),

              // FLOATING DRAGGED PIECE OVERLAY
              if (_draggingTrayIdx != null && _tray[_draggingTrayIdx!] != null)
                Positioned(
                  left: _dragGlobalPos.dx -
                      (_tray[_draggingTrayIdx!]!.cols * _cellPx) / 2,
                  top: _dragGlobalPos.dy -
                      (_tray[_draggingTrayIdx!]!.rows * _cellPx) / 2 -
                      _cellPx * 2.2 -
                      MediaQuery.of(context).padding.top,
                  child: IgnorePointer(
                    child: BlockPieceWidget(
                      piece: _tray[_draggingTrayIdx!]!,
                      themeId: theme,
                      cellSize: _cellPx,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildClassicHeader(int bestScore) {
    return Column(
      children: [
        Row(
          children: [
            const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFCA28), size: 32),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BEST',
                  style: TextStyle(
                    color: Color(0xFFFFCA28),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '$bestScore',
                  style: const TextStyle(
                    color: Color(0xFFFFD54F),
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const Spacer(),
            _PauseCircleButton(onTap: _showPauseMenu),
          ],
        ),
        Text(
          '$_score',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            shadows: [Shadow(color: Color(0xFF00E5FF), blurRadius: 16)],
          ),
        ),
      ],
    );
  }

  Widget _buildAdventureHeader(double progress) {
    return Row(
      children: [
        const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFCA28), size: 28),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('LEVEL', style: TextStyle(color: Colors.white60, fontSize: 10)),
            Text(
              '${widget.adventureLevel}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2848),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF3F5D99)),
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.black38,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF00E5FF)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_score / $_targetScore',
                  style: const TextStyle(
                    color: Color(0xFFFFD54F),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          children: [
            const Text('MOVES', style: TextStyle(color: Colors.white60, fontSize: 10)),
            Text(
              '$_movesLeft',
              style: TextStyle(
                color: _movesLeft <= 5 ? const Color(0xFFFF5252) : Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(width: 8),
        _PauseCircleButton(onTap: _showPauseMenu),
      ],
    );
  }

  Widget _buildGridCell(int r, int c, String theme) {
    final cell = _grid[r][c];
    final highlightClear =
        _previewClearRows.contains(r) || _previewClearCols.contains(c);

    // Check if dragged ghost occupies this cell
    bool isGhost = false;
    GridCell? ghostCell;
    if (_draggingTrayIdx != null && _hoverRow != null && _hoverCol != null) {
      final piece = _tray[_draggingTrayIdx!]!;
      final pr = r - _hoverRow!;
      final pc = c - _hoverCol!;
      if (pr >= 0 && pr < piece.rows && pc >= 0 && pc < piece.cols && piece.shape[pr][pc] == 1) {
        isGhost = true;
        ghostCell = GridCell(colorIndex: piece.colorIndex, type: piece.specialType);
      }
    }

    if (cell != null) {
      return GlossyBlockTile(
        cell: cell,
        themeId: theme,
        size: _cellPx,
        highlightClear: highlightClear,
      );
    }

    if (isGhost && ghostCell != null) {
      return GlossyBlockTile(
        cell: ghostCell,
        themeId: theme,
        size: _cellPx,
        ghost: true,
      );
    }

    return Container(
      margin: const EdgeInsets.all(1.5),
      decoration: BoxDecoration(
        color: highlightClear
            ? const Color(0xFF00E5FF).withAlpha(45)
            : const Color(0xFF172442),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: Colors.white.withAlpha(14), width: 0.6),
      ),
    );
  }

  void _showPauseMenu() {
    SoundService.instance.play('click');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141E3A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Color(0xFF3E5E9C), width: 1.5),
        ),
        title: const Text(
          'PAUSED',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, letterSpacing: 2),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            JuicyButton(
              label: 'RESUME',
              icon: Icons.play_arrow_rounded,
              colors: const [Color(0xFF4CE88A), Color(0xFF00B87C)],
              borderColor: const Color(0xFFA7F3D0),
              height: 52,
              onTap: () => Navigator.pop(ctx),
            ),
            const SizedBox(height: 12),
            JuicyButton(
              label: 'RESTART',
              icon: Icons.refresh_rounded,
              colors: const [Color(0xFFFFCA4B), Color(0xFFE67E00)],
              borderColor: const Color(0xFFFFE599),
              height: 52,
              onTap: () {
                Navigator.pop(ctx);
                setState(() => _initGame());
              },
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context);
              },
              icon: const Icon(Icons.home_rounded, color: Colors.white70),
              label: const Text('HOME LOBBY', style: TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseCircleButton extends StatelessWidget {
  final VoidCallback onTap;
  const _PauseCircleButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF213159),
          border: Border.all(color: Colors.white30),
        ),
        child: const Icon(Icons.pause_rounded, color: Colors.white, size: 24),
      ),
    );
  }
}

class _BoosterButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final bool active;
  final List<Color> colors;
  final VoidCallback onTap;

  const _BoosterButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.colors,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: colors,
                  ),
                  border: Border.all(
                    color: active ? Colors.white : Colors.white60,
                    width: active ? 3 : 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colors.first.withAlpha(active ? 220 : 120),
                      blurRadius: active ? 16 : 8,
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              Positioned(
                right: -4,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: count > 0 ? const Color(0xFF141E38) : const Color(0xFF28D160),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.2),
                  ),
                  child: count > 0
                      ? Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                      : const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.play_arrow, color: Colors.white, size: 11),
                            Text(
                              'AD',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ParticlesPainter extends CustomPainter {
  final List<_BurstParticle> particles;
  _ParticlesPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final p in particles) {
      paint.color = p.color.withAlpha((p.life.clamp(0.0, 1.0) * 255).round());
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(p.x, p.y), width: p.size, height: p.size),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
