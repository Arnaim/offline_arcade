import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/racing_sprites.dart';

class HighwayCar {
  HighwayCar(this.lane, this.y, this.kind);
  final int lane, kind;
  double y;
}

class HighwayDodgeEngine extends ArcadeEngine {
  @override
  String get id => 'highway_dodge';
  @override
  String get title => 'Highway Dodge';
  @override
  String get instruction =>
      'Tap a lane, swipe left/right or use the arrow buttons. Pass traffic and survive as the highway gets faster.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  bool get realtime => true;
  @override
  bool? get recordedWin => null;
  static const laneX = [26.0, 50.0, 74.0];
  static const colors = ['red', 'yellow', 'green', 'black'];
  final traffic = <HighwayCar>[];
  int lane = 1, lives = 3, passed = 0, spawnIndex = 0;
  double x = 50, distance = 0, scroll = 0, cooldown = 0, nextSpawn = 0.8;
  double get speed => math.min(66.0, 26 + distance / 29);
  @override
  String get status =>
      'Hull $lives / 3 · Passed $passed · ${speed.round()} pace';
  @override
  List<String> get controls => ['←', '→'];
  @override
  List<(String, String)> get resultStats => [
    ('Traffic passed', '$passed'),
    ('Distance', '${distance.floor()}'),
  ];
  @override
  void reset() {
    traffic.clear();
    lane = 1;
    lives = 3;
    passed = spawnIndex = score = 0;
    stage = 1;
    finished = won = false;
    x = 50;
    distance = scroll = cooldown = 0;
    nextSpawn = 0.8;
  }

  @override
  void tap(Offset p) {
    if (!finished) {
      lane = ((p.dx - 14) / 24).floor().clamp(0, 2).toInt();
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label == '←') {
      lane = math.max(0, lane - 1);
    }
    if (label == '→') {
      lane = math.min(2, lane + 1);
    }
  }

  @override
  void drag(Offset from, Offset to) {
    if ((to.dx - from.dx).abs() > 5) {
      command(to.dx > from.dx ? '→' : '←');
    } else {
      tap(to);
    }
  }

  void _spawn() {
    final first = (spawnIndex * 7 + spawnIndex ~/ 3) % 3;
    final kind = spawnIndex % colors.length;
    traffic.add(HighwayCar(first, -10, kind));
    // Every wave leaves a free lane. Relative speeds are shared so waves
    // cannot merge into an unavoidable wall.
    if (stage >= 2 && spawnIndex % 3 == 2) {
      traffic.add(HighwayCar((first + 1) % 3, -10, (kind + 1) % colors.length));
    }
    spawnIndex++;
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    var rest = seconds.clamp(0.0, 0.25).toDouble();
    while (rest > 0 && !finished) {
      final dt = math.min(rest, 1 / 100);
      rest -= dt;
      final v = speed;
      distance += v * dt;
      scroll = (scroll + v * dt) % 20;
      stage = 1 + distance.floor() ~/ 240;
      cooldown = math.max(0.0, cooldown - dt);
      x += (laneX[lane] - x).clamp(-dt * 95, dt * 95).toDouble();
      nextSpawn -= v * dt;
      if (nextSpawn <= 0) {
        _spawn();
        nextSpawn = math.max(37.0, 52 - stage * 1.2);
      }
      for (var i = traffic.length - 1; i >= 0; i--) {
        final car = traffic[i];
        car.y += v * dt;
        if ((car.y - 82).abs() < 10 && (laneX[car.lane] - x).abs() < 8) {
          traffic.removeAt(i);
          if (cooldown == 0) {
            lives--;
            cooldown = 1.0;
            if (lives == 0) {
              finished = true;
              break;
            }
          }
        } else if (car.y > 110) {
          traffic.removeAt(i);
          passed++;
        }
      }
      score = distance.floor() + passed * 20;
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 0, 100, 100),
      const Color(0xFF162B34),
    );
    PixelArt.rect(
      c,
      const Rect.fromLTWH(10, 0, 80, 100),
      const Color(0xFF333D4B),
    );
    for (var i = -1; i < 7; i++) {
      final y = i * 20 + scroll;
      for (final x in [38.0, 62.0]) {
        PixelArt.rect(c, Rect.fromLTWH(x - 0.45, y, 0.9, 9), Colors.white70);
      }
      for (final x in [10.0, 88.0]) {
        PixelArt.rect(c, Rect.fromLTWH(x, y, 2, 10), const Color(0xFFFFCB59));
        PixelArt.rect(
          c,
          Rect.fromLTWH(x, y + 10, 2, 10),
          const Color(0xFF1E2733),
        );
      }
      for (final x in [2.0, 94.0]) {
        PixelArt.tile(c, Rect.fromLTWH(x, y, 4, 8), const Color(0xFF326A54));
      }
    }
    for (final car in traffic) {
      paintRacingCar(
        c,
        colors[car.kind],
        Rect.fromCenter(
          center: Offset(laneX[car.lane], car.y),
          width: 9,
          height: 16,
        ),
      );
    }
    if (cooldown == 0 || (cooldown * 12).floor().isEven) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, 82), width: 12, height: 18),
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55,
      );
      paintRacingCar(
        c,
        'blue',
        Rect.fromCenter(center: Offset(x, 82), width: 9, height: 16),
      );
    }
    for (var i = 0; i < 3; i++) {
      PixelArt.tile(
        c,
        Rect.fromLTWH(3 + i * 5.0, 2, 4, 3),
        i < lives ? accent : const Color(0xFF434B58),
      );
    }
  }

  @override
  String save() => jsonEncode({
    't': traffic.map((v) => [v.lane, v.y, v.kind]).toList(),
    'l': lane,
    'hp': lives,
    'p': passed,
    'i': spawnIndex,
    'x': x,
    'd': distance,
    's': scroll,
    'c': cooldown,
    'n': nextSpawn,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      final t = (j['t'] as List).map((v) {
        final l = v as List;
        return HighwayCar(l[0] as int, (l[1] as num).toDouble(), l[2] as int);
      }).toList();
      double n(String k) => (j[k] as num).toDouble();
      final l = j['l'] as int,
          hp = j['hp'] as int,
          p = j['p'] as int,
          i = j['i'] as int;
      final xx = n('x'), d = n('d'), s = n('s'), c = n('c'), ns = n('n');
      if (t.length > 14 ||
          t.any(
            (v) =>
                v.lane < 0 ||
                v.lane > 2 ||
                v.kind < 0 ||
                v.kind >= colors.length ||
                !v.y.isFinite ||
                v.y < -10 ||
                v.y > 110,
          ) ||
          [xx, d, s, c, ns].any((v) => !v.isFinite) ||
          l < 0 ||
          l > 2 ||
          hp < 0 ||
          hp > 3 ||
          p < 0 ||
          i < 0 ||
          xx < 26 ||
          xx > 74 ||
          d < 0 ||
          s < 0 ||
          s >= 20 ||
          c < 0 ||
          c > 1 ||
          ns < 0 ||
          ns > 52) {
        return false;
      }
      traffic
        ..clear()
        ..addAll(t);
      lane = l;
      lives = hp;
      passed = p;
      spawnIndex = i;
      x = xx;
      distance = d;
      scroll = s;
      cooldown = c;
      nextSpawn = ns;
      score = d.floor() + p * 20;
      stage = 1 + d.floor() ~/ 240;
      finished = hp == 0;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
