/// =========================================================================
/// BLOCK NOVA — EASY ADMOB CONFIGURATION (PRO STUDIO)
/// =========================================================================
/// Yahan sirf apni AdMob IDs paste karni hain.
/// Jab tak aap testing kar rahe hain, `useTestAds = true` rakhein.
/// Play Store par publish karte samay `useTestAds = false` kar dein aur
/// neeche apni real Ad Unit IDs paste kar dein.
///
/// NOTE: AdMob App ID badalne ke liye project root ki `admob_app_id.txt`
/// file mein apni App ID (ca-app-pub-XXXX~YYYY) paste karein.
/// =========================================================================

class AdConfig {
  // 1) MASTER SWITCH: Ads ON karne ke liye true, sabhi Ads OFF karne ke liye false
  static bool adsEnabled = true;

  // 2) TEST MODE: Testing ke liye true rakhein. Play Store release ke liye false karein.
  static bool useTestAds = true;

  // 3) KITNE GAMES KE BAAD INTERSTITIAL AD DIKHANA HAI (Default: har 2 games ke baad)
  static int interstitialFrequency = 2;

  // -------------------------------------------------------------------------
  // APNI REAL GOOGLE ADMOB AD UNIT IDs YAHAN PASTE KAREIN:
  // -------------------------------------------------------------------------
  static String liveBannerId = 'ca-app-pub-XXXXXXXXXXXXXXXX/1111111111';
  static String liveInterstitialId = 'ca-app-pub-XXXXXXXXXXXXXXXX/2222222222';
  static String liveRewardedId = 'ca-app-pub-XXXXXXXXXXXXXXXX/3333333333';

  // -------------------------------------------------------------------------
  // GOOGLE OFFICIAL TEST AD IDs (Inhe mat badlein — testing ke liye safe hain)
  // -------------------------------------------------------------------------
  static const String _testBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewardedId = 'ca-app-pub-3940256099942544/5224354917';

  // Active IDs (Auto-selected based on useTestAds & user overrides)
  static String get bannerAdUnitId => useTestAds ? _testBannerId : liveBannerId;
  static String get interstitialAdUnitId =>
      useTestAds ? _testInterstitialId : liveInterstitialId;
  static String get rewardedAdUnitId =>
      useTestAds ? _testRewardedId : liveRewardedId;
}
