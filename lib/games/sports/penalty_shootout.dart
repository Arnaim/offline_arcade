import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/sports_sprites.dart';

class PenaltyShootoutEngine extends ArcadeEngine {
  static const goal = Rect.fromLTWH(12, 12, 76, 35);
  static const spot = Offset(50, 82);
  @override
  String get id => 'penalty_shootout';
  @override
  String get title => 'Penalty Shootout';
  @override
  String get instruction =>
      'Tap a spot in the goal then Kick. Time your shot past the moving CPU keeper. Ten attempts.';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  bool get realtime => true;
  Offset aim = const Offset(70, 27), target = const Offset(70, 27);
  double phase = 0, flight = 0, keeperX = 50, feedback = 0;
  int attempts = 0;
  String last = 'Ready';
  final results = <bool>[];
  @override
  List<String> get controls => ['Aim left', 'Kick', 'Aim right'];
  @override
  List<(String, String)> get resultStats => [
    ('Goals', '$score/10'),
    ('Saved', '${attempts - score}'),
  ];
  @override
  String get status =>
      finished ? 'Shootout complete' : 'Shot ${attempts + 1}/10 · $last';
  @override
  void reset() {
    score = attempts = 0;
    stage = 1;
    finished = won = false;
    phase = flight = feedback = 0;
    keeperX = 50;
    aim = target = const Offset(70, 27);
    last = 'Ready';
    results.clear();
  }

  @override
  void tap(Offset p) {
    if (!finished && flight == 0 && feedback == 0) {
      aim = Offset(
        p.dx.clamp(16.0, 84.0).toDouble(),
        p.dy.clamp(15.0, 44.0).toDouble(),
      );
    }
  }

  @override
  void drag(Offset from, Offset to) {
    tap(to);
  }

