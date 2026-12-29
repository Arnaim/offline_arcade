import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/sports_sprites.dart';

class GolfHole {
  const GolfHole(this.tee, this.cup, this.walls, this.sand, this.par);
  final Offset tee, cup;
  final List<Rect> walls, sand;
  final int par;
}

class MiniGolfEngine extends ArcadeEngine {
  static const holes = [
    GolfHole(Offset(50, 86), Offset(50, 14), [], [], 2),
    GolfHole(
      Offset(22, 84),
      Offset(78, 16),
      [Rect.fromLTWH(9, 46, 60, 5)],
      [Rect.fromLTWH(72, 42, 16, 18)],
      3,
    ),
    GolfHole(
      Offset(80, 84),
      Offset(20, 16),
      [Rect.fromLTWH(32, 65, 60, 5), Rect.fromLTWH(8, 35, 60, 5)],
      [],
      4,
    ),
    GolfHole(
      Offset(50, 84),
      Offset(50, 16),
      [Rect.fromLTWH(35, 41, 30, 19)],
      [Rect.fromLTWH(12, 20, 19, 45), Rect.fromLTWH(69, 20, 19, 45)],
      3,
    ),
    GolfHole(
      Offset(18, 84),
      Offset(82, 16),
      [Rect.fromLTWH(8, 62, 63, 4), Rect.fromLTWH(29, 35, 63, 4)],
      [Rect.fromLTWH(18, 43, 18, 12)],
      4,
    ),
  ];
  @override
  String get id => 'mini_golf';
  @override
  String get title => 'Mini Golf';
  @override
  String get instruction =>
      'Tap a target then Putt, or swipe in the shot direction. Avoid sand and bounce off walls.';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFF86EFAC);
  @override
  bool get realtime => true;
  GolfHole get hole => holes[stage - 1];
  Offset ball = holes.first.tee, velocity = Offset.zero, aim = holes.first.cup;
  int strokes = 0, totalStrokes = 0, sunk = 0;
  bool get moving => velocity.distance > 0;
  @override
  String get status => finished
      ? 'Course complete'
      : 'Hole $stage / 5 · Par ${hole.par} · Stroke $strokes / 9';
  @override
  List<String> get controls => ['Putt'];
  @override
  List<(String, String)> get resultStats => [
    ('Holes sunk', '$sunk/5'),
    ('Total strokes', '$totalStrokes'),
  ];
  @override
  void reset() {
    score = 0;
    stage = 1;
    strokes = totalStrokes = sunk = 0;
    finished = won = false;
    ball = hole.tee;
    aim = hole.cup;
    velocity = Offset.zero;
  }

  @override
  void tap(Offset p) {
    if (!finished && !moving) {
      aim = Offset(
        p.dx.clamp(7.0, 93.0).toDouble(),
        p.dy.clamp(7.0, 93.0).toDouble(),
      );
    }
  }

  @override
  void command(String label) {
    if (label == 'Putt') {
      final d = aim - ball;
      _putt(d, math.sqrt(48 * d.distance + 100).clamp(9.0, 95.0).toDouble());
    }
  }

  @override
  void drag(Offset from, Offset to) {
    final d = to - from;
    _putt(d, (d.distance * 2.2).clamp(9.0, 95.0).toDouble());
  }

  void _putt(Offset d, double speed) {
    if (finished || moving || d.distance < 1) {
      return;
    }
    velocity = d / d.distance * speed;
    strokes++;
    totalStrokes++;
  }

  void _next(bool success) {
    if (success) {
      sunk++;
      score += math.max(10, 100 + (hole.par - strokes) * 15);
    }
    if (stage == holes.length) {
      finished = true;
      won = sunk >= 4;
      velocity = Offset.zero;
      return;
    }
    stage++;
    strokes = 0;
    velocity = Offset.zero;
    ball = hole.tee;
    aim = hole.cup;
  }

  @override
  void tick(double seconds) {
    if (finished || !moving) {
      return;
    }
    var remain = seconds.clamp(0.0, 0.2).toDouble();
    while (remain > 0 && moving && !finished) {
      final dt = math.min(remain, 1 / 120);
      remain -= dt;
      var nx = ball.dx + velocity.dx * dt, ny = ball.dy + velocity.dy * dt;
      var vx = velocity.dx, vy = velocity.dy;
      if (nx < 8 || nx > 92) {
        vx = -vx * 0.78;
        nx = nx.clamp(8.0, 92.0).toDouble();
      }
      if (ny < 8 || ny > 92) {
        vy = -vy * 0.78;
        ny = ny.clamp(8.0, 92.0).toDouble();
      }
      for (final wall in hole.walls) {
        final w = wall.inflate(2);
        if (w.contains(Offset(nx, ball.dy))) {
          vx = -vx * 0.78;
          nx = ball.dx;
        }
        if (w.contains(Offset(nx, ny))) {
          vy = -vy * 0.78;
          ny = ball.dy;
        }
      }
      ball = Offset(nx, ny);
      final speed = Offset(vx, vy).distance;
      if ((ball - hole.cup).distance < 3.1 && speed < 46) {
        ball = hole.cup;
        _next(true);
        return;
      }
      final friction = hole.sand.any((r) => r.contains(ball)) ? 65.0 : 24.0;
      final newSpeed = math.max(0.0, speed - friction * dt);
      velocity = newSpeed < 0.8
          ? Offset.zero
          : Offset(vx, vy) / speed * newSpeed;
      if (!moving && strokes >= 9) {
        _next(false);
        return;
      }
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    PixelArt.rect(
      c,
      const Rect.fromLTWH(5, 5, 90, 90),
      const Color(0xFF786044),
    );
    for (var i = 0; i < 10; i++) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(7, 7 + i * 8.6, 86, 8.6),
        i.isEven ? const Color(0xFF39865A) : const Color(0xFF328051),
      );
    }
    for (final sand in hole.sand) {
      c.drawRRect(
        RRect.fromRectAndRadius(sand, const Radius.circular(4)),
        Paint()..color = const Color(0xFFD1B77B),
      );
      for (var i = 0; i < 12; i++) {
        final p = Offset(
          sand.left + 2 + i * 7 % (sand.width - 4),
          sand.top + 2 + i * 11 % (sand.height - 4),
        );
        c.drawCircle(p, 0.5, Paint()..color = const Color(0xFF9E8456));
      }
    }
    for (final wall in hole.walls) {
      PixelArt.tile(c, wall, const Color(0xFFA78966));
    }
    c.drawCircle(hole.cup, 3.2, Paint()..color = const Color(0xFF132626));
    c.drawCircle(
      hole.cup,
      3.2,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.45,
    );
    c.drawLine(
      hole.cup,
      hole.cup - const Offset(0, 10),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 0.6,
    );
    final flag = Path()
      ..moveTo(hole.cup.dx, hole.cup.dy - 10)
      ..relativeLineTo(7, 2)
      ..relativeLineTo(-7, 3)
      ..close();
    c.drawPath(flag, Paint()..color = Colors.redAccent);
    if (!moving && !finished) {
      final d = aim - ball;
      for (var i = 1; i <= 8; i++) {
        c.drawCircle(ball + d * (i / 9), 0.55, Paint()..color = Colors.white70);
      }
      c.drawCircle(
        aim,
        2,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    }
    c.drawOval(
      Rect.fromCenter(center: ball + const Offset(0.7, 1), width: 5, height: 3),
      Paint()..color = const Color(0x55000000),
    );
    paintSportsSprite(
      c,
      'golf',
      Rect.fromCenter(center: ball, width: 4.6, height: 4.6),
      Colors.white,
    );
    PixelArt.label(
      c,
      'HOLE $stage  •  PAR ${hole.par}',
      const Offset(50, 2.5),
      size: 3,
    );
    PixelArt.label(
      c,
      moving ? 'ROLLING' : 'AIM & PUTT',
      const Offset(50, 97.5),
      size: 3,
      color: accent,
    );
  }

  @override
  String save() => jsonEncode({
    's': stage,
    'b': [ball.dx, ball.dy],
    'v': [velocity.dx, velocity.dy],
    'a': [aim.dx, aim.dy],
    'n': strokes,
    't': totalStrokes,
    'h': sunk,
    'p': score,
    'done': finished,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      Offset vec(String key) {
        final l = j[key] as List;
        return Offset((l[0] as num).toDouble(), (l[1] as num).toDouble());
      }

      final s = j['s'] as int,
          b = vec('b'),
          v = vec('v'),
          a = vec('a'),
          n = j['n'] as int,
          t = j['t'] as int,
          h = j['h'] as int,
          p = j['p'] as int,
          done = j['done'] as bool;
      if (s < 1 ||
          s > 5 ||
          n < 0 ||
          n > 9 ||
          t < n ||
          t > 45 ||
          h < 0 ||
          h > 5 ||
          p < 0 ||
          p > 800 ||
          [b, v, a].any((o) => !o.isFinite) ||
          b.dx < 7 ||
          b.dx > 93 ||
          b.dy < 7 ||
          b.dy > 93 ||
          v.distance > 100) {
        return false;
      }
      stage = s;
      ball = b;
      velocity = v;
      aim = a;
      strokes = n;
      totalStrokes = t;
      sunk = h;
      score = p;
      finished = done;
      won = done && h >= 4;
      return true;
    } catch (_) {
      return false;
    }
  }
}
