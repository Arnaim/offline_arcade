import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class NeonTarget {
  NeonTarget(this.position, this.radius, this.life, this.gold);
  final Offset position;
  final double radius;
  double life;
  final bool gold;
}

/// Abstract neon carnival targets, no weapon simulation.
class TargetRangeEngine extends ArcadeEngine {
  @override
  String get id => 'target_range';
  @override
  String get title => 'Target Range';
  @override
  String get instruction =>
      'Tap the glowing targets before they vanish. Gold targets are worth more; misses break your combo.';
  @override
  String get environment => 'lab';
  @override
  Color get accent => const Color(0xFFFFCB59);
  @override
  bool get realtime => true;
  final targets = <NeonTarget>[];
  double elapsed = 0, next = 0.15;
  int spawned = 0, hits = 0, misses = 0, combo = 0, bestCombo = 0;
  double get remaining => math.max(0.0, 45 - elapsed);
  @override
  String get status => finished
      ? 'Session complete'
      : '${remaining.ceil()}s · Combo ×$combo · Wave $stage/3';
  @override
  List<(String, String)> get resultStats => [
    ('Hits', '$hits'),
    ('Misses', '$misses'),
    ('Best combo', '$bestCombo'),
  ];
  @override
  void reset() {
    targets.clear();
    elapsed = 0;
    next = 0.15;
    spawned = hits = misses = combo = bestCombo = score = 0;
    stage = 1;
    finished = won = false;
  }

  void _spawn() {
    final r = stage == 1
        ? 8.0
        : stage == 2
        ? 7.0
        : 6.2;
    final gold = spawned % 6 == 5;
    for (var n = 0; n < 20; n++) {
      final i = spawned * 11 + n * 7;
      final p = Offset(
        14 + (i * 17 % 73).toDouble(),
        17 + (i * 29 % 69).toDouble(),
      );
      if (targets.every((t) => (t.position - p).distance > t.radius + r + 4)) {
        targets.add(
          NeonTarget(
            p,
            r,
            stage == 1
                ? 1.8
                : stage == 2
                ? 1.5
                : 1.2,
            gold,
          ),
        );
        break;
      }
    }
    spawned++;
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    final dt = seconds.clamp(0.0, 0.25).toDouble();
    elapsed = math.min(45.0, elapsed + dt);
    stage = math.min(3, elapsed.floor() ~/ 15 + 1);
    for (var i = targets.length - 1; i >= 0; i--) {
      targets[i].life -= dt;
      if (targets[i].life <= 0) {
        targets.removeAt(i);
        misses++;
        combo = 0;
      }
    }
    next -= dt;
    if (next <= 0 && targets.length < 4) {
      _spawn();
      next = stage == 1
          ? 0.85
          : stage == 2
          ? 0.67
          : 0.48;
    }
    if (elapsed >= 45) {
      finished = true;
      won = score >= 1000;
      targets.clear();
    }
  }

  @override
  void tap(Offset p) {
    if (finished) {
      return;
    }
    final index = targets.indexWhere(
      (t) => (p - t.position).distance <= t.radius,
    );
    if (index < 0) {
      combo = 0;
      misses++;
      return;
    }
    final t = targets.removeAt(index);
    hits++;
    combo++;
    bestCombo = math.max(bestCombo, combo);
    score += (t.gold ? 50 : 25) + math.min(30, combo * 3);
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (final t in targets)
      BoardTarget(
        Rect.fromCircle(center: t.position, radius: t.radius),
        t.gold ? 'Gold target' : 'Neon target',
      ),
  ];
  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    for (var i = 0; i < 8; i++) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(0, 12 + i * 11.0, 100, 0.3),
        const Color(0xFF366071),
      );
    }
    PixelArt.rect(c, const Rect.fromLTWH(9, 4, 82, 3), const Color(0xFF182130));
    PixelArt.rect(c, Rect.fromLTWH(9, 4, 82 * remaining / 45, 3), accent);
    for (final t in targets) {
      final color = t.gold ? accent : const Color(0xFF67E8F9);
      c.drawCircle(
        t.position,
        t.radius + 1,
        Paint()..color = color.withValues(alpha: 0.24),
      );
      c.drawCircle(
        t.position,
        t.radius,
        Paint()..color = const Color(0xFF0B1723),
      );
      c.drawCircle(
        t.position,
        t.radius * 0.82,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      c.drawCircle(t.position, t.radius * 0.42, Paint()..color = color);
      c.drawCircle(t.position, t.radius * 0.15, Paint()..color = Colors.white);
      c.drawArc(
        Rect.fromCircle(center: t.position, radius: t.radius + 1),
        -math.pi / 2,
        2 * math.pi * (t.life / 1.8).clamp(0.0, 1.0),
        false,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 0.8
          ..style = PaintingStyle.stroke,
      );
      if (t.gold) {
        PixelArt.label(
          c,
          '2×',
          t.position + Offset(0, t.radius + 2.3),
          size: 3,
          color: accent,
        );
      }
    }
    PixelArt.label(
      c,
      'HIT $hits   •   MISS $misses',
      const Offset(50, 96),
      size: 4,
      color: accent,
    );
  }

  @override
  String save() => jsonEncode({
    'e': elapsed,
    'n': next,
    'sp': spawned,
    'h': hits,
    'm': misses,
    'c': combo,
    'b': bestCombo,
    's': score,
    't': targets
        .map((t) => [t.position.dx, t.position.dy, t.radius, t.life, t.gold])
        .toList(),
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      final t = (j['t'] as List).map((v) {
        final r = v as List;
        return NeonTarget(
          Offset((r[0] as num).toDouble(), (r[1] as num).toDouble()),
          (r[2] as num).toDouble(),
          (r[3] as num).toDouble(),
          r[4] as bool,
        );
      }).toList();
      final e = (j['e'] as num).toDouble(),
          n = (j['n'] as num).toDouble(),
          sp = j['sp'] as int,
          h = j['h'] as int,
          m = j['m'] as int,
          c = j['c'] as int,
          b = j['b'] as int,
          s = j['s'] as int;
      if (!e.isFinite ||
          !n.isFinite ||
          e < 0 ||
          e > 45 ||
          n < -1 ||
          n > 2 ||
          [sp, h, m, c, b, s].any((v) => v < 0) ||
          c > b ||
          h > sp ||
          t.length > 4 ||
          t.any(
            (v) =>
                !v.position.isFinite ||
                v.position.dx < 8 ||
                v.position.dx > 92 ||
                v.position.dy < 8 ||
                v.position.dy > 92 ||
                !v.radius.isFinite ||
                v.radius < 5 ||
                v.radius > 9 ||
                !v.life.isFinite ||
                v.life <= 0 ||
                v.life > 2,
          )) {
        return false;
      }
      elapsed = e;
      next = n;
      spawned = sp;
      hits = h;
      misses = m;
      combo = c;
      bestCombo = b;
      score = s;
      targets
        ..clear()
        ..addAll(t);
      stage = math.min(3, e.floor() ~/ 15 + 1);
      finished = e >= 45;
      won = finished && s >= 1000;
      return true;
    } catch (_) {
      return false;
    }
  }
}
