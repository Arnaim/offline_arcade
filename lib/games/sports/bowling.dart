import 'dart:convert';

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/sports_sprites.dart';

/// Ten-pin scoring including strike/spare bonuses and tenth-frame fills.
class BowlingEngine extends ArcadeEngine {
  @override
  String get id => 'bowling';
  @override
  String get title => 'Bowling';
  @override
  String get instruction =>
      'Tap the lane to aim. Roll when the power meter is green. Ten frames.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFFFB45E);
  @override
  bool get realtime => true;
  final frames = List.generate(10, (_) => <int>[]);
  final pins = List<bool>.filled(10, true);
  double aim = 50, meter = 0.8, phase = 0, flight = 0, rollPower = 0.8;
  int last = 0;
  static final pinPositions = [
    for (var row = 0; row < 4; row++)
      for (var col = 0; col <= row; col++)
        Offset(50 + (col - row / 2) * 8, 28 - row * 6.0),
  ];
  List<int> get rolls => frames.expand((f) => f).toList();
  @override
  String get status => finished
      ? 'Game complete'
      : flight > 0
      ? 'Rolling…'
      : 'Frame $stage / 10 · Last $last pins';
  @override
  List<String> get controls => ['Aim left', 'Roll', 'Aim right'];
  @override
  List<(String, String)> get resultStats => [
    ('Frames', '10'),
    ('Strikes', '${frames.where((f) => f.isNotEmpty && f.first == 10).length}'),
  ];
  @override
  void reset() {
    for (final f in frames) {
      f.clear();
    }
    pins.fillRange(0, 10, true);
    score = last = 0;
    stage = 1;
    finished = won = false;
    aim = 50;
    meter = 0.8;
    phase = flight = 0;
    rollPower = 0.8;
  }

  @override
  void tap(Offset p) {
    if (!finished && flight == 0) {
      aim = p.dx.clamp(21.0, 79.0).toDouble();
    }
  }

  @override
  void command(String label) {
    if (finished || flight > 0) {
      return;
    }
    if (label == 'Roll') {
      flight = 0.001;
      rollPower = meter;
    }
    if (label == 'Aim left') {
      aim = (aim - 4).clamp(21.0, 79.0).toDouble();
    }
    if (label == 'Aim right') {
      aim = (aim + 4).clamp(21.0, 79.0).toDouble();
    }
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    if (flight == 0) {
      phase = (phase + seconds * 1.3) % 2;
      meter = phase <= 1 ? phase : 2 - phase;
      return;
    }
    flight += seconds * (0.7 + rollPower * 1.1);
    if (flight < 1) {
      return;
    }
    flight = 0;
    final impact = aim + (rollPower - 0.8) * 9;
    final spread =
        4 + rollPower * 17 + (rollPower > 0.72 && rollPower < 0.91 ? 5 : 0);
    last = 0;
    for (var i = 0; i < pins.length; i++) {
      final p = pinPositions[i];
      if (pins[i] && (p.dx - impact).abs() <= spread - (28 - p.dy) * 0.12) {
        pins[i] = false;
        last++;
      }
    }
    recordRoll(last);
  }

  /// Accept the count of pins physically knocked down. Exposed for deterministic scoring tests.
  void recordRoll(int count) {
    if (finished || count < 0) {
      return;
    }
    final f = frames[stage - 1];
    final capacity =
        f.isEmpty ||
            (stage == 10 &&
                (f.length == 1 && f.first == 10 ||
                    f.length == 2 && (f[0] + f[1] == 10 || f[1] == 10)))
        ? 10
        : 10 - (stage == 10 && f.first == 10 ? f.last : f.first);
    if (count > capacity) {
      return;
    }
    f.add(count);
    last = count;
    if (stage < 10) {
      if (f.first == 10 || f.length == 2) {
        stage++;
        pins.fillRange(0, 10, true);
      }
    } else if (f.length == 2 && f.first != 10 && f[0] + f[1] < 10 ||
        f.length == 3) {
      finished = true;
    } else if (f.first == 10 && f.length == 1 ||
        f.length == 2 && (f[0] + f[1] == 10 || f[1] == 10)) {
      pins.fillRange(0, 10, true);
    }
    score = totalScore(frames);
    won = finished && score >= 120;
  }

