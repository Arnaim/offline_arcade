import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class RoadProjection {
  const RoadProjection(this.center, this.y, this.halfWidth, this.scale);
  final double center, y, halfWidth, scale;
}

class RoadTraffic {
  RoadTraffic(this.world, this.lane, this.kind);
  double world;
  final double lane;
  final int kind;
}

/// Bounded pseudo-3D strip renderer; 36 road strips, no mesh or GPU dependency.
class Retro3DRacingEngine extends ArcadeEngine {
  @override
  String get id => 'retro_3d_racing';
  @override
  String get title => 'Retro 3D Racing';
  @override
  String get instruction =>
      'Hold left/right through curves. Turbo past traffic; reach three checkpoints before the clock runs out.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFF084C8);
  @override
  bool get realtime => true;
  static const checkpoint = 420.0,
      length = checkpoint * 3,
      viewDistance = 180.0,
      strips = 36;
  static const trafficColors = [
    Color(0xFFE9685A),
    Color(0xFFFFCB59),
    Color(0xFF88D9A1),
  ];
  final held = <String>{};
  final traffic = <RoadTraffic>[];
  double distance = 0,
      lane = 0,
      timeLeft = 17,
      speed = 30,
      turbo = 1,
      burst = 0,
      hit = 0,
      nextVehicle = 100;
  int spawnIndex = 0, passed = 0, contacts = 0;
  @override
  List<String> get controls => ['Left', 'Turbo', 'Brake', 'Right'];
  @override
  List<String> get holdControls => controls;
  @override
  String get status => finished
      ? (won ? 'Finish line!' : 'Time expired')
      : 'Checkpoint $stage / 3 · ${timeLeft.ceil()}s · ${(speed * 3.2).round()} km/h';
  @override
  List<(String, String)> get resultStats => [
    ('Checkpoints', '${math.min(3, distance.floor() ~/ checkpoint.toInt())}/3'),
    ('Passed', '$passed'),
    ('Contacts', '$contacts'),
  ];
  @override
  void reset() {
    score = passed = contacts = spawnIndex = 0;
    stage = 1;
    finished = won = false;
    distance = lane = burst = hit = 0;
    timeLeft = 17;
    speed = 30;
    turbo = 1;
    nextVehicle = 100;
    held.clear();
    traffic.clear();
    _spawnAhead();
  }

  static double curveAt(double world) =>
      0.75 * math.sin(world / 88) + 0.22 * math.sin(world / 34);
  static RoadProjection project(double world, double z) {
    final t = 1 - (z / viewDistance).clamp(0.0, 1.0).toDouble();
    final perspective = t * t;
    final curve = curveAt(world + z * 0.55);
    return RoadProjection(
      50 + curve * 34 * (1 - perspective),
      22 + 70 * perspective,
      3.5 + 41 * perspective,
      0.04 + 0.96 * perspective,
    );
  }

  void _spawnAhead() {
    while (nextVehicle - distance < viewDistance + 35 && traffic.length < 7) {
      final lane = [-0.56, 0.0, 0.56][(spawnIndex * 7 + spawnIndex ~/ 4) % 3];
      traffic.add(RoadTraffic(nextVehicle, lane, spawnIndex % 3));
      spawnIndex++;
      nextVehicle += 85 + (spawnIndex % 3) * 12;
    }
  }

  @override
  void commandDown(String label) {
    if (!finished && controls.contains(label)) {
      held.add(label);
    }
  }

  @override
  void cancelDrag() {
    held.clear();
  }

