import 'package:flutter/material.dart';
import '../models/block_models.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../widgets/block_widgets.dart';

class ThemesScreen extends StatefulWidget {
  const ThemesScreen({super.key});

  @override
  State<ThemesScreen> createState() => _ThemesScreenState();
}

class _ThemesScreenState extends State<ThemesScreen> {
  int _tab = 0; // 0: BLOCKS, 1: BOARDS, 2: EFFECTS

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: GameData.instance,
      builder: (context, _) {
        final data = GameData.instance;
        return Scaffold(
          body: CosmicBackground(
            boardTheme: data.equippedBoardTheme,
            child: SafeArea(
              child: Column(
                children: [
                  // HEADER
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                        ),
                        const Text(
                          'THEMES & SKINS',
                          style: TextStyle(
                            color: Color(0xFF90E0EF),
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A2546),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.monetization_on, color: Color(0xFFFFCA28), size: 18),
                              const SizedBox(width: 6),
                              Text(
                                '${data.coins}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // TABS: BLOCKS | BOARDS | EFFECTS
                  Row(
                    children: [
                      _TabBtn(title: 'BLOCKS', active: _tab == 0, onTap: () => setState(() => _tab = 0)),
                      _TabBtn(title: 'BOARDS', active: _tab == 1, onTap: () => setState(() => _tab = 1)),
                      _TabBtn(title: 'EFFECTS', active: _tab == 2, onTap: () => setState(() => _tab = 2)),
                    ],
                  ),
                  const Divider(color: Colors.white24, height: 1),

                  // 2x2 THEME CARDS GRID
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: _tab == 0
                          ? _buildBlocksGrid(context, data)
                          : _tab == 1
                              ? _buildBoardsGrid(context, data)
                              : _buildEffectsGrid(context, data),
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

  Widget _buildBlocksGrid(BuildContext context, GameData data) {
    final items = [
      ('neon_cyber', 'NEON CYBER', 0, false, const Color(0xFF182848)),
      ('luxury_wood', 'LUXURY WOOD', 500, false, const Color(0xFF332419)),
      ('crystal_gem', 'CRYSTAL GEM', 0, true, const Color(0xFF231D45)),
      ('midnight_gold', 'MIDNIGHT GOLD', 1500, false, const Color(0xFF1D1D22)),
    ];

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemCount: items.length,
      itemBuilder: (_, idx) {
        final (id, name, price, watchAd, cardBg) = items[idx];
        final unlocked = data.unlockedThemes.contains(id);
        final equipped = data.equippedBlockTheme == id;

        return _ThemeCard(
          title: name,
          bgColor: cardBg,
          unlocked: unlocked,
          equipped: equipped,
          price: price,
          isWatchAd: watchAd,
          preview: BlockPieceWidget(
            piece: BlockPiece(
              shape: [
                [0, 1, 1],
                [1, 1, 0],
                [1, 1, 1],
              ],
              colorIndex: idx == 0 ? 5 : (idx == 2 ? 4 : 3),
            ),
            themeId: id,
            cellSize: 30,
          ),
          onAction: () => _handleUnlockOrEquip(
            context: context,
            id: id,
            price: price,
            isWatchAd: watchAd,
            onEquip: () {
              data.equippedBlockTheme = id;
              data.save();
            },
          ),
        );
      },
    );
  }

  Widget _buildBoardsGrid(BuildContext context, GameData data) {
    final items = [
      ('cosmic_dark', 'COSMIC BLUE', 0, false, const Color(0xFF141D44)),
      ('nebula_violet', 'NEBULA VIOLET', 400, false, const Color(0xFF28134A)),
      ('midnight_obsidian', 'AMOLED BLACK', 0, true, const Color(0xFF0A0C12)),
    ];
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
        childAspectRatio: 0.75,
      ),
      itemCount: items.length,
      itemBuilder: (_, idx) {
        final (id, name, price, watchAd, bg) = items[idx];
        return _ThemeCard(
          title: name,
          bgColor: bg,
          unlocked: data.unlockedThemes.contains(id),
          equipped: data.equippedBoardTheme == id,
          price: price,
          isWatchAd: watchAd,
          preview: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF00E5FF), width: 2),
            ),
            child: const Icon(Icons.grid_on_rounded, color: Colors.white70, size: 42),
          ),
          onAction: () => _handleUnlockOrEquip(
            context: context,
            id: id,
            price: price,
            isWatchAd: watchAd,
            onEquip: () {
              data.equippedBoardTheme = id;
              data.save();
            },
          ),
        );
      },
    );
  }

  Widget _buildEffectsGrid(BuildContext context, GameData data) {
    final items = [
      ('nova_sparks', 'NOVA SPARKS', 0, false, const Color(0xFF182848)),
      ('golden_confetti', 'GOLD BURST', 600, false, const Color(0xFF2B2214)),
    ];
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 14,
        childAspectRatio: 0.75,
      ),
      itemCount: items.length,
      itemBuilder: (_, idx) {
        final (id, name, price, watchAd, bg) = items[idx];
        return _ThemeCard(
          title: name,
          bgColor: bg,
          unlocked: data.unlockedThemes.contains(id),
          equipped: data.equippedEffectTheme == id,
          price: price,
          isWatchAd: watchAd,
          preview: const Icon(Icons.auto_awesome, color: Color(0xFFFFD54F), size: 64),
          onAction: () => _handleUnlockOrEquip(
            context: context,
            id: id,
            price: price,
            isWatchAd: watchAd,
            onEquip: () {
              data.equippedEffectTheme = id;
              data.save();
            },
          ),
        );
      },
    );
  }

  void _handleUnlockOrEquip({
    required BuildContext context,
    required String id,
    required int price,
    required bool isWatchAd,
    required VoidCallback onEquip,
  }) {
    final data = GameData.instance;
    if (data.unlockedThemes.contains(id)) {
      SoundService.instance.play('click');
      onEquip();
      return;
    }

    if (isWatchAd) {
      AdService.instance.showRewardedAd(
        context: context,
        rewardLabel: 'Unlock Theme',
        onRewardEarned: () {
          data.unlockedThemes.add(id);
          onEquip();
          SoundService.instance.play('win');
        },
      );
      return;
    }

    if (data.coins >= price) {
      data.coins -= price;
      data.unlockedThemes.add(id);
      onEquip();
      SoundService.instance.play('win');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough coins! Play levels or spin wheel.')),
      );
    }
  }
}

