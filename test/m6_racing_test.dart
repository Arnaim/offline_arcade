import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/racing/circuit_racing.dart';
import 'package:offline_games/games/racing/highway_dodge.dart';
import 'package:offline_games/games/racing/retro_3d_racing.dart';

void main() {
  test(
    'circuit supports simultaneous steering and boost, release and brake',
    () {
      final g = CircuitRacingEngine()..reset();
      g.commandDown('Left');
      g.commandDown('Boost');
      g.tick(0.2);
      expect(g.lane, lessThan(0));
      expect(g.boost, lessThan(1));
      expect(g.held, containsAll(['Left', 'Boost']));
      g.commandUp('Left');
      final line = g.lane;
      g.tick(0.2);
      expect(g.lane, line);
      g.cancelDrag();
      expect(g.held, isEmpty);
      final fast = g.speed;
      g.commandDown('Brake');
      g.tick(0.2);
      expect(g.speed, lessThan(fast));
      final copy = CircuitRacingEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.progress, g.progress);
      expect(copy.held, isEmpty);
      expect(copy.restore('{}'), isFalse);
    },
  );
  test('circuit contacts slow player and completed rivals keep their finishing rank', () {
    final g = CircuitRacingEngine()..reset();
    g.progress = 0.1;
    g.lane = -0.52;
    g.rivals[0] = 0.105;
    g.tick(0.01);
    expect(g.crashes, 1);
    expect(g.hit, greaterThan(0));
    g.progress = 2.999;
    g.speed = 0.07;
    g.rivals.setAll(0, [3, 2.8, 3]);
    g.tick(0.1);
    expect(g.finished, isTrue);
    expect(g.rank, 3);
    expect(g.won, isFalse);
    final copy = CircuitRacingEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.rank, 3);
    g.reset();
    g.progress = 2.999;
    g.rivals.setAll(0, [2.7, 2.8, 2.9]);
    g.tick(0.12);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
    expect(g.rank, 1);
  });
  test('circuit track positions close the loop and lanes remain distinct', () {
    expect(
      (CircuitRacingEngine.onTrack(0, 0) - CircuitRacingEngine.onTrack(1, 0))
          .distance,
      lessThan(0.00001),
    );
    expect(
      (CircuitRacingEngine.onTrack(0, -1) - CircuitRacingEngine.onTrack(0, 1))
          .distance,
      greaterThan(12),
    );
  });
  test(
    'highway tap swipe, smooth steering, wave spacing and bounded traffic',
    () {
      final g = HighwayDodgeEngine()..reset();
      g.tap(const Offset(74, 70));
      g.tick(0.25);
      expect(g.x, greaterThan(50));
      g.drag(const Offset(80, 80), const Offset(25, 80));
      expect(g.lane, 1);
      g.command('←');
      expect(g.lane, 0);
      // The initial single-car wave was already spawned during steering.
      expect(g.traffic, hasLength(1));
      // Isolate the next wave at the higher stage to check its open lane.
      g.traffic.clear();
      g.distance = 400;
      g.nextSpawn = 0;
      g.spawnIndex = 2;
      g.tick(0.01);
      expect(g.traffic, hasLength(2));
      expect(g.traffic.map((v) => v.lane).toSet(), hasLength(2));
      expect(g.nextSpawn, greaterThan(35));
      final copy = HighwayDodgeEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.traffic.length, 2);
      expect(copy.distance, g.distance);
      expect(copy.restore('{}'), isFalse);
    },
  );
  test('highway hull, contact immunity, passing and loss', () {
    final g = HighwayDodgeEngine()..reset();
    g.nextSpawn = 40;
    g.traffic.add(HighwayCar(1, 82, 0));
    g.tick(0.01);
    expect(g.lives, 2);
    g.traffic.add(HighwayCar(1, 82, 1));
    g.tick(0.01);
    expect(g.lives, 2);
    g.cooldown = 0;
    g.traffic.add(HighwayCar(0, 109.9, 2));
    g.tick(0.02);
    expect(g.passed, 1);
    g.traffic.add(HighwayCar(1, 82, 2));
    g.tick(0.01);
    expect(g.lives, 1);
    g.cooldown = 0;
    g.traffic.add(HighwayCar(1, 82, 2));
    g.tick(0.01);
    expect(g.finished, isTrue);
    expect(g.lives, 0);
    expect(g.recordedWin, isNull);
  });
  test('pseudo-3D projection finite, monotonic and bounded across curves', () {
    for (var world = 0.0; world <= 1260; world += 70) {
      var previous = Retro3DRacingEngine.project(world, 0);
      for (var z = 5.0; z <= 180; z += 5) {
        final p = Retro3DRacingEngine.project(world, z);
        expect(p.y, lessThanOrEqualTo(previous.y));
        expect(p.halfWidth, lessThanOrEqualTo(previous.halfWidth));
        expect(p.center, inInclusiveRange(12, 88));
        expect(p.scale, inInclusiveRange(0.04, 1.0));
        previous = p;
      }
    }
  });
  test('retro 3D turbo, curve drift, checkpoint time and collision', () {
    final g = Retro3DRacingEngine()..reset();
    g.distance = 100;
    g.traffic.clear();
    g.nextVehicle = 1000;
    g.tick(0.2);
    expect(g.lane, lessThan(0));
    g.commandDown('Right');
    g.commandDown('Turbo');
    g.tick(0.2);
    expect(g.turbo, lessThan(1));
    expect(g.lane, greaterThan(0));
    g.cancelDrag();
    expect(g.held, isEmpty);
    g.distance = 419.9;
    g.speed = 47;
    g.timeLeft = 4;
    g.tick(0.1);
    expect(g.stage, 2);
    expect(g.timeLeft, greaterThan(13));
    final copy = Retro3DRacingEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.stage, 2);
    expect(copy.timeLeft, g.timeLeft);
    copy.traffic.add(RoadTraffic(copy.distance + 4, copy.lane, 0));
    final remaining = copy.timeLeft;
    copy.tick(0.02);
    expect(copy.contacts, 1);
    expect(copy.timeLeft, lessThan(remaining - 1));
    expect(copy.restore('{}'), isFalse);
  });
  test('retro 3D finishes on distance and fails when time expires', () {
    final g = Retro3DRacingEngine()..reset();
    g.distance = 1259;
    g.stage = 3;
    g.timeLeft = 4;
    g.speed = 50;
    g.tick(0.1);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
    expect(g.score, greaterThan(1260));
    g.reset();
    g.timeLeft = 0.01;
    g.tick(0.02);
    expect(g.finished, isTrue);
    expect(g.won, isFalse);
  });
}
