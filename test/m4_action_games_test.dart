import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/action/endless_runner.dart';
import 'package:offline_games/games/action/platformer.dart';
import 'package:offline_games/games/action/tower_defense.dart';
import 'package:offline_games/games/action/space_shooter.dart';
import 'package:offline_games/games/action/rhythm_tap.dart';

void main() {
  test('runner has grounded jump, increases distance, fairly spaced obstacles and collision', () {
    final g = EndlessRunnerEngine(random: math.Random(4))..reset();
    g.jump();
    g.jump();
    expect(g.jumps, 1);
    g.tick(.3);
    expect(g.bottom, lessThan(70));
    expect(g.grounded, isFalse);
    g.tick(.85);
    expect(g.grounded, isTrue);
    expect(g.distance, greaterThan(0));
    g.tick(2);
    expect(g.obstacles, isNotEmpty);
    expect(g.nextGap, greaterThan(0));
    expect(g.nextGap, lessThan(80));
    final copy = EndlessRunnerEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.distance, g.distance);
    g.obstacles
      ..clear()
      ..add(RunnerObstacle(21, 8, 12));
    g.tick(.02);
    expect(g.finished, isTrue);
    expect(g.won, isFalse);
  });
  test(
    'platformer hold/release, jumping, lives, level progression and save',
    () {
      final g = PlatformerEngine()..reset();
      g.commandDown('Right');
      g.tick(.3);
      expect(g.x, greaterThan(18));
      g.jump();
      g.tick(.25);
      expect(g.bottom, lessThan(70));
      g.commandUp('Right');
      final x = g.x;
      g.tick(.1);
      expect(g.x, x);
      final copy = PlatformerEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.x, g.x);
      g.x = 60;
      g.bottom = 82;
      g.vy = 0;
      g.grounded = false;
      g.tick(.9);
      expect(g.lives, 2);
      expect(g.x, 8);
      for (var level = 1; level <= 3; level++) {
        g.x = 238;
        g.bottom = 82;
        g.vy = 0;
        g.grounded = true;
        g.tick(.03);
      }
      expect(g.finished, isTrue);
      expect(g.won, isTrue);
      expect(g.level, 3);
    },
  );
  test(
    'tower defense economy, path restrictions, kills, waves and victory',
    () {
      final g = TowerDefenseEngine()..reset();
      expect(g.build(TowerDefenseEngine.path.first, 0), isFalse);
      expect(g.build(16, 0), isTrue);
      expect(g.coins, 75);
      expect(g.build(16, 1), isFalse);
      expect(g.upgrade(16), isTrue);
      expect(g.towers.single.level, 2);
      expect(g.coins, 25);
      expect(g.sell(16), isTrue);
      expect(g.coins, 77);
      expect(g.build(16, 0), isTrue);
      g.startWave();
      g.tick(.4);
      expect(g.enemies, isNotEmpty);
    },
  );
  test('tower defense targets a creature, finishes waves and records loss', () {
    final g = TowerDefenseEngine()..reset();
    expect(g.build(16, 0), isTrue);
    g.startWave();
    g.spawned = g.count;
    g.enemies
      ..clear()
      ..add(DefenseEnemy(0, 1, 1));
    g.tick(.02);
    expect(g.kills, 1);
    expect(g.running, isFalse);
    final copy = TowerDefenseEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.towers.single.cell, 16);
    g.wave = 9;
    g.startWave();
    g.spawned = g.count;
    g.enemies.clear();
    g.tick(.02);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
    final loss = TowerDefenseEngine()..reset();
    loss.startWave();
    loss.lives = 1;
    loss.enemies.add(
      DefenseEnemy(TowerDefenseEngine.path.length - 1.001, 20, 20),
    );
    loss.tick(.05);
    expect(loss.finished, isTrue);
    expect(loss.won, isFalse);
  });
  test('space shooter auto-fires, clears drones, shield visibly absorbs hit and final wave wins', () {
    final g = SpaceShooterEngine(random: math.Random(2))..reset();
    g.tick(1.0);
    expect(g.spawned, greaterThan(0));
    expect(g.bolts, isNotEmpty);
    g.foes
      ..clear()
      ..add(SpaceFoe(const Offset(50, 30), 1, 1, false));
    g.bolts
      ..clear()
      ..add(SpaceBolt(const Offset(50, 30), Offset.zero, false));
    g.tick(.01);
    expect(g.kills, 1);
    g.shield = 5;
    g.bolts.add(SpaceBolt(g.player, Offset.zero, true));
    g.tick(.01);
    expect(g.shield, 0);
    expect(g.lives, 3);
    g.invulnerable = 0;
    g.bolts.add(SpaceBolt(g.player, Offset.zero, true));
    g.tick(.01);
    expect(g.lives, 2);
    final copy = SpaceShooterEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.lives, 2);
    g.wave = 5;
    g.spawned = g.quota;
    g.foes.clear();
    g.bolts.clear();
    g.tick(.01);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
  });
  test('Rhythm Tap has separate start, correct judgments, miss and perfect completion', () {
    final g = RhythmTapEngine(random: math.Random(5))..reset();
    g.tick(2);
    expect(g.elapsed, 0);
    expect(g.controls, contains('Start rhythm'));
    g.startRhythm();
    final n = g.notes.first;
    g.tick(n.time);
    expect(g.hitLane(n.lane), isTrue);
    expect(g.perfect, 1);
    expect(g.combo, 1);
    expect(g.takeTone(), n.lane);
    final n2 = g.notes[1];
    g.tick(n2.time + .12 - g.elapsed);
    expect(g.hitLane(n2.lane), isTrue);
    expect(g.good, 1);
    final copy = RhythmTapEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.perfect, 1);
    expect(copy.elapsed, g.elapsed);
    g.tick(g.notes[2].time + g.window + .01 - g.elapsed);
    expect(g.misses, greaterThanOrEqualTo(1));
    expect(g.combo, 0);
    final full = RhythmTapEngine(random: math.Random(2))..reset();
    full.startRhythm();
    for (final note in full.notes) {
      full.tick(note.time - full.elapsed);
      expect(full.hitLane(note.lane), isTrue);
    }
    full.tick(full.window + .1);
    expect(full.finished, isTrue);
    expect(full.won, isTrue);
    expect(full.perfect, full.notes.length);
  });
  test('action engines reject malformed snapshots', () {
    for (final g in [
      EndlessRunnerEngine(),
      PlatformerEngine(),
      TowerDefenseEngine(),
      SpaceShooterEngine(),
      RhythmTapEngine(),
    ]) {
      g.reset();
      final before = g.save();
      expect(g.restore('{"v":1}'), isFalse);
      expect(g.save(), before);
    }
  });
}
