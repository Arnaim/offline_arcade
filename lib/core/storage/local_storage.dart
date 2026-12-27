import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight persistence layer on top of `SharedPreferences`.
///
/// All data lives on-device; the app never touches the network. Every game
/// talks to this class instead of `SharedPreferences` directly.
class LocalStorage {
  LocalStorage._(this._prefs);

  static LocalStorage? _instance;
  final SharedPreferences _prefs;

  /// Initializes the singleton. Call once at app startup (or in tests with
  /// `SharedPreferences.setMockInitialValues`).
  static Future<LocalStorage> init() async {
    final prefs = await SharedPreferences.getInstance();
    final storage = LocalStorage._(prefs);
    await storage._migrate();
    _instance = storage;
    return _instance!;
  }

  static const int currentSchemaVersion = 2;
  static const _schemaKey = 'storage_schema_version';

  int get schemaVersion => _prefs.getInt(_schemaKey) ?? 1;

  // Existing score/statistic keys are deliberately unchanged.
  // Write the version marker last so a failed migration can be retried.
  Future<void> _migrate() async {
    if (schemaVersion >= currentSchemaVersion) return;
    if (!_prefs.containsKey('settings_haptics')) {
      if (!await _prefs.setBool('settings_haptics', true)) {
        throw StateError('Could not migrate haptic preference');
      }
    }
    if (!await _prefs.setInt(_schemaKey, currentSchemaVersion)) {
      throw StateError('Could not save storage schema');
    }
  }

  static LocalStorage get instance {
    assert(_instance != null, 'LocalStorage.init() must be called first.');
    return _instance!;
  }

  /// Resets the singleton so a fresh one can be created (used in tests).
  static void resetInstance() => _instance = null;

  // ---------------------------------------------------------------------------
  // Best scores
  // ---------------------------------------------------------------------------

  static String _bestKey(String gameId) => 'best_$gameId';

  int? getBestScore(String gameId) => _prefs.getInt(_bestKey(gameId));

  /// Stores [value] as the best score for [gameId] when it beats the stored
  /// one (taking [lowerIsBetter] into account). Returns `true` when a new
  /// record was set.
  Future<bool> updateBestScore(
    String gameId,
    int value, {
    required bool lowerIsBetter,
  }) async {
    final current = getBestScore(gameId);
    final isNewBest = current == null ||
        (lowerIsBetter ? value < current : value > current);
    if (isNewBest) {
      await _prefs.setInt(_bestKey(gameId), value);
    }
    return isNewBest;
  }

  // ---------------------------------------------------------------------------
  // Statistics
  // ---------------------------------------------------------------------------

  static String _statKey(String key) => 'stat_$key';

  int? getStatistic(String key) => _prefs.getInt(_statKey(key));

  Future<void> saveStatistic(String key, int value) =>
      _prefs.setInt(_statKey(key), value);

  Future<void> incrementStatistic(String key, [int by = 1]) =>
      saveStatistic(key, (getStatistic(key) ?? 0) + by);

  /// Records one completed play session of [gameId].
  Future<void> recordSession(String gameId) =>
      incrementStatistic('sessions_$gameId');

  /// Number of completed sessions for [gameId].
  int getSessions(String gameId) => getStatistic('sessions_$gameId') ?? 0;

  /// Total sessions across all games.
  int get totalSessions {
    final ids = <String>{};
    for (final key in _prefs.getKeys()) {
      if (key.startsWith('stat_sessions_')) {
        ids.add(key.substring('stat_sessions_'.length));
      }
    }
    var total = 0;
    for (final id in ids) {
      total += getSessions(id);
    }
    return total;
  }

  /// The game with the most completed sessions (favorite), or null.
  String? get favoriteGameId {
    String? best;
    var bestCount = 0;
    final ids = <String>{};
    for (final key in _prefs.getKeys()) {
      if (key.startsWith('stat_sessions_')) {
        ids.add(key.substring('stat_sessions_'.length));
      }
    }
    for (final id in ids) {
      final count = getSessions(id);
      if (count > bestCount) {
        bestCount = count;
        best = id;
      }
    }
    return best;
  }

  // ---------------------------------------------------------------------------
  // Play time
  // ---------------------------------------------------------------------------

  Future<void> addPlayTime(Duration duration) => incrementStatistic(
        'play_time_ms',
        duration.inMilliseconds,
      );

  Duration get totalPlayTime =>
      Duration(milliseconds: getStatistic('play_time_ms') ?? 0);

  /// Clears every score and statistic (keeps settings).
  Future<void> resetStatistics() async {
    final keys = _prefs.getKeys().where(
          (k) => k.startsWith('best_') || k.startsWith('stat_'),
        );
    for (final key in keys) {
      await _prefs.remove(key);
    }
  }

  // ---------------------------------------------------------------------------
  // Resumable game state, separate from historical scores.
  String? loadGameState(String gameId) => _prefs.getString('save_$gameId');
  Future<void> saveGameState(String gameId, String state) => _prefs.setString('save_$gameId', state);
  Future<void> clearGameState(String gameId) => _prefs.remove('save_$gameId');

  // Settings
  // ---------------------------------------------------------------------------

  static const _soundKey = 'settings_sound';
  static const _themeKey = 'settings_theme';

  bool get hapticsEnabled => _prefs.getBool('settings_haptics') ?? true;

  Future<void> setHapticsEnabled(bool value) =>
      _prefs.setBool('settings_haptics', value);

  bool get soundEnabled => _prefs.getBool(_soundKey) ?? true;

  Future<void> setSoundEnabled(bool value) => _prefs.setBool(_soundKey, value);

  ThemeMode get themeMode {
    switch (_prefs.getString(_themeKey)) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);
}