class _TabBtn extends StatelessWidget {
  final String title;
  final bool active;
  final VoidCallback onTap;
  const _TabBtn({required this.title, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? const Color(0xFF00E5FF) : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              color: active ? Colors.white : Colors.white54,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final String title;
  final Color bgColor;
  final bool unlocked;
  final bool equipped;
  final int price;
  final bool isWatchAd;
  final Widget preview;
  final VoidCallback onAction;

  const _ThemeCard({
    required this.title,
    required this.bgColor,
    required this.unlocked,
    required this.equipped,
    required this.price,
    required this.isWatchAd,
    required this.preview,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: equipped ? const Color(0xFF00E5FF) : Colors.white24,
          width: equipped ? 2.2 : 1.2,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
              letterSpacing: 0.8,
            ),
          ),
          const Spacer(),
          preview,
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(
                backgroundColor: equipped
                    ? const Color(0xFF26C6DA)
                    : unlocked
                        ? const Color(0xFF2E4374)
                        : isWatchAd
                            ? const Color(0xFF9C27B0)
                            : const Color(0xFF5A4322),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: EdgeInsets.zero,
              ),
              child: Text(
                equipped
                    ? '✓ EQUIPPED'
                    : unlocked
                        ? 'EQUIP'
                        : isWatchAd
                            ? '▶ WATCH 1 AD'
                            : '🪙 $price COINS',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
