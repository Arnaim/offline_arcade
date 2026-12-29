import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Solo score attack: five visits of three darts, conventional board order and rings.
class DartsEngine extends ArcadeEngine {
  static const center = Offset(50, 46);
  static const sectors = [
    20,
    1,
    18,
    4,
    13,
    6,
    10,
    15,
    2,
    17,
    3,
    19,
    7,
    16,
    8,
    11,
    14,
    9,
    12,
    5,
  ];
  @override
  String get id => 'darts';
  @override
  String get title => 'Darts';
  @override
  String get instruction =>
      'Tap to aim, then Throw when the moving crosshair hits your chosen ring. Fifteen darts.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFF084C8);
  @override
  bool get realtime => true;
  Offset aim = center, landing = center;
  double phase = 0, flight = 0;
  int thrown = 0, last = 0;
  final marks = <Offset>[];
  Offset get cursor =>
      aim + Offset(math.sin(phase * 2.3) * 3.1, math.cos(phase * 3.1) * 3.5);
  @override
  List<String> get controls => ['Throw'];
  @override
  String get status => finished
      ? 'All 15 darts thrown'
      : 'Round $stage / 5 · Dart ${thrown % 3 + 1}/3 · Last $last';
  @override
  List<(String, String)> get resultStats => [
    ('Darts', '$thrown'),
    ('Average', (score / math.max(1, thrown)).toStringAsFixed(1)),
  ];
  @override
  void reset() {
    stage = 1;
    score = thrown = last = 0;
    finished = won = false;
    aim = landing = center;
    phase = flight = 0;
    marks.clear();
  }

  @override
  void tap(Offset p) {
    if (!finished && flight == 0) {
      aim = Offset(
        p.dx.clamp(4.0, 96.0).toDouble(),
        p.dy.clamp(3.0, 88.0).toDouble(),
      );
    }
  }

  @override
  void command(String label) {
    if (label == 'Throw' && !finished && flight == 0) {
      landing = cursor;
      flight = 0.001;
    }
  }

  @override
  void tick(double seconds) {
    if (finished) {
      return;
    }
    phase = (phase + seconds) % 100;
    if (flight == 0) {
      return;
    }
    flight += seconds * 3;
    if (flight < 1) {
      return;
    }
    flight = 0;
    last = pointsAt(landing);
    score += last;
    thrown++;
    marks.add(landing);
    if (thrown == 15) {
      finished = true;
      won = score >= 300;
    } else if (thrown % 3 == 0) {
      stage++;
      marks.clear();
    }
  }

  static int pointsAt(Offset p) {
    final d = p - center, r = d.distance;
    if (r > 36) {
      return 0;
    }
    if (r <= 2.2) {
      return 50;
    }
    if (r <= 4.6) {
      return 25;
    }
    final angle =
        (math.atan2(d.dx, -d.dy) + 2 * math.pi + math.pi / 20) % (2 * math.pi);
    final n = sectors[(angle / (math.pi / 10)).floor() % 20];
    return r >= 32.6
        ? n * 2
        : r >= 19.1 && r <= 22.8
        ? n * 3
        : n;
  }

