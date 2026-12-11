import 'package:flutter/material.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../services/ad_service.dart';
import '../widgets/block_widgets.dart';
import '../widgets/dialogs.dart';
import 'adventure_map_screen.dart';
import 'game_screen.dart';
import 'themes_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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
                  // TOP CURRENCY + SETTINGS BAR
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        _CurrencyPill(
                          icon: Icons.monetization_on_rounded,
                          iconColor: const Color(0xFFFFCA28),
                          value: _formatNumber(data.coins),
                          plusColor: const Color(0xFF28D160),
                          onPlusTap: () {
                            SoundService.instance.play('click');
                            showShopDialog(context);
                          },
                        ),
                        const SizedBox(width: 10),
                        _CurrencyPill(
                          icon: Icons.diamond_rounded,
                          iconColor: const Color(0xFF40C4FF),
                          value: '${data.diamonds}',
                          plusColor: const Color(0xFFAB47BC),
                          onPlusTap: () {
                            SoundService.instance.play('click');
                            showShopDialog(context);
                          },
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () {
                            SoundService.instance.play('click');
                            showSettingsDialog(context);
                          },
                          icon: const Icon(
                            Icons.settings_rounded,
                            color: Color(0xFFB0BEC5),
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // CENTER LOGO
                  const BlockNovaLogo(scale: 1.05),
                  const SizedBox(height: 8),
                  if (data.classicBestScore > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFFD54F).withAlpha(120)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.emoji_events, color: Color(0xFFFFD54F), size: 16),
                          const SizedBox(width: 6),
                          Text(
                            'BEST: ${_formatNumber(data.classicBestScore)}',
                            style: const TextStyle(
                              color: Color(0xFFFFD54F),
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),

                  const Spacer(),

                  // MIDDLE ACTION ROW: Side Circles + Main Play Buttons
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left Side Floating Circles (Daily Gift & Spin Wheel)
                        Column(
                          children: [
                            _SideCircleButton(
                              icon: Icons.card_giftcard_rounded,
                              iconColor: const Color(0xFFFFCA28),
                              label: 'Daily Gift',
                              showDot: data.canClaimDailyGift,
                              onTap: () {
                                SoundService.instance.play('click');
                                showDailyGiftDialog(context);
                              },
                            ),
                            const SizedBox(height: 16),
                            _SideCircleButton(
                              icon: Icons.casino_rounded,
                              iconColor: const Color(0xFF40C4FF),
                              label: 'Spin Wheel',
                              showDot: data.canUseFreeSpin,
                              onTap: () {
                                SoundService.instance.play('click');
                                showLuckySpinDialog(context);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),

                        // Main Center Play Buttons
                        Expanded(
                          child: Column(
                            children: [
                              JuicyButton(
                                label: 'CLASSIC\nMODE',
                                icon: Icons.play_arrow_rounded,
                                colors: const [
                                  Color(0xFF4CE88A),
                                  Color(0xFF00B87C),
                                ],
                                borderColor: const Color(0xFFA7F3D0),
                                height: 74,
                                onTap: () {
                                  SoundService.instance.play('click');
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const GameScreen(isAdventure: false),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 14),
                              JuicyButton(
                                label: 'ADVENTURE\nLEVELS',
                                icon: Icons.map_rounded,
                                colors: const [
                                  Color(0xFFFFCA4B),
                                  Color(0xFFE67E00),
                                ],
                                borderColor: const Color(0xFFFFE599),
                                height: 74,
                                onTap: () {
                                  SoundService.instance.play('click');
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AdventureMapScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Right Side Floating Circle (Themes)
                        _SideCircleButton(
                          icon: Icons.palette_rounded,
                          iconColor: const Color(0xFFFF8A65),
                          label: 'Themes',
                          onTap: () {
                            SoundService.instance.play('click');
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ThemesScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // BOTTOM GLASS DOCK (Shop, Leaderboard, Remove Ads)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 22),
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F2B4D).withAlpha(185),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withAlpha(45),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _DockItem(
                          icon: Icons.storefront_rounded,
                          color: const Color(0xFFFF7043),
                          label: 'Shop',
                          onTap: () {
                            SoundService.instance.play('click');
                            showShopDialog(context);
                          },
                        ),
                        _DockItem(
                          icon: Icons.emoji_events_rounded,
                          color: const Color(0xFFFFCA28),
                          label: 'Leaderboard',
                          onTap: () {
                            SoundService.instance.play('click');
                            showLeaderboardDialog(context);
                          },
                        ),
                        _DockItem(
                          icon: Icons.shield_rounded,
                          color: data.adsRemoved
                              ? const Color(0xFF39E66C)
                              : const Color(0xFF64B5F6),
                          label: data.adsRemoved ? 'Ads Off' : 'Remove Ads',
                          onTap: () {
                            SoundService.instance.play('click');
                            showRemoveAdsDialog(context);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // BOTTOM ADMOB BANNER SLOT
                  const BannerAdSlot(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final Color plusColor;
  final VoidCallback onPlusTap;

  const _CurrencyPill({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.plusColor,
    required this.onPlusTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 6, right: 4, top: 4, bottom: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1A2444),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withAlpha(45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onPlusTap,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: plusColor,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideCircleButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool showDot;
  final VoidCallback onTap;

  const _SideCircleButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    this.showDot = false,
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
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2D3C69), Color(0xFF162040)],
                  ),
                  border: Border.all(color: Colors.white.withAlpha(90), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(110),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: iconColor, size: 28),
              ),
              if (showDot)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF3D57),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _DockItem({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatNumber(int n) {
  final s = n.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
