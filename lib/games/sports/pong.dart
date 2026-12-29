import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Portrait-first Pong. Drag/tap anywhere to position the bottom paddle;
/// the CPU has bounded movement speed and imperfect tracking.
class PongEngine extends ArcadeEngine {
  PongEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  int playerPoints = 0, cpuPoints = 0, difficulty = 1, rallies = 0;
  double playerX = 50, cpuX = 50;
  Offset ball = const Offset(50, 50), velocity = Offset.zero;
  bool serving = true;
  static const double radius = 1.8, paddleHalf = 12, paddleY = 91, cpuY = 9;
  @override
  String get id => 'pong';
  @override
  String get title => 'Pong';
  @override
  String get instruction =>
      'Move your bottom paddle by dragging or tapping the board. Bounce the ball past the CPU. First to seven points wins.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  bool get realtime => true;
  @override
  String get status =>
      'YOU $playerPoints : $cpuPoints CPU${serving ? ' • Serve' : ''}';
  @override
  List<String> get controls => [
    if (serving) 'Serve',
    if (playerPoints + cpuPoints == 0 && rallies == 0 && serving)
      'CPU: ${['Easy', 'Normal', 'Hard'][difficulty]}',
  ];
  @override
  List<(String, String)> get resultStats => [
    ('You', '$playerPoints'),
    ('CPU', '$cpuPoints'),
    ('Rallies', '$rallies'),
  ];
  @override
  void reset() {
    playerPoints = 0;
    cpuPoints = 0;
    rallies = 0;
    playerX = 50;
    cpuX = 50;
    ball = const Offset(50, 50);
    velocity = Offset.zero;
    serving = true;
    finished = false;
    won = false;
    score = 0;
    stage = difficulty + 1;
  }

  void serve() {
    if (!serving || finished) {
      return;
    }
    serving = false;
    final x = (random.nextDouble() * .65 + .2) * (random.nextBool() ? 1 : -1);
    final dir = Offset(x, -1);
    velocity = dir / dir.distance * (35 + difficulty * 5);
  }

  @override
  void command(String label) {
    if (label == 'Serve') {
      serve();
    } else if (label.startsWith('CPU:') &&
        playerPoints + cpuPoints == 0 &&
        rallies == 0 &&
        serving) {
      difficulty = (difficulty + 1) % 3;
      stage = difficulty + 1;
    }
  }

  @override
  void pointer(Offset p) {
    playerX = p.dx.clamp(paddleHalf, 100 - paddleHalf).toDouble();
  }

  @override
  void beginDrag(Offset p) => pointer(p);
  @override
  void drag(Offset from, Offset to) => pointer(to);
  @override
  void tap(Offset p) {
    pointer(p);
    if (serving) {
      serve();
    }
  }

  void _point(bool player) {
    if (player) {
      playerPoints++;
    } else {
      cpuPoints++;
    }
    score = playerPoints * 100;
    ball = const Offset(50, 50);
    velocity = Offset.zero;
    serving = true;
    if (playerPoints >= 7 || cpuPoints >= 7) {
      finished = true;
      won = playerPoints >= 7;
      score += won ? 500 : 0;
    }
  }

  void _bounce(double paddle, bool towardsTop) {
    final offset = ((ball.dx - paddle) / paddleHalf).clamp(-1.0, 1.0);
    final angle = offset * 1.0;
    final speed = math.min(96.0, velocity.distance * 1.06 + 1);
    velocity = Offset(
      math.sin(angle) * speed,
      (towardsTop ? -1 : 1) * math.cos(angle) * speed,
    );
    rallies++;
  }