  @override
  void commandUp(String label) {
    held.remove(label);
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label == 'Left') {
      lane = (lane - 0.19).clamp(-1.25, 1.25).toDouble();
    }
    if (label == 'Right') {
      lane = (lane + 0.19).clamp(-1.25, 1.25).toDouble();
    }
    if (label == 'Turbo' && turbo > 0.04) {
      burst = 0.9;
    }
    if (label == 'Brake') {
      speed = math.max(17.0, speed - 15);
    }
  }

  @override
  void tap(Offset p) {
    if (!finished) {
      lane = ((p.dx - 50) / 41).clamp(-0.95, 0.95).toDouble();
    }
  }

  @override
  void pointer(Offset p) => tap(p);
  @override
  void drag(Offset from, Offset to) => tap(to);
  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    var rest = seconds.clamp(0.0, 0.25).toDouble();
    while (rest > 0 && !finished) {
      final dt = math.min(rest, 1 / 90);
      rest -= dt;
      timeLeft = math.max(0.0, timeLeft - dt);
      hit = math.max(0.0, hit - dt);
      burst = math.max(0.0, burst - dt);
      final steer =
          (held.contains('Right') ? 1 : 0) - (held.contains('Left') ? 1 : 0);
      final boosting =
          (held.contains('Turbo') || burst > 0) &&
          turbo > 0.003 &&
          !held.contains('Brake');
      if (boosting) {
        turbo = math.max(0.0, turbo - dt * 0.24);
      } else {
        turbo = math.min(1.0, turbo + dt * 0.12);
      }
      lane = (lane + (steer * 1.6 - curveAt(distance) * speed / 55 * 0.54) * dt)
          .clamp(-1.25, 1.25)
          .toDouble();
      final desired = held.contains('Brake')
          ? 19.0
          : lane.abs() > 0.92
          ? 25.0
          : boosting
          ? 71.0
          : 47.0;
      speed += (desired - speed) * math.min(1.0, dt * 2.1);
      distance = math.min(length, distance + speed * dt);
      for (var i = traffic.length - 1; i >= 0; i--) {
        final car = traffic[i];
        car.world += (18 + car.kind * 4) * dt;
        final z = car.world - distance;
        if (z < 10 && z > -5 && (car.lane - lane).abs() < 0.24 && hit == 0) {
          speed *= 0.55;
          timeLeft = math.max(0.0, timeLeft - 1.5);
          hit = 0.85;
          contacts++;
          traffic.removeAt(i);
        } else if (z < -8) {
          passed++;
          traffic.removeAt(i);
        }
      }
      _spawnAhead();
      final nextStage = math.min(3, distance.floor() ~/ checkpoint.toInt() + 1);
      if (nextStage > stage) {
        stage = nextStage;
        timeLeft += 10;
      }
      score = distance.floor() + passed * 35;
      if (distance >= length || timeLeft == 0) {
        finished = true;
        won = distance >= length;
        if (won) {
          score += timeLeft.floor() * 25 + 400;
        }
        held.clear();
      }
    }
  }

  @override
  void paint(Canvas c) {
    final sky = [
      const Color(0xFF5D416C),
      const Color(0xFF794A67),
      const Color(0xFF242A50),
    ][stage - 1];
    final ground = [
      const Color(0xFF34695E),
      const Color(0xFFAC7354),
      const Color(0xFF263E58),
    ][stage - 1];
    PixelArt.rect(c, const Rect.fromLTWH(0, 0, 100, 100), sky);
    c.drawCircle(
      const Offset(77, 12),
      7,
      Paint()
        ..color = stage == 3
            ? const Color(0xFFE2DBBE)
            : const Color(0xFFFFC682),
    );
    for (var i = 0; i < 9; i++) {
      final x = i * 15.0 - 8;
      final path = Path()
        ..moveTo(x, 22)
        ..lineTo(x + 8, 9 + (i * 7 % 8).toDouble())
        ..lineTo(x + 22, 22)
        ..close();
      c.drawPath(
        path,
        Paint()..color = Color.lerp(sky, Colors.black, 0.25 + i % 3 * 0.10)!,
      );
    }
    PixelArt.rect(c, const Rect.fromLTWH(0, 22, 100, 78), ground);
    for (var i = strips - 1; i >= 0; i--) {
      final z1 = i * viewDistance / strips,
          z2 = (i + 1) * viewDistance / strips;
      final near = project(distance, z1), far = project(distance, z2);
      final stripe = ((distance + z1) / 8).floor().isEven;
      if (stripe) {
        PixelArt.rect(
          c,
          Rect.fromLTRB(0, far.y, 100, near.y),
          Color.lerp(ground, Colors.black, 0.12)!,
        );
      }
      _quad(
        c,
        near,
        far,
        -1.10,
        1.10,
        stripe ? Colors.white : const Color(0xFFDA535B),
      );
      _quad(
        c,
        near,
        far,
        -1,
        1,
        stripe ? const Color(0xFF444757) : const Color(0xFF3E4252),
      );
      if (stripe) {
        for (final mark in [-1 / 3, 1 / 3]) {
          _quad(c, near, far, mark - 0.018, mark + 0.018, Colors.white70);
        }
      }
    }
    // Project roadside scenery at a fixed world spacing, far-to-near.
    final first = ((distance + viewDistance) / 30).floor() * 30.0;
    for (var world = first; world >= distance + 8; world -= 30) {
      final p = project(distance, world - distance);
      for (final side in [-1.0, 1.0]) {
        final x = p.center + side * p.halfWidth * 1.36;
        final h = 16 * p.scale;
        PixelArt.rect(
          c,
          Rect.fromLTWH(x - p.scale, p.y - h * 0.65, 2 * p.scale, h * 0.65),
          const Color(0xFF704D3D),
        );
        final path = Path()
          ..moveTo(x, p.y - h)
          ..lineTo(x - 5 * p.scale, p.y - h * 0.34)
          ..lineTo(x + 5 * p.scale, p.y - h * 0.34)
          ..close();
        c.drawPath(
          path,
          Paint()
            ..color = stage == 2
                ? const Color(0xFF7D9C59)
                : const Color(0xFF2F7460),
        );
      }
    }
    final visible =
        traffic
            .where(
              (v) =>
                  v.world - distance >= 0 && v.world - distance <= viewDistance,
            )
            .toList()
          ..sort((a, b) => b.world.compareTo(a.world));
    for (final v in visible) {
      final p = project(distance, v.world - distance);
      rearCar(
        c,
        Offset(p.center + p.halfWidth * v.lane, p.y),
        p.scale * 15,
        trafficColors[v.kind],
      );
    }
    final player = project(distance, 0);
    if (hit == 0 || (hit * 14).floor().isEven) {
      rearCar(
        c,
        Offset(player.center + lane * player.halfWidth, 90),
        18,
        accent,
      );
    }
    PixelArt.rect(
      c,
      const Rect.fromLTWH(3, 94, 94, 4),
      const Color(0xFF141A2C),
    );
    PixelArt.rect(c, Rect.fromLTWH(3, 94, 94 * distance / length, 4), accent);
    for (var i = 1; i < 3; i++) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(3 + 94 * i / 3 - 0.35, 94, 0.7, 4),
        Colors.white,
      );
    }
    PixelArt.rect(c, const Rect.fromLTWH(4, 3, 28, 3), const Color(0xFF151927));
    PixelArt.rect(c, Rect.fromLTWH(4, 3, 28 * turbo, 3), accent);
    PixelArt.label(c, 'TURBO', const Offset(18, 8), size: 3);
    PixelArt.label(
      c,
      '${timeLeft.ceil()}s',
      const Offset(88, 6),
      size: 5,
      color: timeLeft < 5 ? Colors.redAccent : Colors.white,
    );
  }

  void _quad(
    Canvas c,
    RoadProjection near,
    RoadProjection far,
    double left,
    double right,
    Color color,
  ) {
    final p = Path()
      ..moveTo(far.center + far.halfWidth * left, far.y)
      ..lineTo(far.center + far.halfWidth * right, far.y)
      ..lineTo(near.center + near.halfWidth * right, near.y)
      ..lineTo(near.center + near.halfWidth * left, near.y)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }

  static void rearCar(Canvas c, Offset bottom, double w, Color body) {
    final h = w * 0.53;
    c.drawOval(
      Rect.fromCenter(center: bottom, width: w * 1.16, height: h * 0.34),
      Paint()..color = const Color(0x66000000),
    );
    PixelArt.rect(
      c,
      Rect.fromLTWH(
        bottom.dx - w * 0.49,
        bottom.dy - h * 0.45,
        w * 0.19,
        h * 0.48,
      ),
      const Color(0xFF131923),
    );
    PixelArt.rect(
      c,
      Rect.fromLTWH(
        bottom.dx + w * 0.30,
        bottom.dy - h * 0.45,
        w * 0.19,
        h * 0.48,
      ),
      const Color(0xFF131923),
    );
    final roof = Path()
      ..moveTo(bottom.dx - w * 0.46, bottom.dy - h * 0.52)
      ..lineTo(bottom.dx - w * 0.29, bottom.dy - h)
      ..lineTo(bottom.dx + w * 0.29, bottom.dy - h)
      ..lineTo(bottom.dx + w * 0.46, bottom.dy - h * 0.52)
      ..close();
    c.drawPath(roof, Paint()..color = Color.lerp(body, Colors.white, 0.3)!);
    PixelArt.rect(
      c,
      Rect.fromLTWH(
        bottom.dx - w * 0.27,
        bottom.dy - h * 0.90,
        w * 0.54,
        h * 0.29,
      ),
      const Color(0xFF2A3A51),
    );
    PixelArt.rect(
      c,
      Rect.fromLTWH(bottom.dx - w * 0.5, bottom.dy - h * 0.56, w, h * 0.43),
      body,
    );
    for (final x in [-0.42, 0.25]) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(
          bottom.dx + w * x,
          bottom.dy - h * 0.43,
          w * 0.17,
          h * 0.14,
        ),
        const Color(0xFFFF5A65),
      );
    }
    PixelArt.rect(
      c,
      Rect.fromLTWH(
        bottom.dx - w * 0.11,
        bottom.dy - h * 0.35,
        w * 0.22,
        h * 0.13,
      ),
      const Color(0xFFF6E7C8),
    );
    PixelArt.rect(
      c,
      Rect.fromLTWH(
        bottom.dx - w * 0.44,
        bottom.dy - h * 0.15,
        w * 0.88,
        h * 0.10,
      ),
      const Color(0xFF252837),
    );
  }

  @override
  String save() => jsonEncode({
    'd': distance,
    'l': lane,
    't': timeLeft,
    'v': speed,
    'b': turbo,
    'bt': burst,
    'h': hit,
    'n': nextVehicle,
    'i': spawnIndex,
    'p': passed,
    'c': contacts,
    's': score,
    'done': finished,
    'traffic': traffic.map((v) => [v.world, v.lane, v.kind]).toList(),
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      final tr = (j['traffic'] as List).map((v) {
        final l = v as List;
        return RoadTraffic(
          (l[0] as num).toDouble(),
          (l[1] as num).toDouble(),
          l[2] as int,
        );
      }).toList();
      double n(String k) => (j[k] as num).toDouble();
      final d = n('d'),
          l = n('l'),
          t = n('t'),
          v = n('v'),
          b = n('b'),
          bt = n('bt'),
          h = n('h'),
          nxt = n('n');
      final i = j['i'] as int,
          p = j['p'] as int,
          c = j['c'] as int,
          s = j['s'] as int,
          done = j['done'] as bool;
      if ([d, l, t, v, b, bt, h, nxt].any((v) => !v.isFinite) ||
          d < 0 ||
          d > length ||
          l.abs() > 1.25 ||
          t < 0 ||
          t > 37 ||
          v < 0 ||
          v > 75 ||
          b < 0 ||
          b > 1 ||
          bt < 0 ||
          bt > 0.9 ||
          h < 0 ||
          h > 0.85 ||
          nxt < 0 ||
          i < 0 ||
          p < 0 ||
          c < 0 ||
          s < 0 ||
          tr.length > 7 ||
          tr.any(
            (v) =>
                !v.world.isFinite ||
                !v.lane.isFinite ||
                v.world < 0 ||
                v.lane.abs() > 1 ||
                v.kind < 0 ||
                v.kind > 2,
          )) {
        return false;
      }
      distance = d;
      lane = l;
      timeLeft = t;
      speed = v;
      turbo = b;
      burst = bt;
      hit = h;
      nextVehicle = nxt;
      spawnIndex = i;
      passed = p;
      contacts = c;
      score = s;
      finished = done;
      won = done && d >= length;
      stage = math.min(3, d.floor() ~/ checkpoint.toInt() + 1);
      traffic
        ..clear()
        ..addAll(tr);
      held.clear();
      return true;
    } catch (_) {
      return false;
    }
  }
}