  static int totalScore(List<List<int>> frames) {
    final all = frames.expand((f) => f).toList();
    var score = 0, offset = 0;
    for (var i = 0; i < frames.length; i++) {
      final f = frames[i];
      if (f.isEmpty) {
        break;
      }
      if (i == 9) {
        score += f.fold(0, (a, b) => a + b);
        break;
      }
      if (f.first == 10) {
        if (offset + 2 < all.length) {
          score += 10 + all[offset + 1] + all[offset + 2];
        } else {
          break;
        }
      } else if (f.length == 2 && f[0] + f[1] == 10) {
        if (offset + 2 < all.length) {
          score += 10 + all[offset + 2];
        } else {
          break;
        }
      } else if (f.length == 2) {
        score += f[0] + f[1];
      }
      offset += f.length;
    }
    return score;
  }

  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    PixelArt.rect(
      c,
      const Rect.fromLTWH(15, 4, 70, 83),
      const Color(0xFF634025),
    );
    for (var i = 0; i < 12; i++) {
      PixelArt.rect(
        c,
        Rect.fromLTWH(20 + i * 5.0, 5, 4.8, 81),
        i.isEven ? const Color(0xFFDCAD69) : const Color(0xFFCC9754),
      );
    }
    for (var i = 0; i < pins.length; i++) {
      final p = pinPositions[i];
      if (pins[i]) {
        c.drawOval(
          Rect.fromCenter(center: p + const Offset(1, 2), width: 6, height: 3),
          Paint()..color = const Color(0x55000000),
        );
        c.drawOval(
          Rect.fromCenter(center: p, width: 4.8, height: 6.3),
          Paint()..color = Colors.white,
        );
        PixelArt.rect(
          c,
          Rect.fromCenter(
            center: p - const Offset(0, 1),
            width: 3.6,
            height: 0.9,
          ),
          Colors.redAccent,
        );
      }
    }
    if (flight == 0) {
      c.drawLine(
        const Offset(50, 80),
        Offset(aim, 26),
        Paint()
          ..color = const Color(0xAAFFFFFF)
          ..strokeWidth = 0.6,
      );
      c.drawCircle(
        Offset(aim, 26),
        2,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6,
      );
    }
    final ball = Offset(50 + (aim - 50) * flight, 80 - 54 * flight);
    paintSportsSprite(
      c,
      'bowling',
      Rect.fromCenter(center: ball, width: 8, height: 8),
      accent,
    );
    PixelArt.rect(
      c,
      const Rect.fromLTWH(15, 91, 70, 4),
      const Color(0xFF342D40),
    );
    PixelArt.rect(
      c,
      const Rect.fromLTWH(65.4, 91, 13.3, 4),
      const Color(0xFF3ABF73),
    );
    PixelArt.rect(
      c,
      Rect.fromLTWH(15 + 70 * meter - 0.8, 90, 1.6, 6),
      Colors.white,
    );
    PixelArt.label(c, 'POWER', const Offset(50, 88.8), size: 2.7);
    for (var i = 0; i < 10; i++) {
      PixelArt.label(
        c,
        frames[i].isEmpty
            ? '·'
            : frames[i].map((n) => n == 10 ? 'X' : '$n').join(' '),
        Offset(5 + i * 10.0, 98),
        size: 2.4,
        color: i == stage - 1 ? accent : Colors.white,
      );
    }
  }

  @override
  String save() => jsonEncode({
    'f': frames,
    'p': pins,
    's': stage,
    'a': aim,
    'm': meter,
    'ph': phase,
    'fl': flight,
    'rp': rollPower,
    'last': last,
    'done': finished,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      final f = (j['f'] as List).map((r) => List<int>.from(r as List)).toList();
      final p = List<bool>.from(j['p'] as List);
      final s = j['s'] as int;
      final a = (j['a'] as num).toDouble(),
          m = (j['m'] as num).toDouble(),
          ph = (j['ph'] as num).toDouble(),
          fl = (j['fl'] as num).toDouble(),
          rp = (j['rp'] as num).toDouble();
      final l = j['last'] as int, done = j['done'] as bool;
      if (f.length != 10 ||
          p.length != 10 ||
          s < 1 ||
          s > 10 ||
          f.any((r) => r.length > 3 || r.any((n) => n < 0 || n > 10)) ||
          [a, m, ph, fl, rp].any((n) => !n.isFinite) ||
          a < 21 ||
          a > 79 ||
          m < 0 ||
          m > 1 ||
          ph < 0 ||
          ph > 2 ||
          fl < 0 ||
          fl >= 1 ||
          rp < 0 ||
          rp > 1 ||
          l < 0 ||
          l > 10) {
        return false;
      }
      for (var i = 0; i < 10; i++) {
        frames[i]
          ..clear()
          ..addAll(f[i]);
      }
      pins.setAll(0, p);
      stage = s;
      aim = a;
      meter = m;
      phase = ph;
      flight = fl;
      rollPower = rp;
      last = l;
      finished = done;
      score = totalScore(frames);
      won = done && score >= 120;
      return true;
    } catch (_) {
      return false;
    }
  }
}
