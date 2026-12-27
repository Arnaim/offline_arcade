import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });

  test('schema migration preserves legacy records and is idempotent', () async {
    SharedPreferences.setMockInitialValues({
      'best_reaction': 218,
      'stat_sessions_reaction': 7,
      'settings_sound': false,
      'settings_theme': 'dark',
    });
    var storage = await LocalStorage.init();
    expect(storage.schemaVersion, LocalStorage.currentSchemaVersion);
    expect(storage.getBestScore('reaction'), 218);
    expect(storage.totalSessions, 7);
    expect(storage.soundEnabled, isFalse);
    expect(storage.themeMode, ThemeMode.dark);
    expect(storage.hapticsEnabled, isTrue);
    await storage.setHapticsEnabled(false);
    LocalStorage.resetInstance();
    storage = await LocalStorage.init();
    expect(storage.hapticsEnabled, isFalse);
    expect(storage.getBestScore('reaction'), 218);
    await storage.resetStatistics();
    expect(storage.schemaVersion, LocalStorage.currentSchemaVersion);
    expect(storage.hapticsEnabled, isFalse);
  });

  group('LocalStorage best scores', () {
    test('updateBestScore keeps the better value per direction', () async {
      final storage = await LocalStorage.init();

      expect(await storage.updateBestScore('reaction', 250, lowerIsBetter: true), isTrue);
      expect(await storage.updateBestScore('reaction', 300, lowerIsBetter: true), isFalse);
      expect(await storage.updateBestScore('reaction', 218, lowerIsBetter: true), isTrue);
      expect(storage.getBestScore('reaction'), 218);

      expect(await storage.updateBestScore('quick_math', 400, lowerIsBetter: false), isTrue);
      expect(await storage.updateBestScore('quick_math', 900, lowerIsBetter: false), isTrue);
      expect(await storage.updateBestScore('quick_math', 500, lowerIsBetter: false), isFalse);
      expect(storage.getBestScore('quick_math'), 900);
    });
  });

  group('LocalStorage statistics', () {
    test('sessions accumulate per game', () async {
      final storage = await LocalStorage.init();
      await storage.recordSession('reaction');
      await storage.recordSession('reaction');
      await storage.recordSession('memory_grid');
      expect(storage.getSessions('reaction'), 2);
      expect(storage.totalSessions, 3);
      expect(storage.favoriteGameId, 'reaction');
    });

    test('play time accumulates', () async {
      final storage = await LocalStorage.init();
      expect(storage.totalPlayTime, Duration.zero);
      await storage.addPlayTime(const Duration(minutes: 2, seconds: 30));
      expect(storage.totalPlayTime, const Duration(minutes: 2, seconds: 30));
    });

    test('resetStatistics clears scores and stats but keeps settings', () async {
      final storage = await LocalStorage.init();
      await storage.updateBestScore('reaction', 218, lowerIsBetter: true);
      await storage.recordSession('reaction');
      await storage.addPlayTime(const Duration(seconds: 60));
      await storage.setSoundEnabled(false);
      await storage.setThemeMode(ThemeMode.dark);

      await storage.resetStatistics();

      expect(storage.getBestScore('reaction'), isNull);
      expect(storage.totalSessions, 0);
      expect(storage.totalPlayTime, Duration.zero);
      expect(storage.soundEnabled, isFalse);
      expect(storage.themeMode, ThemeMode.dark);
    });
  });

  test('audio and reduced-motion settings persist independently', () async {
    var s=await LocalStorage.init();
    expect(s.musicEnabled,isFalse);
    expect(s.soundEnabled,isTrue);
    await s.setMusicEnabled(true);
    await s.setMusicVolume(0.25);
    await s.setEffectsVolume(0.4);
    await s.setReducedMotion(true);
    await s.setHapticsEnabled(false);
    await s.setSoundEnabled(false);
    LocalStorage.resetInstance();
    s=await LocalStorage.init();
    expect(s.musicEnabled,isTrue);
    expect(s.musicVolume,0.25);
    expect(s.effectsVolume,0.4);
    expect(s.reducedMotion,isTrue);
    expect(s.hapticsEnabled,isFalse);
    expect(s.soundEnabled,isFalse);
    await s.resetStatistics();
    expect(s.musicEnabled,isTrue);
    expect(s.reducedMotion,isTrue);
  });

  group('LocalStorage settings', () {
    test('sound and theme persist', () async {
      final storage = await LocalStorage.init();
      expect(storage.soundEnabled, isTrue);
      expect(storage.themeMode, ThemeMode.system);

      await storage.setSoundEnabled(false);
      await storage.setThemeMode(ThemeMode.light);
      expect(storage.soundEnabled, isFalse);
      expect(storage.themeMode, ThemeMode.light);

      await storage.setThemeMode(ThemeMode.dark);
      expect(storage.themeMode, ThemeMode.dark);
    });
  });
}