import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/adventure/target_range.dart';
import 'package:offline_games/games/adventure/retro_maze_fps.dart';
import 'package:offline_games/games/adventure/alien_survival.dart';
import 'package:offline_games/games/adventure/dungeon_crawler.dart';

Set<int> reachable(List<String> map) {
  final size = map.first.length, rows = map.length;
  final start =
      map.indexWhere((r) => r.contains('S')) * size +
      map.firstWhere((r) => r.contains('S')).indexOf('S');
  final seen = {start}, q = [start];
  for (var i = 0; i < q.length; i++) {
    final c = q[i], x = c % size, y = c ~/ size;
    for (final n in [
      if (x > 0) c - 1,
      if (x < size - 1) c + 1,
      if (y > 0) c - size,
      if (y < rows - 1) c + size,
    ]) {
      if (map[n ~/ size][n % size] != '#' && seen.add(n)) {
        q.add(n);
      }
    }
  }
  return seen;
}

void main() {
  test('target range distinct taps, combo, expiration and final timer', () {
    final g = TargetRangeEngine()..reset();
    g.tick(0.2);
    expect(g.targets, hasLength(1));
    final t = g.targets.single;
    g.tap(t.position);
    expect(g.hits, 1);
    expect(g.combo, 1);
    expect(g.score, 28);
    g.tap(const Offset(0, 0));
    expect(g.combo, 0);
    expect(g.misses, 1);
    g.targets.add(NeonTarget(const Offset(30, 30), 8, 0.05, true));
    g.tick(0.1);
    expect(g.misses, 2);
    g.targets.add(NeonTarget(const Offset(60, 60), 8, 1, true));
    final copy = TargetRangeEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    copy.tap(const Offset(60, 60));
    expect(copy.score, 81);
    copy.elapsed = 44.9;
    copy.tick(0.2);
    expect(copy.finished, isTrue);
    expect(copy.restore('{}'), isFalse);
  });
  test(
    'all dungeon and maze levels have reachable objectives and uniform borders',
    () {
      for (final maps in [DungeonCrawlerEngine.maps, RetroMazeFpsEngine.maps]) {
        for (final map in maps) {
          final width = map.first.length;
          expect(
            map.every(
              (r) => r.length == width && r.startsWith('#') && r.endsWith('#'),
            ),
            isTrue,
          );
          expect(map.first.split('').every((c) => c == '#'), isTrue);
          expect(map.last.split('').every((c) => c == '#'), isTrue);
          final paths = reachable(map);
          for (var y = 0; y < map.length; y++) {
            for (var x = 0; x < width; x++) {
              if (!['#', '.'].contains(map[y][x])) {
                expect(paths, contains(y * width + x));
              }
            }
          }
        }
      }
    },
  );
  test(
    'retro maze rays are finite and wall blocks motion and drone interaction',
    () {
      final g = RetroMazeFpsEngine()..reset();
      expect(g.rayDistance(g.player, 0), closeTo(3.5, 0.001));
      expect(g.rayDistance(g.player, math.pi), closeTo(0.5, 0.001));
      for (var i = 0; i < 64; i++) {
        final d = g.rayDistance(g.player, i * 2 * math.pi / 64);
        expect(d.isFinite, isTrue);
        expect(d, greaterThan(0));
      }
      g.drones
        ..clear()
        ..add(MazeDrone(const Offset(6.5, 1.5), 1));
      g.command('Pulse');
      expect(g.drones, hasLength(1));
      g.commandDown('Forward');
      for (var i = 0; i < 20; i++) {
        g.tick(0.25);
      }
      expect(g.player.dx, lessThan(5));
      expect(g.walkable(g.player), isTrue);
      g.cancelDrag();
      expect(g.held, isEmpty);
    },
  );
  test(
    'retro maze disables visible drones, restores, and advances unlocked exits',
    () {
      final g = RetroMazeFpsEngine()..reset();
      g.drones
        ..clear()
        ..add(MazeDrone(const Offset(3.5, 1.5), 1));
      g.command('Pulse');
      expect(g.disabled, 1);
      expect(g.drones, isEmpty);
      final copy = RetroMazeFpsEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.disabled, 1);
      expect(copy.drones, isEmpty);
      for (var i = 1; i <= 3; i++) {
        copy.drones.clear();
        copy.player = copy.exit;
        copy.tick(0.05);
      }
      expect(copy.finished, isTrue);
      expect(copy.won, isTrue);
      expect(copy.score, greaterThanOrEqualTo(1000));
      expect(copy.restore('bad'), isFalse);
    },
  );
  test('arena move, pulse, crystals, upgrade and dash are independent', () {
    final g = AlienSurvivalEngine()..reset();
    g.tap(const Offset(80, 50));
    g.tick(0.25);
    expect(g.player.dx, greaterThan(50));
    g.target = g.player;
    g.spawn = 10;
    g.fire = 0;
    g.aliens.add(Alien(g.player + const Offset(3, 0), 1, 0));
    g.tick(0.02);
    expect(g.kills, 1);
    expect(g.energy, 1);
    expect(g.hp, 5);
    g.energy = 5;
    g.hp = 3;
    g.command('Upgrade');
    expect(g.level, 2);
    expect(g.hp, 4);
    expect(g.energy, 0);
    g.command('Dash');
    expect(g.dashWait, greaterThan(0));
    final copy = AlienSurvivalEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.level, 2);
    expect(copy.player, g.player);
    expect(copy.restore('{}'), isFalse);
  });
  test('arena contact immunity and survival vs loss', () {
    final g = AlienSurvivalEngine()..reset();
    g.spawn = 10;
    g.fire = 10;
    g.aliens.add(Alien(g.player, 2, 1));
    g.tick(0.02);
    expect(g.hp, 4);
    g.aliens.add(Alien(g.player, 2, 1));
    g.tick(0.02);
    expect(g.hp, 4);
    g.aliens.clear();
    g.elapsed = 74.99;
    g.tick(0.05);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
    g.reset();
    g.hp = 1;
    g.fire = 10;
    g.aliens.add(Alien(g.player, 2, 1));
    g.tick(0.05);
    expect(g.finished, isTrue);
    expect(g.won, isFalse);
  });
  test('dungeon walls and turns, key gate, items, combat and potion', () {
    final g = DungeonCrawlerEngine()..reset();
    g.command('↑');
    expect(g.turns, 0);
    g.monsters.clear();
    final exit = g.items.entries.singleWhere((e) => e.value == 'E').key;
    g.player = exit - 1;
    g.move(exit);
    expect(g.stage, 1);
    final key = g.items.entries.singleWhere((e) => e.value == 'K').key;
    g.player = key - 1;
    g.move(key);
    expect(g.keyFound, isTrue);
    final chest = g.items.entries.singleWhere((e) => e.value == 'C').key;
    g.player = chest - 1;
    g.move(chest);
    expect(g.attack, 2);
    expect(g.treasure, 1);
    g.monsters.add(DungeonMonster(chest + 1, 2, 0));
    g.move(chest + 1);
    expect(g.kills, 1);
    g.hp = 3;
    g.command('Potion (1)');
    expect(g.hp, 7);
    expect(g.potions, 0);
    final copy = DungeonCrawlerEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.keyFound, isTrue);
    expect(copy.attack, 2);
    copy.player = exit - 1;
    copy.move(exit);
    expect(copy.stage, 2);
    expect(copy.keyFound, isFalse);
    expect(copy.restore('{}'), isFalse);
  });
  test('dungeon can reach final exit and record a loss', () {
    final g = DungeonCrawlerEngine()..reset();
    for (var i = 1; i <= 3; i++) {
      g.monsters.clear();
      g.keyFound = true;
      final exit = g.items.entries.singleWhere((e) => e.value == 'E').key;
      g.player = DungeonCrawlerEngine.neighbors(exit)
          .firstWhere((c) => !g.wall(c));
      g.move(exit);
    }
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
    g.reset();
    g.hp = 1;
    g.monsters
      ..clear()
      ..add(DungeonMonster(12, 2, 1));
    g.command('→');
    expect(g.finished, isTrue);
    expect(g.won, isFalse);
  });
}
