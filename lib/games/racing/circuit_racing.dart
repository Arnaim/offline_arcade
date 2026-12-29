import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/racing_sprites.dart';

class CircuitRacingEngine extends ArcadeEngine {
  @override
  String get id => 'circuit_racing';
  @override
  String get title => 'Circuit Racing';
  @override
  String get instruction =>
      'Auto-drive three laps. Hold left/right to change racing line, boost to pass, and brake to avoid rivals.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFFFCB59);
  @override
  bool get realtime => true;
  static const laps = 3;
  static const colors = ['red', 'yellow', 'green'];
  static const speeds = [0.054, 0.057, 0.052];
  final rivals = [0.12, 0.08, 0.04];
  final rivalLanes = [-0.52, 0.52, 0.15];
  double progress = 0,
      lane = 0,
      elapsed = 0,
      speed = 0.036,
      boost = 1,
      burst = 0,
      hit = 0;
  final held = <String>{};
  int crashes = 0;
  int get rank => 1 + rivals.where((p) => p >= laps || p > progress).length;
  @override
  List<String> get controls => ['Left', 'Boost', 'Brake', 'Right'];
  @override
  List<String> get holdControls => controls;
  @override
  String get status => finished
      ? 'Race complete'
      : 'Lap $stage / $laps · P$rank / 4 · ${(speed * 2400).round()} km/h';
  @override
  List<(String, String)> get resultStats => [
    ('Position', '$rank/4'),
    ('Time', '${elapsed.toStringAsFixed(1)}s'),
    ('Contacts', '$crashes'),
  ];
  @override
  void reset() {
    score = crashes = 0;
    stage = 1;
    finished = won = false;
    progress = lane = elapsed = burst = hit = 0;
    speed = 0.036;
    boost = 1;
    rivals.setAll(0, [0.12, 0.08, 0.04]);
    rivalLanes.setAll(0, [-0.52, 0.52, 0.15]);
    held.clear();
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
      lane = (lane - 0.22).clamp(-1.2, 1.2).toDouble();
    }
    if (label == 'Right') {
      lane = (lane + 0.22).clamp(-1.2, 1.2).toDouble();
    }
    if (label == 'Boost' && boost > 0.04) {
      burst = 0.75;
    }
    if (label == 'Brake') {
      speed = math.max(0.018, speed - 0.02);
    }
  }

  @override
  void drag(Offset from, Offset to) {
    if (!finished) {
      lane = (lane + (to.dx - from.dx) / 25).clamp(-1.2, 1.2).toDouble();
    }
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    var rest = seconds.clamp(0.0, 0.25).toDouble();
    while (rest > 0 && !finished) {
      final dt = math.min(rest, 1 / 90);
      rest -= dt;
      elapsed += dt;
      hit = math.max(0.0, hit - dt);
      burst = math.max(0.0, burst - dt);
      final steer =
          (held.contains('Right') ? 1 : 0) - (held.contains('Left') ? 1 : 0);
      final useBoost =
          (held.contains('Boost') || burst > 0) &&
          boost > 0.003 &&
          !held.contains('Brake');
      if (useBoost) {
        boost = math.max(0.0, boost - dt * 0.19);
      } else {
        boost = math.min(1.0, boost + dt * 0.10);
      }
      lane = (lane + steer * dt * 1.5).clamp(-1.2, 1.2).toDouble();
      final off = lane.abs() > 0.88;
      final ideal = held.contains('Brake')
          ? 0.022
          : off
          ? 0.032
          : useBoost
          ? 0.083
          : 0.061;
      speed += (ideal - speed) * math.min(1.0, dt * 2.7);
      for (var i = 0; i < rivals.length; i++) {
        if (rivals[i] < laps) {
          rivals[i] = math.min(laps.toDouble(), rivals[i] + speeds[i] * dt);
          rivalLanes[i] =
              [-0.52, 0.52, 0.15][i] +
              0.13 * math.sin(rivals[i] * math.pi * 4 + i);
        }
        final delta = ((rivals[i] - progress + 0.5) % 1) - 0.5;
        if (rivals[i] < laps &&
            hit == 0 &&
            delta.abs() < 0.023 &&
            (rivalLanes[i] - lane).abs() < 0.31) {
          speed *= 0.64;
          hit = 0.9;
          crashes++;
          lane = (lane + (lane >= rivalLanes[i] ? 0.20 : -0.20))
              .clamp(-1.2, 1.2)
              .toDouble();
        }
      }
      // Inside racing line saves a little distance; driving on grass penalizes speed.
      progress = math.min(
        laps.toDouble(),
        progress + speed * (1 - lane * 0.045) * dt,
      );
      stage = math.min(laps, progress.floor() + 1);
      score = (progress * 100).floor();
      if (progress >= laps || elapsed >= 120) {
        finished = true;
        won = progress >= laps && rank == 1;
        if (progress >= laps) {
          score += (5 - rank) * 125 + math.max(0, 120 - elapsed.round());
        }
        held.clear();
      }
    }
  }

  static Offset onTrack(double progress, double lane) {
    final t = progress * 2 * math.pi + math.pi / 2;
    return Offset(
      50 + (34 + lane * 8) * math.cos(t),
      50 + (31 + lane * 8) * math.sin(t),
    );
  }

  void _car(Canvas c, double p, double l, String color, {bool player = false}) {
    final pos = onTrack(p, l);
    final tangent = onTrack(p + 0.002, l) - pos;
    final rotation = math.atan2(tangent.dy, tangent.dx) + math.pi / 2;
    c.save();
    c.translate(pos.dx, pos.dy);
    c.rotate(rotation);
    if (player) {
      c.drawOval(
        const Rect.fromLTWH(-4, -5, 8, 10),
        Paint()
          ..color = accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55,
      );
    }
    paintRacingCar(c, color, const Rect.fromLTWH(-2.9, -4.8, 5.8, 9.6));
    c.restore();
  }

  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 0, 100, 100),
      const Color(0xFF17392E),
    );
    for (var y = 0; y < 100; y += 8) {
      for (var x = 0; x < 100; x += 8) {
        if ((x + y) % 16 == 0) {
          PixelArt.rect(
            c,
            Rect.fromLTWH(x.toDouble(), y.toDouble(), 8, 8),
            const Color(0xFF1C4133),
          );
        }
      }
    }
    const track = Rect.fromCenter(
      center: Offset(50, 50),
      width: 68,
      height: 62,
    );
    c.drawOval(
      track,
      Paint()
        ..color = const Color(0xFF141B26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22,
    );
    c.drawOval(
      track,
      Paint()
        ..color = const Color(0xFF424A58)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16,
    );
    for (var i = 0; i < 80; i++) {
      final p = i / 80;
      final col = i.isEven ? const Color(0xFFF6DAD6) : const Color(0xFFD84A5B);
      for (final lane in [-1.02, 1.02]) {
        final a = onTrack(p, lane), b = onTrack((i + 1) / 80, lane);
        c.drawLine(
          a,
          b,
          Paint()
            ..color = col
            ..strokeWidth = 1.25,
        );
      }
      if (i.isEven) {
        c.drawLine(
          onTrack(p, 0),
          onTrack((i + 0.55) / 80, 0),
          Paint()
            ..color = Colors.white54
            ..strokeWidth = 0.6,
        );
      }
    }
    for (var row = 0; row < 2; row++) {
      for (var col = 0; col < 8; col++) {
        PixelArt.rect(
          c,
          Rect.fromLTWH(48 + row * 1.0, 73 + col * 2.0, 1, 2),
          (row + col).isEven ? Colors.white : Colors.black,
        );
      }
    }
    PixelArt.label(
      c,
      'LAP $stage/$laps',
      const Offset(50, 41),
      size: 5,
      color: accent,
    );
    PixelArt.label(c, 'P$rank / 4', const Offset(50, 49), size: 6);
    PixelArt.rect(
      c,
      const Rect.fromLTWH(34, 57, 32, 4),
      const Color(0xFF101925),
    );
    PixelArt.rect(c, Rect.fromLTWH(34, 57, 32 * boost, 4), accent);
    PixelArt.label(c, 'BOOST', const Offset(50, 64), size: 3, color: accent);
    for (var i = 0; i < rivals.length; i++) {
      _car(c, rivals[i], rivalLanes[i], colors[i]);
    }
    if (hit == 0 || ((elapsed * 12).floor().isEven)) {
      _car(c, progress, lane, 'blue', player: true);
    }
  }

  @override
  String save() => jsonEncode({
    'p': progress,
    'l': lane,
    'e': elapsed,
    's': speed,
    'b': boost,
    'bt': burst,
    'h': hit,
    'r': rivals,
    'rl': rivalLanes,
    'c': crashes,
    'score': score,
    'done': finished,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      double n(String k) => (j[k] as num).toDouble();
      final p = n('p'),
          l = n('l'),
          e = n('e'),
          s = n('s'),
          b = n('b'),
          bt = n('bt'),
          h = n('h');
      final r = (j['r'] as List).map((v) => (v as num).toDouble()).toList(),
          rl = (j['rl'] as List).map((v) => (v as num).toDouble()).toList();
      final c = j['c'] as int, sc = j['score'] as int, d = j['done'] as bool;
      if ([p, l, e, s, b, bt, h, ...r, ...rl].any((v) => !v.isFinite) ||
          p < 0 ||
          p > laps ||
          l.abs() > 1.2 ||
          e < 0 ||
          e > 121 ||
          s < 0 ||
          s > 0.1 ||
          b < 0 ||
          b > 1 ||
          bt < 0 ||
          bt > 0.75 ||
          h < 0 ||
          h > 0.9 ||
          r.length != 3 ||
          rl.length != 3 ||
          r.any((v) => v < 0 || v > laps) ||
          rl.any((v) => v.abs() > 1) ||
          c < 0 ||
          sc < 0 ||
          sc > 1000) {
        return false;
      }
      progress = p;
      lane = l;
      elapsed = e;
      speed = s;
      boost = b;
      burst = bt;
      hit = h;
      rivals.setAll(0, r);
      rivalLanes.setAll(0, rl);
      crashes = c;
      score = sc;
      finished = d;
      won = d && p >= laps && rank == 1;
      stage = math.min(laps, p.floor() + 1);
      held.clear();
      return true;
    } catch (_) {
      return false;
    }
  }
}