  @override
  void paint(Canvas c) {
    PixelArt.backdrop(c, environment);
    c.drawCircle(center, 43, Paint()..color = const Color(0xFF16141F));
    final rect = Rect.fromCircle(center: center, radius: 36);
    for (var i = 0; i < 20; i++) {
      final start = -math.pi / 2 - math.pi / 20 + i * math.pi / 10;
      final ring = i.isEven ? const Color(0xFFCC4056) : const Color(0xFF2AB77A);
      final single = i.isEven
          ? const Color(0xFF24242D)
          : const Color(0xFFDECBA5);
      void segment(double radius, Color color) {
        c.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          start,
          math.pi / 10,
          true,
          Paint()..color = color,
        );
      }

      segment(36, ring);
      segment(32.6, single);
      segment(22.8, ring);
      segment(19.1, single);
      c.drawLine(
        center,
        center + Offset(math.cos(start), math.sin(start)) * 36,
        Paint()
          ..color = const Color(0xFFB6AB92)
          ..strokeWidth = 0.18,
      );
      final angle = start + math.pi / 20;
      PixelArt.label(
        c,
        '${sectors[i]}',
        center + Offset(math.cos(angle), math.sin(angle)) * 39.5,
        size: 3,
      );
    }
    c.drawCircle(center, 4.6, Paint()..color = const Color(0xFF2AB77A));
    c.drawCircle(center, 2.2, Paint()..color = const Color(0xFFCC4056));
    c.drawOval(
      rect,
      Paint()
        ..color = Colors.white38
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.45,
    );
    for (final p in marks) {
      _dart(c, p);
    }
    if (flight > 0) {
      _dart(
        c,
        Offset.lerp(
          const Offset(50, 99),
          landing,
          flight.clamp(0.0, 1.0).toDouble(),
        )!,
      );
    }
    if (!finished && flight == 0) {
      final p = cursor;
      c.drawCircle(
        p,
        2.8,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65,
      );
      c.drawLine(
        p - const Offset(4, 0),
        p + const Offset(4, 0),
        Paint()
          ..color = accent
          ..strokeWidth = 0.65,
      );
      c.drawLine(
        p - const Offset(0, 4),
        p + const Offset(0, 4),
        Paint()
          ..color = accent
          ..strokeWidth = 0.65,
      );
    }
    PixelArt.label(
      c,
      'LAST $last',
      const Offset(50, 94),
      size: 4,
      color: accent,
    );
    PixelArt.label(c, 'TOTAL $score', const Offset(50, 98), size: 3);
  }

  void _dart(Canvas c, Offset p) {
    c.drawLine(
      p,
      p + const Offset(3, 5),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 0.8,
    );
    c.drawCircle(p, 0.8, Paint()..color = Colors.black);
    final f = Path()
      ..moveTo(p.dx + 2, p.dy + 3)
      ..relativeLineTo(3, 0)
      ..relativeLineTo(-1, 4)
      ..close();
    c.drawPath(f, Paint()..color = accent);
  }

  @override
  String save() => jsonEncode({
    'a': [aim.dx, aim.dy],
    'l': [landing.dx, landing.dy],
    'm': marks.map((p) => [p.dx, p.dy]).toList(),
    'p': phase,
    'f': flight,
    't': thrown,
    'last': last,
    'score': score,
  });
  @override
  bool restore(String data) {
    try {
      final j = jsonDecode(data) as Map<String, dynamic>;
      Offset vec(dynamic v) {
        final l = v as List;
        return Offset((l[0] as num).toDouble(), (l[1] as num).toDouble());
      }

      final a = vec(j['a']),
          l = vec(j['l']),
          m = (j['m'] as List).map(vec).toList();
      final p = (j['p'] as num).toDouble(),
          f = (j['f'] as num).toDouble(),
          t = j['t'] as int,
          lastScore = j['last'] as int,
          total = j['score'] as int;
      if ([a, l, ...m].any((v) => !v.isFinite) ||
          !p.isFinite ||
          !f.isFinite ||
          p < 0 ||
          f < 0 ||
          f >= 1 ||
          t < 0 ||
          t > 15 ||
          m.length > 3 ||
          lastScore < 0 ||
          lastScore > 60 ||
          total < 0 ||
          total > t * 60) {
        return false;
      }
      aim = a;
      landing = l;
      marks
        ..clear()
        ..addAll(m);
      phase = p;
      flight = f;
      thrown = t;
      last = lastScore;
      score = total;
      stage = math.min(5, t ~/ 3 + 1);
      finished = t == 15;
      won = finished && score >= 300;
      return true;
    } catch (_) {
      return false;
    }
  }
}
