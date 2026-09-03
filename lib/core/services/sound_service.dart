import 'package:flutter/services.dart';

import '../storage/local_storage.dart';

/// Plays lightweight, fully local feedback (system click sound + haptics).
///
/// No audio assets, no network, no extra dependencies. Everything is gated by
/// the user's sound setting; the app is fully functional with sound off.
abstract final class SoundService {
  static bool get _enabled => LocalStorage.instance.soundEnabled;

  /// Subtle feedback for a plain tap (buttons, cells).
  static void tap() {
    if (_enabled) {
      SystemSound.play(SystemSoundType.click);
    }
    HapticFeedback.lightImpact();
  }

  /// Feedback for a correct answer.
  static void correct() {
    if (_enabled) {
      SystemSound.play(SystemSoundType.click);
    }
    HapticFeedback.lightImpact();
  }

  /// Feedback for a wrong answer or a failed round.
  static void wrong() {
    if (_enabled) {
      SystemSound.play(SystemSoundType.alert);
    }
    HapticFeedback.heavyImpact();
  }

  /// Feedback when a session finishes.
  static void finished() {
    if (_enabled) {
      SystemSound.play(SystemSoundType.alert);
    }
    HapticFeedback.mediumImpact();
  }
}