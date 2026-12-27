import 'package:flutter/material.dart';

import '../storage/local_storage.dart';
import 'sound_service.dart';

/// Small notifier bridging the settings UI to persisted settings.
class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController instance = SettingsController._();

  ThemeMode get themeMode => LocalStorage.instance.themeMode;

  bool get soundEnabled => LocalStorage.instance.soundEnabled;

  bool get musicEnabled => LocalStorage.instance.musicEnabled;
  double get musicVolume => LocalStorage.instance.musicVolume;
  double get effectsVolume => LocalStorage.instance.effectsVolume;
  bool get reducedMotion => LocalStorage.instance.reducedMotion;

  Future<void> setMusicEnabled(bool value) async {
    await LocalStorage.instance.setMusicEnabled(value);
    notifyListeners();
    await SoundService.syncSettings();
  }
  Future<void> setMusicVolume(double value) async {
    await LocalStorage.instance.setMusicVolume(value);
    notifyListeners();
    await SoundService.syncSettings();
  }
  Future<void> setEffectsVolume(double value) async {
    await LocalStorage.instance.setEffectsVolume(value);
    notifyListeners();
    await SoundService.syncSettings();
  }
  Future<void> setReducedMotion(bool value) async {
    await LocalStorage.instance.setReducedMotion(value);
    notifyListeners();
  }

  bool get hapticsEnabled => LocalStorage.instance.hapticsEnabled;

  Future<void> setHapticsEnabled(bool value) async {
    await LocalStorage.instance.setHapticsEnabled(value);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await LocalStorage.instance.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) async {
    await LocalStorage.instance.setSoundEnabled(value);
    notifyListeners();
    await SoundService.syncSettings();
  }
}