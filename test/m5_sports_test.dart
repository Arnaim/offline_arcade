import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/sports/bowling.dart';
import 'package:offline_games/games/sports/mini_golf.dart';
import 'package:offline_games/games/sports/darts.dart';
import 'package:offline_games/games/sports/penalty_shootout.dart';

void main() {
  test('bowling perfect game has twelve strikes and scores 300', () {
    final g = BowlingEngine()..reset();
    for (var i = 0; i < 12; i++) {
      g.recordRoll(10);
    }
    expect(g.rolls.length, 12);
    expect(g.finished, isTrue);
    expect(g.score, 300);
    g.recordRoll(10);
    expect(g.score, 300);
  });
  test('bowling spare bonuses and final fill, open frame has no fill', () {
    final g = BowlingEngine()..reset();
    for (var i = 0; i < 10; i++) {
      g.recordRoll(5);
      g.recordRoll(5);
    }
    expect(g.finished, isFalse);
    g.recordRoll(5);
    expect(g.score, 150);
    expect(g.finished, isTrue);
    g.reset();
    for (var i = 0; i < 10; i++) {
      g.recordRoll(3);
      g.recordRoll(4);
    }
    expect(g.finished, isTrue);
    expect(g.score, 70);
  });
  test('bowling shot animates, clears pins, restores in-flight and bans extra fill', () {
    final g = BowlingEngine()..reset();
    g.meter = 0.8;
    g.command('Roll');
    g.tick(0.25);
    final copy = BowlingEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    copy.tick(1);
    expect(copy.last, 10);
    expect(copy.stage, 2);
    expect(copy.pins.every((p) => p), isTrue);
    expect(copy.restore('{}'), isFalse);
    for (var i = 0; i < 8; i++) {
      copy.recordRoll(10);
    }
    copy.recordRoll(10);
    copy.recordRoll(7);
    copy.recordRoll(4);
    expect(copy.finished, isFalse);
    copy.recordRoll(3);
    expect(copy.finished, isTrue);
    expect(copy.score, 287);
  });
  test('golf aim-putt sinks first hole, saves, honors cap on strokes', () {
    final g = MiniGolfEngine()..reset();
    g.tap(g.hole.cup);
    g.command('Putt');
    expect(g.moving, isTrue);
    for (var i = 0; i < 240 && g.stage == 1; i++) {
      g.tick(1 / 60);
    }
    expect(g.stage, 2);
    expect(g.sunk, 1);
    expect(g.score, 115);
    final copy = MiniGolfEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.ball, g.ball);
    expect(copy.totalStrokes, 1);
    copy.strokes = 9;
    copy.velocity = const Offset(0.9, 0);
    copy.tick(0.1);
    expect(copy.stage, 3);
    expect(copy.sunk, 1);
    expect(copy.restore('{}'), isFalse);
  });
  test('golf collisions bounce and sand dissipates speed faster', () {
    final g = MiniGolfEngine()..reset();
    g.stage = 2;
    g.ball = const Offset(40, 54);
    g.velocity = const Offset(0, -50);
    g.tick(0.12);
    expect(g.velocity.dy, greaterThan(0));
    g.ball = const Offset(80, 48);
    g.velocity = const Offset(0, 30);
    g.tick(0.1);
    expect(g.velocity.distance, lessThan(25));
    g.reset();
    g.drag(const Offset(50, 86), const Offset(50, 54));
    expect(g.velocity.dy, lessThan(0));
    expect(g.strokes, 1);
  });
  test('darts board maps bull, single, double, triple, adjacent and miss', () {
    const p = DartsEngine.center;
    expect(DartsEngine.pointsAt(p), 50);
    expect(DartsEngine.pointsAt(p + const Offset(0, 3)), 25);
    expect(DartsEngine.pointsAt(p - const Offset(0, 10)), 20);
    expect(DartsEngine.pointsAt(p - const Offset(0, 21)), 60);
    expect(DartsEngine.pointsAt(p - const Offset(0, 34)), 40);
    expect(DartsEngine.pointsAt(p + const Offset(21, 0)), 18);
    expect(DartsEngine.pointsAt(p - const Offset(0, 38)), 0);
  });
  test(
    'darts throws cannot be spammed and finish after fifteen, restore flight',
    () {
      final g = DartsEngine()..reset();
      g.tap(const Offset(50, 25));
      g.command('Throw');
      g.command('Throw');
      final copy = DartsEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      copy.tick(0.4);
      expect(copy.thrown, 1);
      for (var i = 1; i < 15; i++) {
        copy.tap(DartsEngine.center);
        copy.command('Throw');
        copy.tick(0.4);
      }
      expect(copy.finished, isTrue);
      expect(copy.thrown, 15);
      expect(copy.score, greaterThan(0));
      expect(copy.restore('nope'), isFalse);
    },
  );
  test(
    'shootout keeper can save or miss; ten attempts and in-flight restoration',
    () {
      final g = PenaltyShootoutEngine()..reset();
      g.tap(const Offset(50, 31));
      g.command('Kick');
      g.tick(0.22);
      final copy = PenaltyShootoutEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      for (var i = 0; i < 100 && copy.attempts == 0; i++) {
        copy.tick(0.01);
      }
      expect(copy.results.single, isFalse);
      copy.tick(1);
      copy.keeperX = 79;
      copy.phase = 0.75;
      copy.tap(const Offset(16, 15));
      copy.command('Kick');
      for (var i = 0; i < 100 && copy.attempts == 1; i++) {
        copy.tick(0.01);
      }
      expect(copy.results.last, isTrue);
      while (!copy.finished) {
        copy.tick(1);
        copy.tap(const Offset(84, 15));
        copy.command('Kick');
        for (var i = 0; i < 60; i++) {
          copy.tick(0.01);
        }
      }
      expect(copy.attempts, 10);
      expect(copy.score, copy.results.where((r) => r).length);
      expect(copy.restore('{}'), isFalse);
    },
  );
}
