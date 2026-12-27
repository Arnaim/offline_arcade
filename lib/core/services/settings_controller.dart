import 'package:flutter/material.dart';

import '../storage/local_storage.dart';

/// Small notifier bridging the settings UI to persisted settings.
class SettingsController extends ChangeNotifier {
  SettingsController._();

  static final SettingsController instance = SettingsController._();

  ThemeMode get themeMode => LocalStorage.instance.themeMode;

  bool get soundEnabled => LocalStorage.instance.soundEnabled;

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
  }
}