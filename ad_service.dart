import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../config/ad_config.dart';
import 'storage_service.dart';

class AdService {
  static final AdService instance = AdService._();
  AdService._();

  bool _initialized = false;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;

  bool get isRewardedReady => _rewardedAd != null;
  bool get shouldShowAds =>
      AdConfig.adsEnabled && !GameData.instance.adsRemoved && !kIsWeb;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      preloadInterstitial();
      preloadRewarded();
    } catch (_) {
      // Offline or unsupported platform — game continues 100% smoothly
    }
  }

  void preloadInterstitial() {
    if (!shouldShowAds) return;
    try {
      InterstitialAd.load(
        adUnitId: AdConfig.interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitialAd = ad;
          },
          onAdFailedToLoad: (_) {
            _interstitialAd = null;
          },
        ),
      );
    } catch (_) {}
  }

  void preloadRewarded() {
    if (!AdConfig.adsEnabled || kIsWeb) return;
    try {
      RewardedAd.load(
        adUnitId: AdConfig.rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
          },
          onAdFailedToLoad: (_) {
            _rewardedAd = null;
          },
        ),
      );
    } catch (_) {}
  }

  void maybeShowInterstitial() {
    if (!shouldShowAds) return;
    GameData.instance.gamesPlayedSinceAd++;
    if (GameData.instance.gamesPlayedSinceAd < AdConfig.interstitialFrequency) {
      return;
    }
    if (_interstitialAd != null) {
      GameData.instance.gamesPlayedSinceAd = 0;
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _interstitialAd = null;
          preloadInterstitial();
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          _interstitialAd = null;
          preloadInterstitial();
        },
      );
      _interstitialAd!.show();
    } else {
      preloadInterstitial();
    }
  }

  /// Shows a Rewarded Ad. If offline / ad not loaded yet in test mode,
  /// offers a smooth simulated test preview or friendly message.
  Future<void> showRewardedAd({
    required BuildContext context,
    required VoidCallback onRewardEarned,
    String rewardLabel = 'Reward',
  }) async {
    if (!AdConfig.adsEnabled) {
      onRewardEarned();
      return;
    }

    if (_rewardedAd != null) {
      bool earned = false;
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _rewardedAd = null;
          preloadRewarded();
          if (earned) onRewardEarned();
        },
        onAdFailedToShowFullScreenContent: (ad, _) {
          ad.dispose();
          _rewardedAd = null;
          preloadRewarded();
        },
      );
      _rewardedAd!.show(
        onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
          earned = true;
        },
      );
      return;
    }

    // Try preloading for next time
    preloadRewarded();

    // If user is offline or testing locally without ad fill:
    if (AdConfig.useTestAds) {
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _OfflineTestAdDialog(rewardLabel: rewardLabel),
      );
      if (confirmed == true) {
        onRewardEarned();
      }
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ad loading... Please check internet connection and try again.'),
            backgroundColor: Color(0xFF1F2B47),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }
}

class _OfflineTestAdDialog extends StatefulWidget {
  final String rewardLabel;
  const _OfflineTestAdDialog({required this.rewardLabel});

  @override
  State<_OfflineTestAdDialog> createState() => _OfflineTestAdDialogState();
}

class _OfflineTestAdDialogState extends State<_OfflineTestAdDialog> {
  int _sec = 3;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  void _tick() async {
    while (_sec > 0 && mounted) {
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) setState(() => _sec--);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF141D35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFF00E5FF), width: 1.5),
      ),
      title: const Row(
        children: [
          Icon(Icons.play_circle_fill, color: Color(0xFF39E66C)),
          SizedBox(width: 8),
          Text('AdMob Test Preview', style: TextStyle(color: Colors.white, fontSize: 18)),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Offline / Test Mode active.\nJab internet ON hoga aur live ID lagegi, tab yahan asli Google AdMob Video Ad chalega.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Text(
            _sec > 0 ? 'Reward ready in $_sec sec...' : 'Reward Unlocked: ${widget.rewardLabel}!',
            style: const TextStyle(
              color: Color(0xFFFFD54F),
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
        ),
        ElevatedButton(
          onPressed: _sec == 0 ? () => Navigator.pop(context, true) : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF28D160),
            foregroundColor: Colors.white,
          ),
          child: const Text('Claim Reward'),
        ),
      ],
    );
  }
}

/// Reusable Adaptive Banner Widget matching the UI mockups
class BannerAdSlot extends StatefulWidget {
  const BannerAdSlot({super.key});

  @override
  State<BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends State<BannerAdSlot> {
  BannerAd? _bannerAd;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _loadBanner();
  }

  void _loadBanner() {
    if (!AdService.instance.shouldShowAds) return;
    try {
      _bannerAd = BannerAd(
        adUnitId: AdConfig.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (_) {
            if (mounted) setState(() => _loaded = true);
          },
          onAdFailedToLoad: (ad, _) {
            ad.dispose();
            _bannerAd = null;
          },
        ),
      )..load();
    } catch (_) {}
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (GameData.instance.adsRemoved || !AdConfig.adsEnabled) {
      return const SizedBox(height: 8);
    }
    if (_loaded && _bannerAd != null) {
      return SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    // Sleek dark placeholder strip matching the uploaded mockups when offline
    return Container(
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF11192E),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0xFF2D436E),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.ad_units_outlined, color: Colors.white.withAlpha(90), size: 18),
          const SizedBox(width: 8),
          Text(
            AdConfig.useTestAds ? 'ADMOB BANNER SLOT (TEST MODE)' : 'ADVERTISEMENT',
            style: TextStyle(
              color: Colors.white.withAlpha(110),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