  @override
  void command(String label) {
    if (finished || flight > 0 || feedback > 0) {
      return;
    }
    if (label == 'Kick') {
      target = aim;
      flight = 0.001;
    } else if (label == 'Aim left') {
      tap(aim - const Offset(7, 0));
    } else if (label == 'Aim right') {
      tap(aim + const Offset(7, 0));
    }
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    if (feedback > 0) {
      feedback = math.max(0.0, feedback - seconds);
      return;
    }
    phase = (phase + seconds * (1 + attempts * 0.035)) % 100;
    final patrol = 50 + 29 * math.sin(phase * 2.1);
    final desired = flight > 0.38 ? target.dx : patrol;
    final rate = flight > 0.38 ? 41 + attempts * 2.0 : 50.0;
    keeperX += (desired - keeperX)
        .clamp(-rate * seconds, rate * seconds)
        .toDouble();
    if (flight == 0) {
      return;
    }
    flight += seconds * 1.9;
    if (flight < 1) {
      return;
    }
    flight = 0;
    final saved = (target.dx - keeperX).abs() < (target.dy < 22 ? 7.0 : 11.0);
    final scored = !saved;
    results.add(scored);
    attempts++;
    if (scored) {
      score++;
    }
    last = scored ? 'GOAL!' : 'SAVED';
    stage = math.min(10, attempts + 1);
    if (attempts == 10) {
      finished = true;
      won = score >= 6;
    } else {
      feedback = 0.7;
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    for (var i = 0; i < 10; i++) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(4, 5 + i * 9.0, 92, 9),
        i.isEven ? const Color(0xFF2D8250) : const Color(0xFF28784A),
      );
    }
    PixelArt.rect(c, goal, const Color(0xFF183F35));
    final net = Paint()
      ..color = Colors.white30
      ..strokeWidth = 0.45;
    for (var x = 12.0; x <= 88; x += 5.0) {
      c.drawLine(Offset(x, 12), Offset(x, 47), net);
    }
    for (var y = 12.0; y <= 47; y += 5.0) {
      c.drawLine(Offset(12, y), Offset(88, y), net);
    }
    c.drawRect(
      goal,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );
    c.drawRect(
      const Rect.fromLTWH(8, 47, 84, 29),
      Paint()
        ..color = Colors.white54
        ..strokeWidth = 0.65
        ..style = PaintingStyle.stroke,
    );
    c.drawCircle(spot, 0.9, Paint()..color = Colors.white);
    c.drawOval(
      Rect.fromCenter(center: Offset(keeperX, 39), width: 18, height: 4),
      Paint()..color = const Color(0x66000000),
    );
    PixelArt.rect(
      c,
      Rect.fromCenter(center: Offset(keeperX, 31), width: 12, height: 13),
      const Color(0xFFF3AB42),
    );
    PixelArt.rect(
      c,
      Rect.fromCenter(center: Offset(keeperX, 31), width: 21, height: 4),
      const Color(0xFFF3AB42),
    );
    for (final x in [-10.5, 10.5]) {
      PixelArt.rect(
        c,
        Rect.fromCenter(center: Offset(keeperX + x, 31), width: 3, height: 4),
        Colors.white,
      );
    }
    PixelArt.orb(c, Offset(keeperX, 22), 3, const Color(0xFFE6C1A0));
    for (final x in [-3.0, 3.0]) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(keeperX + x - 1.5, 37, 3, 6),
        const Color(0xFF1C2635),
      );
    }
    if (!finished && flight == 0 && feedback == 0) {
      c.drawCircle(
        aim,
        3,
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
      c.drawLine(
        aim - const Offset(4, 0),
        aim + const Offset(4, 0),
        Paint()
          ..color = accent
          ..strokeWidth = 0.6,
      );
      c.drawLine(
        aim - const Offset(0, 4),
        aim + const Offset(0, 4),
        Paint()
          ..color = accent
          ..strokeWidth = 0.6,
      );
    }
    final ball = flight > 0
        ? Offset.lerp(spot, target, flight.clamp(0.0, 1.0).toDouble())!
        : feedback > 0 || finished
        ? target
        : spot;
    final size = flight > 0
        ? 7 - flight * 3
        : feedback > 0 || finished
        ? 4.0
        : 7.0;
    paintSportsSprite(
      c,
      'soccer',
      Rect.fromCenter(center: ball, width: size, height: size),
      Colors.white,
    );
    for (var i = 0; i < 10; i++) {
      final x = 9.5 + i * 9;
      c.drawCircle(
        Offset(x, 97),
        2.3,
        Paint()
          ..color = i >= results.length
              ? Colors.white24
              : results[i]
              ? Colors.greenAccent
              : Colors.redAccent,
      );
      if (i < results.length) {
        PixelArt.label(
          c,
          results[i] ? '+' : '×',
          Offset(x, 97),
          size: 3,
          color: const Color(0xFF102D29),
        );
      }
    }
    if (feedback > 0 || finished) {
      PixelArt.label(
        c,
        last,
        const Offset(50, 62),
        size: 7,
        color: last == 'GOAL!' ? Colors.greenAccent : Colors.redAccent,
      );
    }
  }

  @override
  String save() => jsonEncode({
    'a': [aim.dx, aim.dy],
    't': [target.dx, target.dy],
    'p': phase,
    'f': flight,
    'k': keeperX,
    'fb': feedback,
    'r': results,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      Offset vec(String k) {
        final v = j[k] as List;
        return Offset((v[0] as num).toDouble(), (v[1] as num).toDouble());
      }

      final a = vec('a'), t = vec('t');
      final p = (j['p'] as num).toDouble(),
          f = (j['f'] as num).toDouble(),
          k = (j['k'] as num).toDouble(),
          fb = (j['fb'] as num).toDouble();
      final r = List<bool>.from(j['r'] as List);
      if (!a.isFinite ||
          !t.isFinite ||
          !goal.contains(a) ||
          !goal.contains(t) ||
          [p, f, k, fb].any((n) => !n.isFinite) ||
          f < 0 ||
          f >= 1 ||
          k < 12 ||
          k > 88 ||
          fb < 0 ||
          fb > 0.7 ||
          r.length > 10) {
        return false;
      }
      aim = a;
      target = t;
      phase = p;
      flight = f;
      keeperX = k;
      feedback = fb;
      results
        ..clear()
        ..addAll(r);
      attempts = r.length;
      score = r.where((v) => v).length;
      stage = math.min(10, attempts + 1);
      finished = attempts == 10;
      won = finished && score >= 6;
      last = r.isEmpty
          ? 'Ready'
          : r.last
          ? 'GOAL!'
          : 'SAVED';
      return true;
    } catch (_) {
      return false;
    }
  }
}
