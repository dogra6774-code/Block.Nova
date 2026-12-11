import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/ad_config.dart';
import 'sound_service.dart';

class GameData extends ChangeNotifier {
  static final GameData instance = GameData._();
  GameData._();

  late SharedPreferences _prefs;
  bool _initialized = false;

  int coins = 12450;
  int diamonds = 85;
  int classicBestScore = 0;
  int highestAdventureLevel = 1;
  Map<int, int> levelStars = {}; // levelNumber -> 1..3 stars
  List<int> highScores = [];

  // Boosters inventory
  int rotateCount = 3;
  int hammerCount = 3;
  int refreshCount = 3;
  int rocketCount = 2;
  int bombCount = 2;

  // Themes & Skins
  String equippedBlockTheme = 'neon_cyber';
  String equippedBoardTheme = 'cosmic_dark';
  String equippedEffectTheme = 'nova_sparks';
  Set<String> unlockedThemes = {'neon_cyber', 'cosmic_dark', 'nova_sparks'};

  // Monetization & Retention
  bool adsRemoved = false;
  int gamesPlayedSinceAd = 0;
  String lastDailyGiftDate = '';
  int dailyGiftStreak = 0;
  String lastFreeSpinDate = '';

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();

    coins = _prefs.getInt('coins') ?? 12450;
    diamonds = _prefs.getInt('diamonds') ?? 85;
    classicBestScore = _prefs.getInt('classicBestScore') ?? 0;
    highestAdventureLevel = _prefs.getInt('highestAdventureLevel') ?? 1;

    final starsJson = _prefs.getString('levelStars');
    if (starsJson != null) {
      final decoded = jsonDecode(starsJson) as Map<String, dynamic>;
      levelStars = decoded.map((k, v) => MapEntry(int.parse(k), v as int));
    }

    final scoresList = _prefs.getStringList('highScores');
    if (scoresList != null) {
      highScores = scoresList.map(int.parse).toList();
    }

    rotateCount = _prefs.getInt('rotateCount') ?? 3;
    hammerCount = _prefs.getInt('hammerCount') ?? 3;
    refreshCount = _prefs.getInt('refreshCount') ?? 3;
    rocketCount = _prefs.getInt('rocketCount') ?? 2;
    bombCount = _prefs.getInt('bombCount') ?? 2;

    equippedBlockTheme = _prefs.getString('equippedBlockTheme') ?? 'neon_cyber';
    equippedBoardTheme = _prefs.getString('equippedBoardTheme') ?? 'cosmic_dark';
    equippedEffectTheme = _prefs.getString('equippedEffectTheme') ?? 'nova_sparks';
    final savedUnlocked = _prefs.getStringList('unlockedThemes');
    if (savedUnlocked != null) {
      unlockedThemes = savedUnlocked.toSet();
    }

    adsRemoved = _prefs.getBool('adsRemoved') ?? false;
    lastDailyGiftDate = _prefs.getString('lastDailyGiftDate') ?? '';
    dailyGiftStreak = _prefs.getInt('dailyGiftStreak') ?? 0;
    lastFreeSpinDate = _prefs.getString('lastFreeSpinDate') ?? '';

    SoundService.instance.soundEnabled = _prefs.getBool('soundEnabled') ?? true;
    SoundService.instance.hapticsEnabled = _prefs.getBool('hapticsEnabled') ?? true;

    // Load Easy AdMob Overrides saved inside app settings
    AdConfig.adsEnabled = _prefs.getBool('ad_enabled') ?? AdConfig.adsEnabled;
    AdConfig.useTestAds = _prefs.getBool('ad_test_mode') ?? AdConfig.useTestAds;
    AdConfig.liveBannerId = _prefs.getString('ad_banner_id') ?? AdConfig.liveBannerId;
    AdConfig.liveInterstitialId =
        _prefs.getString('ad_interstitial_id') ?? AdConfig.liveInterstitialId;
    AdConfig.liveRewardedId =
        _prefs.getString('ad_rewarded_id') ?? AdConfig.liveRewardedId;

