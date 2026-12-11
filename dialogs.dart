import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../config/ad_config.dart';
import '../services/ad_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import 'block_widgets.dart';

/// =========================================================================
/// 1. GAME OVER / REVIVE POPUP (Matches 23527.png with 5-sec Countdown Ring)
/// =========================================================================
class ReviveGameOverDialog extends StatefulWidget {
  final int currentScore;
  final int bestScore;
  final VoidCallback onRevive;
  final VoidCallback onPlayAgain;

  const ReviveGameOverDialog({
    super.key,
    required this.currentScore,
    required this.bestScore,
    required this.onRevive,
    required this.onPlayAgain,
  });

  @override
  State<ReviveGameOverDialog> createState() => _ReviveGameOverDialogState();
}

class _ReviveGameOverDialogState extends State<ReviveGameOverDialog> {
  int _seconds = 5;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds > 0) {
        setState(() => _seconds--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF141D3A).withAlpha(240),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF8B5CF6), width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF8B5CF6).withAlpha(90),
              blurRadius: 28,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD54F), size: 54),
            const SizedBox(height: 8),
            const Text(
              'NO MOVES LEFT!',
              style: TextStyle(
                color: Color(0xFFFFE082),
                fontSize: 24,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            const Text('CURRENT SCORE',
                style: TextStyle(color: Color(0xFF7BE8FF), fontSize: 12, letterSpacing: 1.2)),
            Text(
              '${widget.currentScore}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '👑 BEST SCORE: ${widget.bestScore}',
              style: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 18),

            // 5-Second Circular Pink Countdown Timer
            SizedBox(
              width: 72,
              height: 72,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: _seconds / 5.0,
                    strokeWidth: 6,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFF4081)),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$_seconds',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Text('SEC', style: TextStyle(color: Colors.white54, fontSize: 10)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // BRIGHT GREEN REVIVE - WATCH AD BUTTON
            JuicyButton(
              label: 'REVIVE - WATCH AD',
              icon: Icons.play_circle_filled_rounded,
              colors: const [Color(0xFF4CE88A), Color(0xFF1B9E4B)],
              borderColor: const Color(0xFFA7F3D0),
              height: 54,
              onTap: () {
                _timer?.cancel();
                AdService.instance.showRewardedAd(
                  context: context,
                  rewardLabel: 'Clear 3 Rows & Revive',
                  onRewardEarned: () {
                    Navigator.pop(context);
                    widget.onRevive();
                  },
                );
              },
            ),
            const SizedBox(height: 6),
            const Text(
              'CLEAR 3 ROWS & CONTINUE',
              style: TextStyle(color: Colors.white54, fontSize: 11, letterSpacing: 1),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: OutlinedButton(
                onPressed: () {
                  Navigator.pop(context);
                  widget.onPlayAgain();
                },
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white30),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text(
                  'PLAY AGAIN',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// =========================================================================
/// 2. LUCKY SPIN WHEEL POPUP (Matches 23529.png)
/// =========================================================================
void showLuckySpinDialog(BuildContext context) {
  showDialog(context: context, builder: (_) => const _LuckySpinDialog());
}

class _LuckySpinDialog extends StatefulWidget {
  const _LuckySpinDialog();

  @override
  State<_LuckySpinDialog> createState() => _LuckySpinDialogState();
}

class _LuckySpinDialogState extends State<_LuckySpinDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _currentAngle = 0;
  double _targetAngle = 0;
  bool _spinning = false;
  String? _wonText;

  static const _segments = [
    ('250 Coins', Color(0xFF8E24AA), Icons.monetization_on),
    ('+2 Hammer', Color(0xFF039BE5), Icons.gavel),
    ('+2 Bomb', Color(0xFFFFB300), Icons.brightness_7),
    ('15 Gems', Color(0xFFD81B60), Icons.diamond),
    ('600 Coins', Color(0xFF00897B), Icons.inventory_2),
    ('+2 Rotate', Color(0xFFFB8C00), Icons.rotate_right),
    ('+2 Rocket', Color(0xFFE53935), Icons.rocket_launch),
    ('30 Gems', Color(0xFF5E35B1), Icons.auto_awesome),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..addListener(() {
        setState(() {});
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _spin({required bool isFree}) {
    if (_spinning) return;
    final rng = Random();
    final winIdx = rng.nextInt(_segments.length);
    final segAngle = 2 * pi / _segments.length;
    final extraSpins = (5 + rng.nextInt(3)) * 2 * pi;
    // Land pointer (top = -pi/2) on winIdx
    final landAngle = extraSpins + (2 * pi - (winIdx + 0.5) * segAngle);

    setState(() {
      _spinning = true;
      _wonText = null;
      _targetAngle = _currentAngle + landAngle;
    });

    SoundService.instance.play('booster');
    _controller.reset();
    _controller.forward().whenComplete(() {
      _currentAngle = _targetAngle % (2 * pi);
      _grantPrize(winIdx, isFree: isFree);
      if (mounted) {
        setState(() {
          _spinning = false;
          _wonText = 'YOU WON: ${_segments[winIdx].$1}!';
        });
      }
      SoundService.instance.play('win');
      SoundService.instance.hapticHeavy();
    });
  }

  void _grantPrize(int idx, {required bool isFree}) {
    final data = GameData.instance;
    if (isFree) data.lastFreeSpinDate = data.todayKey;
    switch (idx) {
      case 0:
        data.coins += 250;
        break;
      case 1:
        data.hammerCount += 2;
        break;
      case 2:
        data.bombCount += 2;
        break;
      case 3:
        data.diamonds += 15;
        break;
      case 4:
        data.coins += 600;
        break;
      case 5:
        data.rotateCount += 2;
        break;
      case 6:
        data.rocketCount += 2;
        break;
      case 7:
        data.diamonds += 30;
        break;
    }
    data.save();
  }

  @override
  Widget build(BuildContext context) {
    final data = GameData.instance;
    final angle = _spinning
        ? _currentAngle +
            (_targetAngle - _currentAngle) *
                Curves.easeOutQuart.transform(_controller.value)
        : _currentAngle;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF281938),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFFCA28), width: 3),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 28),
                const Text(
                  '★ LUCKY SPIN ★',
                  style: TextStyle(
                    color: Color(0xFFFFD54F),
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close_rounded, color: Color(0xFFFFD54F)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // FORTUNE WHEEL
            SizedBox(
              width: 240,
              height: 240,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: angle,
                    child: CustomPaint(
                      size: const Size(230, 230),
                      painter: _WheelPainter(_segments),
                    ),
                  ),
                  // Center Star Hub
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF59D), Color(0xFFFF8F00)],
                      ),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(Icons.star_rounded, color: Colors.white, size: 30),
                  ),
                  // Top Gold Pointer
                  const Positioned(
                    top: -2,
                    child: Icon(
                      Icons.arrow_drop_down_rounded,
                      color: Color(0xFFFFD54F),
                      size: 46,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            if (_wonText != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _wonText!,
                  style: const TextStyle(
                    color: Color(0xFF4CE88A),
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ),

            if (data.canUseFreeSpin)
              JuicyButton(
                label: 'FREE SPIN',
                icon: Icons.star_rounded,
                colors: const [Color(0xFFFFD54F), Color(0xFFE67E00)],
                borderColor: const Color(0xFFFFF59D),
                height: 50,
                onTap: () => _spin(isFree: true),
              ),
            if (data.canUseFreeSpin) const SizedBox(height: 10),

            JuicyButton(
              label: 'EXTRA SPIN (AD ▶)',
              icon: Icons.play_circle_fill,
              colors: const [Color(0xFF4CE88A), Color(0xFF1B9E4B)],
              borderColor: const Color(0xFFA7F3D0),
              height: 50,
              onTap: () {
                AdService.instance.showRewardedAd(
                  context: context,
                  rewardLabel: 'Extra Lucky Spin',
                  onRewardEarned: () => _spin(isFree: false),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<(String, Color, IconData)> segments;
  _WheelPainter(this.segments);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final sweep = 2 * pi / segments.length;

    for (int i = 0; i < segments.length; i++) {
      final startAngle = -pi / 2 + i * sweep;
      final paint = Paint()..color = segments[i].$2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        true,
        paint,
      );

      // Draw text label
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(startAngle + sweep / 2);
      final tp = TextPainter(
        text: TextSpan(
          text: segments[i].$1,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(radius * 0.36, -tp.height / 2));
      canvas.restore();
    }

    // Golden rim
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = const Color(0xFFFFCA28),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// =========================================================================
/// 3. SETTINGS & SUPER-EASY ADMOB CONTROL PANEL
/// =========================================================================
void showSettingsDialog(BuildContext context) {
  showDialog(context: context, builder: (_) => const _SettingsDialog());
}

class _SettingsDialog extends StatefulWidget {
  const _SettingsDialog();

  @override
  State<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<_SettingsDialog> {
  bool _showAdManager = false;
  late bool _adsEnabled;
  late bool _useTestAds;
  late TextEditingController _bannerCtrl;
  late TextEditingController _interCtrl;
  late TextEditingController _rewardCtrl;

  @override
  void initState() {
    super.initState();
    _adsEnabled = AdConfig.adsEnabled;
    _useTestAds = AdConfig.useTestAds;
    _bannerCtrl = TextEditingController(text: AdConfig.liveBannerId);
    _interCtrl = TextEditingController(text: AdConfig.liveInterstitialId);
    _rewardCtrl = TextEditingController(text: AdConfig.liveRewardedId);
  }

  @override
  void dispose() {
    _bannerCtrl.dispose();
    _interCtrl.dispose();
    _rewardCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF141E3A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'SETTINGS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Sound FX (ASMR)', style: TextStyle(color: Colors.white)),
              value: SoundService.instance.soundEnabled,
              activeColor: const Color(0xFF00E5FF),
              onChanged: (v) {
                setState(() => SoundService.instance.soundEnabled = v);
                GameData.instance.save();
              },
            ),
            SwitchListTile(
              title: const Text('Haptic Vibration', style: TextStyle(color: Colors.white)),
              value: SoundService.instance.hapticsEnabled,
              activeColor: const Color(0xFF00E5FF),
              onChanged: (v) {
                setState(() => SoundService.instance.hapticsEnabled = v);
                GameData.instance.save();
              },
            ),
            const Divider(color: Colors.white24),

            // SUPER-EASY ADMOB MANAGER BUTTON
            ListTile(
              leading: const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD54F)),
              title: const Text(
                'Easy AdMob Setup',
                style: TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                _useTestAds ? 'Mode: Test Ads Active' : 'Mode: Live AdMob IDs',
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
              trailing: Icon(
                _showAdManager ? Icons.expand_less : Icons.expand_more,
                color: Colors.white70,
              ),
              onTap: () => setState(() => _showAdManager = !_showAdManager),
            ),

            if (_showAdManager) ...[
              SwitchListTile(
                title: const Text('Enable Ads', style: TextStyle(color: Colors.white, fontSize: 14)),
                value: _adsEnabled,
                activeColor: const Color(0xFF39E66C),
                onChanged: (v) => setState(() => _adsEnabled = v),
              ),
              SwitchListTile(
                title: const Text('Use Google Test Ads',
                    style: TextStyle(color: Colors.white, fontSize: 14)),
                value: _useTestAds,
                activeColor: const Color(0xFFFFCA28),
                onChanged: (v) => setState(() => _useTestAds = v),
              ),
              const SizedBox(height: 8),
              _adField('Banner Ad Unit ID', _bannerCtrl),
              const SizedBox(height: 8),
              _adField('Interstitial Ad Unit ID', _interCtrl),
              const SizedBox(height: 8),
              _adField('Rewarded Ad Unit ID', _rewardCtrl),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  await GameData.instance.saveAdSettings(
                    enabled: _adsEnabled,
                    testMode: _useTestAds,
                    bannerId: _bannerCtrl.text,
                    interstitialId: _interCtrl.text,
                    rewardedId: _rewardCtrl.text,
                  );
                  AdService.instance.preloadInterstitial();
                  AdService.instance.preloadRewarded();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('AdMob Settings Saved!')),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF28D160),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.save_rounded),
                label: const Text('SAVE ADMOB CONFIG'),
              ),
            ],

            const SizedBox(height: 14),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('CLOSE', style: TextStyle(color: Color(0xFF00E5FF))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _adField(String label, TextEditingController ctrl) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: Colors.white, fontSize: 12),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
        filled: true,
        fillColor: Colors.black26,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      ),
    );
  }
}

