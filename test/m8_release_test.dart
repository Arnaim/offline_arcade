import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/core/services/sound_service.dart';
import 'package:offline_games/games/arcade_v2/arcade_engine.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/adventure/dungeon_crawler.dart';
import 'package:offline_games/games/game_registry.dart';
import 'package:offline_games/settings/settings_screen.dart';
import 'package:offline_games/statistics/statistics_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ContinuousScoreEngine extends ArcadeEngine {
  int writes = 0;
  @override
  String get id => 'highway_dodge';
  @override
  String get title => 'Continuous score probe';
  @override
  String get instruction => 'Test only';
  @override
  String get environment => 'city';
  @override
  Color get accent => Colors.cyan;
  @override
  bool get realtime => true;
  @override
  void reset() {
    score = 0;
    finished = won = false;
  }

  @override
  void tick(double seconds) {
    score += 1;
  }

  @override
  void paint(Canvas canvas) {}
  @override
  String save() {
    writes++;
    return '$score';
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  test('v2 schema 4, legacy statistics, XP, preferences and saves remain untouched', () async {
    SharedPreferences.setMockInitialValues({
      'storage_schema_version': 4,
      'best_reaction': 218,
      'best_snake': 150,
      'stat_sessions_reaction': 7,
      'stat_player_xp': 420,
      'stat_player_coins': 37,
      'settings_sound': false,
      'save_snake': 'legacy-snapshot',
      'best_crazy_eights': 1000,
      'stat_sessions_crazy_eights': 2,
    });
    final s = await LocalStorage.init();
    expect(gameRegistry.length, 50);
    expect(legacyGames.length, 19);
    expect(s.getBestScore('reaction'), 218);
    expect(s.getBestScore('snake'), 150);
    expect(s.totalSessions, 9);
    expect(s.playerXp, 420);
    expect(s.coins, 37);
    expect(s.soundEnabled, isFalse);
    expect(s.loadGameState('snake'), 'legacy-snapshot');
    expect(s.getBestScore('crazy_eights'), 1000);
    expect(gameById('crazy_eights')?.title, 'Crazy Eights');
  });
  testWidgets('settings shows actual catalog count and version', (
    tester,
  ) async {
    await LocalStorage.init();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: SettingsScreen())),
    );
    await tester.scrollUntilVisible(
      find.textContaining('50 retro arcade'),
      350,
    );
    expect(find.textContaining('50 retro arcade'), findsOneWidget);
    expect(find.text('Version 3.0.0'), findsOneWidget);
  });
  testWidgets('archived records remain visible in statistics but not browse', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'best_crazy_eights': 1000,
      'stat_sessions_crazy_eights': 2,
    });
    await LocalStorage.init();
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StatisticsScreen())),
    );
    await tester.scrollUntilVisible(
      find.text('Crazy Eights (archived)'),
      450,
      maxScrolls: 40,
    );
    expect(find.text('Crazy Eights (archived)'), findsOneWidget);
    expect(browseGames(query: 'crazy eights'), isEmpty);
  });
  testWidgets(
    'continuous score frames do not write every tick; pause persists',
    (tester) async {
      await LocalStorage.init();
      final engine = _ContinuousScoreEngine();
      await tester.pumpWidget(
        MaterialApp(home: ArcadeScreen(create: () => engine)),
      );
      await tester.tap(find.text('Start'));
      await tester.pump();
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(engine.score, greaterThan(10));
      expect(engine.writes, lessThan(engine.score));
      await tester.tap(find.text('Pause'));
      await tester.pump();
      expect(LocalStorage.instance.loadGameState(engine.id), '${engine.score}');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
  test('dungeon defeating monster on key collects it immediately', () {
    final g = DungeonCrawlerEngine()..reset();
    final key = g.items.entries.singleWhere((e) => e.value == 'K').key;
    g.player = key - 1;
    g.monsters
      ..clear()
      ..add(DungeonMonster(key, 1, 0));
    g.move(key);
    expect(g.player, key);
    expect(g.keyFound, isTrue);
    expect(g.items.containsKey(key), isFalse);
  });
  testWidgets('rhythm native settings hook remains safe on test platform', (
    tester,
  ) async {
    await LocalStorage.init();
    SoundService.beginRhythm();
    await tester.pump();
    SoundService.endRhythm();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
  for (final id in [
    'chess',
    'color_clash',
    'platformer',
    'circuit_racing',
    'retro_maze_fps',
    'dungeon_crawler',
  ]) {
    testWidgets('$id fits landscape at 1.15x text', (tester) async {
      await LocalStorage.init();
      tester.view.physicalSize = const Size(740, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.15)),
            child: child!,
          ),
          home: Builder(builder: gameById(id)!.builder),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(
        find.byKey(const Key('arcade_playfield')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