    _initialized = true;
    notifyListeners();
  }

  Future<void> save() async {
    await _prefs.setInt('coins', coins);
    await _prefs.setInt('diamonds', diamonds);
    await _prefs.setInt('classicBestScore', classicBestScore);
    await _prefs.setInt('highestAdventureLevel', highestAdventureLevel);
    await _prefs.setString(
      'levelStars',
      jsonEncode(levelStars.map((k, v) => MapEntry(k.toString(), v))),
    );
    await _prefs.setStringList(
      'highScores',
      highScores.map((e) => e.toString()).toList(),
    );
    await _prefs.setInt('rotateCount', rotateCount);
    await _prefs.setInt('hammerCount', hammerCount);
    await _prefs.setInt('refreshCount', refreshCount);
    await _prefs.setInt('rocketCount', rocketCount);
    await _prefs.setInt('bombCount', bombCount);
    await _prefs.setString('equippedBlockTheme', equippedBlockTheme);
    await _prefs.setString('equippedBoardTheme', equippedBoardTheme);
    await _prefs.setString('equippedEffectTheme', equippedEffectTheme);
    await _prefs.setStringList('unlockedThemes', unlockedThemes.toList());
    await _prefs.setBool('adsRemoved', adsRemoved);
    await _prefs.setString('lastDailyGiftDate', lastDailyGiftDate);
    await _prefs.setInt('dailyGiftStreak', dailyGiftStreak);
    await _prefs.setString('lastFreeSpinDate', lastFreeSpinDate);
    await _prefs.setBool('soundEnabled', SoundService.instance.soundEnabled);
    await _prefs.setBool('hapticsEnabled', SoundService.instance.hapticsEnabled);
    notifyListeners();
  }

  Future<void> saveAdSettings({
    required bool enabled,
    required bool testMode,
    required String bannerId,
    required String interstitialId,
    required String rewardedId,
  }) async {
    AdConfig.adsEnabled = enabled;
    AdConfig.useTestAds = testMode;
    AdConfig.liveBannerId = bannerId.trim();
    AdConfig.liveInterstitialId = interstitialId.trim();
    AdConfig.liveRewardedId = rewardedId.trim();

    await _prefs.setBool('ad_enabled', enabled);
    await _prefs.setBool('ad_test_mode', testMode);
    await _prefs.setString('ad_banner_id', AdConfig.liveBannerId);
    await _prefs.setString('ad_interstitial_id', AdConfig.liveInterstitialId);
    await _prefs.setString('ad_rewarded_id', AdConfig.liveRewardedId);
    notifyListeners();
  }

  void addCoins(int amount) {
    coins += amount;
    save();
  }

  void addDiamonds(int amount) {
    diamonds += amount;
    save();
  }

  void recordClassicScore(int score) {
    if (score > classicBestScore) {
      classicBestScore = score;
    }
    if (score > 0) {
      highScores.add(score);
      highScores.sort((a, b) => b.compareTo(a));
      if (highScores.length > 10) {
        highScores = highScores.sublist(0, 10);
      }
    }
    save();
  }

  void completeAdventureLevel(int level, int stars) {
    final prev = levelStars[level] ?? 0;
    if (stars > prev) {
      levelStars[level] = stars;
    }
    if (level >= highestAdventureLevel && level < 1000) {
      highestAdventureLevel = level + 1;
    }
    save();
  }

  String get todayKey {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  bool get canClaimDailyGift => lastDailyGiftDate != todayKey;
  bool get canUseFreeSpin => lastFreeSpinDate != todayKey;

  int getChapterStars(int chapterIndex) {
    int total = 0;
    final start = chapterIndex * 15 + 1;
    for (int lvl = start; lvl < start + 15; lvl++) {
      total += levelStars[lvl] ?? 0;
    }
    return total;
  }
}