/// =========================================================================
/// 4. DAILY GIFT, SHOP, LEADERBOARD & REMOVE ADS DIALOGS
/// =========================================================================
void showDailyGiftDialog(BuildContext context) {
  final data = GameData.instance;
  final rewards = [100, 200, 350, 500, 750, 1000, 2000];
  final dayIdx = data.dailyGiftStreak % 7;

  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF141E3A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFFFCA28), width: 2),
      ),
      title: const Text(
        '🎁 DAILY GIFT',
        textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Day ${dayIdx + 1} Reward: +${rewards[dayIdx]} Coins!',
            style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: List.generate(7, (i) {
              final active = i == dayIdx;
              return Container(
                width: 64,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF28D160) : Colors.white10,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active ? Colors.white : Colors.white24,
                  ),
                ),
                child: Column(
                  children: [
                    Text('D${i + 1}', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    Text(
                      '${rewards[i]}',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              );
            }),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: data.canClaimDailyGift
              ? () {
                  data.coins += rewards[dayIdx];
                  data.dailyGiftStreak++;
                  data.lastDailyGiftDate = data.todayKey;
                  data.save();
                  SoundService.instance.play('win');
                  Navigator.pop(ctx);
                }
              : null,
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF28D160)),
          child: Text(data.canClaimDailyGift ? 'CLAIM NOW' : 'CLAIMED TODAY'),
        ),
      ],
    ),
  );
}

