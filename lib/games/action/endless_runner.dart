import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/action_sprites.dart';

class RunnerObstacle {
  RunnerObstacle(this.x, this.width, this.height);
  double x;
  final double width, height;
  Rect get rect => Rect.fromLTWH(x, 82 - height, width, height);
}

/// Single-tap runner with fair, speed-aware obstacle gaps.
class EndlessRunnerEngine extends ArcadeEngine {
  EndlessRunnerEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  final List<RunnerObstacle> obstacles = [];
  double bottom = 82, vy = 0, distance = 0, nextGap = 65;
  int jumps = 0;
  bool grounded = true;
  @override
  String get id => 'endless_runner';
  @override
  String get title => 'Endless Runner';
  @override
  String get instruction =>
      'Tap the playfield or Jump to leap over rocks. The run gets faster as your distance increases. Time your jumps and beat your record.';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFF86EFAC);
  @override
  bool get realtime => true;
  @override
  String get status => 'Distance ${distance.floor()}m • Speed ${speed.round()}';
  @override
  List<String> get controls => ['Jump'];
  @override
  List<(String, String)> get resultStats => [
    ('Distance', '${distance.floor()}m'),
    ('Jumps', '$jumps'),
  ];
  double get speed => math.min(54.0, 28.0 + distance / 95);
  Rect get player => Rect.fromLTWH(17, bottom - 10, 8, 10);
  @override
  void reset() {
    bottom = 82;
    vy = 0;
    distance = 0;
    nextGap = 65;
    jumps = 0;
    grounded = true;
    obstacles.clear();
    score = 0;
    stage = 1;
    finished = false;
    won = false;
  }

  void jump() {
    if (!finished && grounded) {
      vy = -76;
      grounded = false;
      jumps++;
    }
  }

  @override
  void tap(Offset p) => jump();
  @override
  void command(String label) {
    if (label == 'Jump') {
      jump();
    }
  }

  void _step(double dt) {
    if (!grounded) {
      vy += 160 * dt;
      bottom += vy * dt;
      if (bottom >= 82) {
        bottom = 82;
        vy = 0;
        grounded = true;
      }
    }
    final dx = speed * dt;
    distance += dx;
    nextGap -= dx;
    if (nextGap <= 0) {
      final width = 5 + random.nextDouble() * 4,
          height = 7 + random.nextDouble() * 7;
      obstacles.add(RunnerObstacle(103, width, height));
      nextGap = math.max(39.0, speed * .94) + random.nextDouble() * 16;
    }
    for (final o in obstacles) {
      o.x -= dx;
      if (player.deflate(.7).overlaps(o.rect.deflate(.3))) {
        finished = true;
        break;
      }
    }
    obstacles.removeWhere((o) => o.x + o.width < 0);
    score = distance.floor();
    stage = 1 + score ~/ 250;
  }

  @override
  void tick(double seconds) {
    if (finished || !seconds.isFinite || seconds <= 0) {
      return;
    }
    final steps = math.max(1, (seconds * 120).ceil());
    final dt = seconds / steps;
    for (var i = 0; i < steps && !finished; i++) {
      _step(dt);
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 0, 100, 82),
      const Color(0xFF23394B),
    );
    // Independent parallax silhouettes for a moving world.
    for (var i = -1; i < 6; i++) {
      final x = i * 25 - (distance * .12) % 25;
      PixelArt.rect(c, Rect.fromLTWH(x, 56, 19, 27), const Color(0xFF284D56));
    }
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 82, 100, 18),
      const Color(0xFF76543A),
    );
    for (var i = -1; i < 12; i++) {
      final x = i * 10 - distance % 10;
      PixelArt.rect(c, Rect.fromLTWH(x, 82, 9.6, 3.3), const Color(0xFF86EFAC));
    }
    for (final o in obstacles) {
      paintActionSprite(c, 'rock', o.rect, fallback: const Color(0xFFB9A177));
    }
    final frame = grounded && ((distance / 4).floor().isOdd)
        ? 'runner2'
        : 'runner1';
    paintActionSprite(c, frame, player.inflate(1), fallback: accent);
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'bottom': bottom,
    'vy': vy,
    'distance': distance,
    'gap': nextGap,
    'jumps': jumps,
    'grounded': grounded,
    'obstacles': [
      for (final o in obstacles) [o.x, o.width, o.height],
    ],
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      double n(String k) => (m[k] as num).toDouble();
      final b = n('bottom'), v = n('vy'), d = n('distance'), gap = n('gap');
      final j = m['jumps'] as int, g = m['grounded'] as bool;
      final obs = (m['obstacles'] as List).map((x) {
        final a = List<num>.from(x);
        if (a.length != 3 ||
            a.any((v) => !v.isFinite) ||
            a[0] < -10 ||
            a[0] > 110 ||
            a[1] < 4 ||
            a[1] > 12 ||
            a[2] < 5 ||
            a[2] > 18) {
          throw const FormatException();
        }
        return RunnerObstacle(
          a[0].toDouble(),
          a[1].toDouble(),
          a[2].toDouble(),
        );
      }).toList();
      if (m['v'] != 1 ||
          [b, v, d, gap].any((v) => !v.isFinite) ||
          b < 40 ||
          b > 82 ||
          v.abs() > 90 ||
          d < 0 ||
          gap < 0 ||
          gap > 100 ||
          j < 0 ||
          obs.length > 5 ||
          (g && (b != 82 || v != 0))) {
        return false;
      }
      bottom = b;
      vy = v;
      distance = d;
      nextGap = gap;
      jumps = j;
      grounded = g;
      obstacles
        ..clear()
        ..addAll(obs);
      score = d.floor();
      stage = 1 + score ~/ 250;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
