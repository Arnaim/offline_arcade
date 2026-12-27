import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/player_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lightweight persistence layer on top of `SharedPreferences`.
///
/// All data lives on-device; the app never touches the network. Every game
/// talks to this class instead of `SharedPreferences` directly.
class LocalStorage extends ChangeNotifier {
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

  static const int currentSchemaVersion = 4;
  Future<void> _writes = Future.value();

  Future<T> _serial<T>(Future<T> Function() action) {
    final next = _writes.then((_) => action());
    _writes = next.then<void>((_) {}, onError: (Object error, StackTrace stack) {});
    return next;
  }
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

  /// Stores a finished run once per caller, with separate mode history.
  /// Historic lifetime counters are retained; only new sessions have dates.
  Future<void> recordSession(String gameId, {int? score, bool newBest = false,
      bool? won, String mode = 'classic', DateTime? at}) => _serial(() async {
    final day = arcadeDay(at ?? DateTime.now());
    await incrementStatistic('sessions_$gameId');
    await incrementStatistic('day_sessions_$day');
    if (won != null) {
      await incrementStatistic('decided_$gameId');
      if (won) await incrementStatistic('wins_$gameId');
    }
    if (newBest) await incrementStatistic('new_records');
    final history = _prefs.getStringList('history_sessions') ?? <String>[];
    final next = [jsonEncode(SessionRecord(gameId: gameId,date:day,mode:mode,
        score:score,won:won,newBest:newBest).toJson()),...history.take(499)];
    await _prefs.setStringList('history_sessions',next);
    await _award(20 + (newBest ? 10 : 0) + (won == true ? 10 : 0),
        5 + (newBest ? 3 : 0) + (won == true ? 2 : 0));
    notifyListeners();
  });

  int get playerXp => getStatistic('player_xp') ?? 0;
  int get coins => getStatistic('player_coins') ?? 0;
  int get playerLevel => 1 + playerXp ~/ 200;
  int get xpInLevel => playerXp % 200;
  int get recordCount => getStatistic('new_records') ?? 0;
  int get dailyCompleted => getStatistic('daily_completed') ?? 0;
  int get marathonsCompleted => getStatistic('marathons_completed') ?? 0;
  int sessionsOn(String day) => getStatistic('day_sessions_$day') ?? 0;
  int playMsOn(String day) => getStatistic('day_play_$day') ?? 0;
  int wins(String gameId) => getStatistic('wins_$gameId') ?? 0;
  int decided(String gameId) => getStatistic('decided_$gameId') ?? 0;
  int playMsFor(String gameId) => getStatistic('play_game_$gameId') ?? 0;
  List<SessionRecord> get sessionHistory {
    final result = <SessionRecord>[];
    for (final raw in _prefs.getStringList('history_sessions') ?? const <String>[]) {
      try {
        result.add(SessionRecord.fromJson(jsonDecode(raw) as Map<String,dynamic>));
      } catch (_) { /* Ignore corrupt individual entries. */ }
    }
    return result;
  }

  Future<void> _award(int xp,int money) async {
    await saveStatistic('player_xp', playerXp + xp);
    await saveStatistic('player_coins', coins + money);
  }
  bool dailyDone(String day) => _prefs.getBool('daily_$day') ?? false;
  Future<bool> completeDaily(String day) => _serial(() async {
    if (dailyDone(day)) return false;
    await _prefs.setBool('daily_$day',true);
    await incrementStatistic('daily_completed');
    await _award(100,25);
    notifyListeners();
    return true;
  });
  Future<void> completeMarathon() => _serial(() async {
    await incrementStatistic('marathons_completed');
    await _award(120,30);
    notifyListeners();
  });
  int get dailyStreak {
    var day = DateTime.now();
    if (!dailyDone(arcadeDay(day))) day = calendarOffset(day,-1);
    var count = 0;
    while (dailyDone(arcadeDay(day))) {
      count++;
      day = calendarOffset(day,-1);
    }
    return count;
  }
  bool ownsSkin(CabinetSkin skin) =>
      skin == CabinetSkin.classic || (_prefs.getBool('progress_skin_${skin.name}') ?? false);
  CabinetSkin get equippedSkin {
    final name = _prefs.getString('progress_skin_equipped');
    return CabinetSkin.values.firstWhere((s) => s.name == name && ownsSkin(s),
        orElse: () => CabinetSkin.classic);
  }
  Future<bool> selectSkin(CabinetSkin skin) => _serial(() async {
    if (!ownsSkin(skin)) {
      if (coins < skin.cost) return false;
      await saveStatistic('player_coins',coins-skin.cost);
      await _prefs.setBool('progress_skin_${skin.name}',true);
    }
    await _prefs.setString('progress_skin_equipped',skin.name);
    notifyListeners();
    return true;
  });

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

  Future<void> addPlayTime(Duration duration, {String? gameId, DateTime? at}) => _serial(() async {
    final ms = duration.inMilliseconds;
    if (ms <= 0) return;
    await incrementStatistic('play_time_ms',ms);
    await incrementStatistic('day_play_${arcadeDay(at ?? DateTime.now())}',ms);
    if (gameId != null) await incrementStatistic('play_game_$gameId',ms);
    notifyListeners();
  });

  Duration get totalPlayTime =>
      Duration(milliseconds: getStatistic('play_time_ms') ?? 0);

  /// Clears every score and statistic (keeps settings).
  Future<void> resetStatistics() => _serial(() async {
    final keys = _prefs.getKeys().where(
          (k) => k.startsWith('best_') || k.startsWith('stat_') || k.startsWith('history_') || k.startsWith('daily_') || k.startsWith('progress_'),
        );
    for (final key in keys) {
      await _prefs.remove(key);
    }
    notifyListeners();
  });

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

  bool get musicEnabled => _prefs.getBool('settings_music') ?? false;
  Future<void> setMusicEnabled(bool value) => _prefs.setBool('settings_music', value);
  double get musicVolume => (_prefs.getDouble('settings_music_volume') ?? 0.45).clamp(0.0, 1.0).toDouble();
  Future<void> setMusicVolume(double value) => _prefs.setDouble('settings_music_volume', value.clamp(0.0, 1.0).toDouble());
  double get effectsVolume => (_prefs.getDouble('settings_effects_volume') ?? 0.7).clamp(0.0, 1.0).toDouble();
  Future<void> setEffectsVolume(double value) => _prefs.setDouble('settings_effects_volume', value.clamp(0.0, 1.0).toDouble());
  bool get reducedMotion => _prefs.getBool('settings_reduced_motion') ?? false;
  Future<void> setReducedMotion(bool value) => _prefs.setBool('settings_reduced_motion', value);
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