  void _step(double dt) {
    final target = velocity.dy < 0 ? ball.dx : 50.0;
    final maxMove = [32.0, 45.0, 60.0][difficulty] * dt;
    cpuX = (cpuX + (target - cpuX).clamp(-maxMove, maxMove))
        .clamp(paddleHalf, 100 - paddleHalf)
        .toDouble();
    final prev = ball;
    ball += velocity * dt;
    if (ball.dx < radius) {
      ball = Offset(radius, ball.dy);
      velocity = Offset(velocity.dx.abs(), velocity.dy);
    }
    if (ball.dx > 100 - radius) {
      ball = Offset(100 - radius, ball.dy);
      velocity = Offset(-velocity.dx.abs(), velocity.dy);
    }
    final bottom = paddleY - 2 - radius, top = cpuY + 2 + radius;
    if (velocity.dy > 0 &&
        prev.dy <= bottom &&
        ball.dy >= bottom &&
        (ball.dx - playerX).abs() <= paddleHalf + radius) {
      ball = Offset(ball.dx, bottom);
      _bounce(playerX, true);
    } else if (velocity.dy < 0 &&
        prev.dy >= top &&
        ball.dy <= top &&
        (ball.dx - cpuX).abs() <= paddleHalf + radius) {
      ball = Offset(ball.dx, top);
      _bounce(cpuX, false);
    }
    if (ball.dy < -radius) {
      _point(true);
    } else if (ball.dy > 100 + radius) {
      _point(false);
    }
  }

  @override
  void tick(double seconds) {
    if (serving || finished || seconds <= 0 || !seconds.isFinite) {
      return;
    }
    final steps = math.max(1, (seconds * 120).ceil());
    final dt = seconds / steps;
    for (var i = 0; i < steps && !serving && !finished; i++) {
      _step(dt);
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(1, 1, 98, 98),
      const Color(0xFF131B33),
    );
    for (var y = 0; y < 100; y += 8) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(49.5, y.toDouble(), 1, 4),
        const Color(0xFF526781),
      );
    }
    for (var x = 0; x < 100; x += 8) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(x.toDouble(), 49.5, 4, 1),
        const Color(0xFF526781),
      );
    }
    PixelArt.tile(
      c,
      Rect.fromCenter(
        center: Offset(cpuX, cpuY),
        width: paddleHalf * 2,
        height: 4,
      ),
      const Color(0xFFF472B6),
    );
    PixelArt.tile(
      c,
      Rect.fromCenter(
        center: Offset(playerX, paddleY),
        width: paddleHalf * 2,
        height: 4,
      ),
      accent,
    );
    PixelArt.orb(c, ball, radius, Colors.white);
    PixelArt.label(
      c,
      '$cpuPoints',
      const Offset(50, 23),
      size: 12,
      color: const Color(0xFFF472B6),
    );
    PixelArt.label(
      c,
      '$playerPoints',
      const Offset(50, 76),
      size: 12,
      color: accent,
    );
    if (serving) {
      PixelArt.label(
        c,
        'TAP TO SERVE',
        const Offset(50, 61),
        size: 5,
        color: Colors.white,
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'player': playerPoints,
    'cpu': cpuPoints,
    'paddle': playerX,
    'ai': cpuX,
    'ball': [ball.dx, ball.dy],
    'velocity': [velocity.dx, velocity.dy],
    'serving': serving,
    'difficulty': difficulty,
    'rallies': rallies,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final p = m['player'] as int,
          q = m['cpu'] as int,
          d = m['difficulty'] as int,
          r = m['rallies'] as int,
          s = m['serving'] as bool;
      final x = (m['paddle'] as num).toDouble(),
          y = (m['ai'] as num).toDouble();
      Offset vector(dynamic raw) {
        final v = List<num>.from(raw);
        if (v.length != 2 || v.any((n) => !n.isFinite)) {
          throw const FormatException();
        }
        return Offset(v[0].toDouble(), v[1].toDouble());
      }

      final b = vector(m['ball']), v = vector(m['velocity']);
      if (m['v'] != 1 ||
          p < 0 ||
          p >= 7 ||
          q < 0 ||
          q >= 7 ||
          d < 0 ||
          d > 2 ||
          r < 0 ||
          !x.isFinite ||
          !y.isFinite ||
          x < paddleHalf ||
          x > 100 - paddleHalf ||
          y < paddleHalf ||
          y > 100 - paddleHalf ||
          b.dx < radius ||
          b.dx > 100 - radius ||
          b.dy < -radius ||
          b.dy > 100 + radius ||
          v.distance > 96.1 ||
          (!s && v.distance < 10)) {
        return false;
      }
      playerPoints = p;
      cpuPoints = q;
      difficulty = d;
      rallies = r;
      serving = s;
      playerX = x;
      cpuX = y;
      ball = b;
      velocity = v;
      score = p * 100;
      stage = d + 1;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