void showShopDialog(BuildContext context) {
  final data = GameData.instance;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF141E3A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
      ),
      title: const Text(
        '🛒 BOOSTER SHOP',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _shopRow(ctx, 'Rotate x3', '300 Coins', () {
            if (data.coins >= 300) {
              data.coins -= 300;
              data.rotateCount += 3;
              data.save();
              SoundService.instance.play('win');
            }
          }),
          _shopRow(ctx, 'Hammer x3', '450 Coins', () {
            if (data.coins >= 450) {
              data.coins -= 450;
              data.hammerCount += 3;
              data.save();
              SoundService.instance.play('win');
            }
          }),
          _shopRow(ctx, 'Rocket + Bomb Pack', '15 Gems', () {
            if (data.diamonds >= 15) {
              data.diamonds -= 15;
              data.rocketCount += 2;
              data.bombCount += 2;
              data.save();
              SoundService.instance.play('win');
            }
          }),
          const Divider(color: Colors.white24),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.play_circle_fill, color: Color(0xFF4CE88A)),
            title: const Text('Free +250 Coins', style: TextStyle(color: Colors.white)),
            trailing: ElevatedButton(
              onPressed: () {
                AdService.instance.showRewardedAd(
                  context: ctx,
                  rewardLabel: '+250 Coins',
                  onRewardEarned: () {
                    data.addCoins(250);
                    SoundService.instance.play('win');
                  },
                );
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF28D160)),
              child: const Text('WATCH AD'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('DONE', style: TextStyle(color: Color(0xFF00E5FF))),
        ),
      ],
    ),
  );
}

