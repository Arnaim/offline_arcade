import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../storage/local_storage.dart';

/// Original bundled Android/iOS chiptune audio. Other platforms retain system
/// feedback. All audio settings and haptics are independent.
abstract final class SoundService {
  static const _channel = MethodChannel('offline_arcade/audio');
  static bool get _nativePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  static bool _nativeReady = false;
  static int _musicSuppressions = 0;

  /// Rhythm games need an uncluttered beat. Do not change the user's saved
  /// music preference; simply suppress the loop while the rhythm screen is open.
  static void beginRhythm() {
    _musicSuppressions++;
    unawaited(syncSettings());
  }

  static void endRhythm() {
    if (_musicSuppressions > 0) {
      _musicSuppressions--;
    }
    unawaited(syncSettings());
  }

  static Future<void> syncSettings() async {
    if (!_nativePlatform) return;
    final s = LocalStorage.instance;
    try {
      _nativeReady =
          await _channel.invokeMethod<bool>('settings', {
            'music': s.musicEnabled && _musicSuppressions == 0,
            'effects': s.soundEnabled,
            'musicVolume': s.musicVolume,
            'effectsVolume': s.effectsVolume,
          }) ??
          false;
    } on MissingPluginException {
      _nativeReady = false;
    } on PlatformException {
      _nativeReady = false;
    }
  }

  static Future<void> _effect(String name, SystemSoundType fallback) async {
    final s = LocalStorage.instance;
    if (!s.soundEnabled || s.effectsVolume == 0) return;
    if (_nativePlatform && _nativeReady) {
      try {
        // Do not fall back to a system sound when native audio focus is denied.
        await _channel.invokeMethod<bool>('effect', {'name': name});
        return;
      } on MissingPluginException {
        _nativeReady = false;
      } on PlatformException {
        _nativeReady = false;
      }
    }
    await SystemSound.play(fallback);
  }

  static void tap() {
    unawaited(_effect('tap', SystemSoundType.click));
    if (LocalStorage.instance.hapticsEnabled) HapticFeedback.lightImpact();
  }

  static void correct() {
    unawaited(_effect('correct', SystemSoundType.click));
    if (LocalStorage.instance.hapticsEnabled) HapticFeedback.lightImpact();
  }

  static void wrong() {
    unawaited(_effect('wrong', SystemSoundType.alert));
    if (LocalStorage.instance.hapticsEnabled) HapticFeedback.heavyImpact();
  }

  static void finished() {
    unawaited(_effect('finish', SystemSoundType.alert));
    if (LocalStorage.instance.hapticsEnabled) HapticFeedback.mediumImpact();
  }

  static void achievement() {
    unawaited(_effect('achievement', SystemSoundType.click));
    if (LocalStorage.instance.hapticsEnabled) HapticFeedback.mediumImpact();
  }

  static void pad(int i) {
    if (i >= 0 && i < 4) unawaited(_effect('pad$i', SystemSoundType.click));
  }
}