Widget _shopRow(BuildContext ctx, String title, String price, VoidCallback onBuy) {
  return ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
    trailing: ElevatedButton(
      onPressed: () {
        onBuy();
        Navigator.pop(ctx);
      },
      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF9800)),
      child: Text(price, style: const TextStyle(color: Colors.white, fontSize: 12)),
    ),
  );
}

void showLeaderboardDialog(BuildContext context) {
  final scores = GameData.instance.highScores;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF141E3A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFFFFD54F), width: 1.5),
      ),
      title: const Text(
        '🏆 HALL OF FAME (OFFLINE)',
        textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.w900, fontSize: 17),
      ),
      content: scores.isEmpty
          ? const Text(
              'Play Classic Mode to record your personal high scores here!',
              style: TextStyle(color: Colors.white70),
              textAlign: TextAlign.center,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                scores.length.clamp(0, 7),
                (i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        '#${i + 1}',
                        style: const TextStyle(
                          color: Color(0xFFFFD54F),
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${scores[i]} pts',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('CLOSE', style: TextStyle(color: Color(0xFF00E5FF))),
        ),
      ],
    ),
  );
}

void showRemoveAdsDialog(BuildContext context) {
  final data = GameData.instance;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF141E3A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: Color(0xFF64B5F6), width: 1.5),
      ),
      title: const Text(
        '🛡️ REMOVE ADS',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
      ),
      content: Text(
        data.adsRemoved
            ? 'Banner & Interstitial Ads are currently DISABLED.\n(Tap below to re-enable for testing.)'
            : 'Disable Banner & Interstitial Ads permanently.\n(Connect Google Play Billing before publishing, or test toggle right now!)',
        style: const TextStyle(color: Colors.white70, fontSize: 13),
        textAlign: TextAlign.center,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: () {
            data.adsRemoved = !data.adsRemoved;
            data.save();
            Navigator.pop(ctx);
          },
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF28D160)),
          child: Text(data.adsRemoved ? 'Re-enable Ads' : 'Remove Ads'),
        ),
      ],
    ),
  );
}
