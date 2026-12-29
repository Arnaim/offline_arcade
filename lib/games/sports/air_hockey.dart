import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Local air-hockey physics with two bounded mallets, fixed-size integration
/// substeps and a goal mouth that must be fully crossed.
class AirHockeyEngine extends ArcadeEngine {
  AirHockeyEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  int playerPoints = 0, cpuPoints = 0, difficulty = 1, hits = 0;
  Offset puck = const Offset(50, 66), velocity = Offset.zero;
  Offset player = const Offset(50, 87),
      cpu = const Offset(50, 13),
      target = const Offset(50, 87);
  static const double puckRadius = 2.5,
      malletRadius = 6,
      goalLeft = 32,
      goalRight = 68;
  @override
  String get id => 'air_hockey';
  @override
  String get title => 'Air Hockey';
  @override
  String get instruction =>
      'Drag your bottom mallet to strike the puck. Defend your goal, aim for the CPU goal. First to five wins.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFF86EFAC);
  @override
  bool get realtime => true;
  @override
  String get status => 'YOU $playerPoints : $cpuPoints CPU';
  @override
  List<String> get controls => [
    if (playerPoints + cpuPoints == 0 && hits == 0)
      'CPU: ${['Easy', 'Normal', 'Hard'][difficulty]}',
  ];
  @override
  List<(String, String)> get resultStats => [
    ('You', '$playerPoints'),
    ('CPU', '$cpuPoints'),
    ('Hits', '$hits'),
  ];
  @override
  void reset() {
    playerPoints = 0;
    cpuPoints = 0;
    hits = 0;
    finished = false;
    won = false;
    score = 0;
    stage = difficulty + 1;
    _resetPuck(true);
  }

  void _resetPuck(bool toPlayer) {
    puck = Offset(50 + (random.nextDouble() - .5) * 12, toPlayer ? 66 : 34);
    velocity = Offset.zero;
    player = const Offset(50, 87);
    cpu = const Offset(50, 13);
    target = player;
  }

  Offset _clamp(Offset p, bool human) => Offset(
    p.dx.clamp(malletRadius, 100 - malletRadius).toDouble(),
    p.dy
        .clamp(
          human ? 50 + malletRadius : malletRadius,
          human ? 100 - malletRadius : 50 - malletRadius,
        )
        .toDouble(),
  );
  @override
  void pointer(Offset p) => target = _clamp(p, true);
  @override
  void beginDrag(Offset p) => pointer(p);
  @override
  void drag(Offset from, Offset to) => pointer(to);
  @override
  void tap(Offset p) => pointer(p);
  @override
  void cancelDrag() {
    target = player;
  }

  @override
  void command(String label) {
    if (label.startsWith('CPU:') &&
        playerPoints + cpuPoints == 0 &&
        hits == 0) {
      difficulty = (difficulty + 1) % 3;
      stage = difficulty + 1;
    }
  }

  Offset _moveTowards(Offset from, Offset to, double maxDistance) {
    final d = to - from;
    return d.distance <= maxDistance ? to : from + d / d.distance * maxDistance;
  }

  void _contact(Offset mallet, Offset malletVelocity) {
    final delta = puck - mallet,
        dist = delta.distance,
        minDist = puckRadius + malletRadius;
    if (dist >= minDist) {
      return;
    }
    final normal = dist < .0001 ? const Offset(0, -1) : delta / dist;
    puck = mallet + normal * (minDist + .01);
    final rel = velocity - malletVelocity;
    final approach = rel.dx * normal.dx + rel.dy * normal.dy;
    if (approach < 0) {
      velocity -= normal * (1.8 * approach);
      hits++;
    }
    if (velocity.distance > 145) {
      velocity = velocity / velocity.distance * 145;
    }
  }

  bool _inGoal(double x) =>
      x >= goalLeft + puckRadius && x <= goalRight - puckRadius;
  void _point(bool human) {
    if (human) {
      playerPoints++;
    } else {
      cpuPoints++;
    }
    score = playerPoints * 120;
    _resetPuck(!human);
    if (playerPoints >= 5 || cpuPoints >= 5) {
      finished = true;
      won = playerPoints >= 5;
      score += won ? 500 : 0;
    }
  }

  void _step(double dt) {
    final playerBefore = player, cpuBefore = cpu;
    player = _moveTowards(player, target, 130 * dt);
    final aiTarget = _clamp(
      puck.dy < 46
          ? Offset(puck.dx, puck.dy - 7)
          : Offset(50 + (puck.dx - 50) * .52, 13),
      false,
    );
    cpu = _moveTowards(cpu, aiTarget, [35.0, 48.0, 64.0][difficulty] * dt);
    puck += velocity * dt;
    velocity *= math.pow(.985, dt * 60).toDouble();
    _contact(player, (player - playerBefore) / dt);
    _contact(cpu, (cpu - cpuBefore) / dt);
    if (puck.dx < puckRadius) {
      puck = Offset(puckRadius, puck.dy);
      velocity = Offset(velocity.dx.abs(), velocity.dy);
    }
    if (puck.dx > 100 - puckRadius) {
      puck = Offset(100 - puckRadius, puck.dy);
      velocity = Offset(-velocity.dx.abs(), velocity.dy);
    }
    if (puck.dy < puckRadius && !_inGoal(puck.dx)) {
      puck = Offset(puck.dx, puckRadius);
      velocity = Offset(velocity.dx, velocity.dy.abs());
    }
    if (puck.dy > 100 - puckRadius && !_inGoal(puck.dx)) {
      puck = Offset(puck.dx, 100 - puckRadius);
      velocity = Offset(velocity.dx, -velocity.dy.abs());
    }
    if (puck.dy < -puckRadius) {
      _point(true);
    } else if (puck.dy > 100 + puckRadius) {
      _point(false);
    }
  }

  @override
  void tick(double seconds) {
    if (finished || seconds <= 0 || !seconds.isFinite) {
      return;
    }
    final steps = math.max(1, (seconds * 120).ceil()), dt = seconds / steps;
    for (var i = 0; i < steps && !finished; i++) {
      _step(dt);
    }
  }

  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(1, 1, 98, 98),
      const Color(0xFF16404A),
    );
    final paint = Paint()
      ..color = const Color(0xFF4E8490)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    c.drawLine(const Offset(0, 50), const Offset(100, 50), paint);
    c.drawCircle(const Offset(50, 50), 15, paint);
    c.drawRect(const Rect.fromLTRB(2, 2, 98, 98), paint);
    PixelArt.rect(
      c,
      const Rect.fromLTWH(goalLeft, 0, goalRight - goalLeft, 3),
      const Color(0xFFF472B6),
    );
    PixelArt.rect(
      c,
      const Rect.fromLTWH(goalLeft, 97, goalRight - goalLeft, 3),
      accent,
    );
    PixelArt.orb(c, cpu, malletRadius, const Color(0xFFF472B6));
    PixelArt.orb(c, player, malletRadius, accent);
    PixelArt.orb(c, puck, puckRadius, Colors.white);
    PixelArt.label(
      c,
      '$cpuPoints',
      const Offset(8, 10),
      size: 9,
      color: const Color(0xFFF472B6),
    );
    PixelArt.label(
      c,
      '$playerPoints',
      const Offset(8, 90),
      size: 9,
      color: accent,
    );
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'playerPoints': playerPoints,
    'cpuPoints': cpuPoints,
    'difficulty': difficulty,
    'hits': hits,
    'puck': [puck.dx, puck.dy],
    'velocity': [velocity.dx, velocity.dy],
    'player': [player.dx, player.dy],
    'cpu': [cpu.dx, cpu.dy],
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final p = m['playerPoints'] as int,
          q = m['cpuPoints'] as int,
          d = m['difficulty'] as int,
          h = m['hits'] as int;
      Offset vector(dynamic raw) {
        final v = List<num>.from(raw);
        if (v.length != 2 || v.any((n) => !n.isFinite)) {
          throw const FormatException();
        }
        return Offset(v[0].toDouble(), v[1].toDouble());
      }

      final b = vector(m['puck']),
          v = vector(m['velocity']),
          human = vector(m['player']),
          ai = vector(m['cpu']);
      if (m['v'] != 1 ||
          p < 0 ||
          p >= 5 ||
          q < 0 ||
          q >= 5 ||
          d < 0 ||
          d > 2 ||
          h < 0 ||
          b.dx < puckRadius ||
          b.dx > 100 - puckRadius ||
          b.dy < -puckRadius ||
          b.dy > 100 + puckRadius ||
          v.distance > 145.1 ||
          _clamp(human, true) != human ||
          _clamp(ai, false) != ai) {
        return false;
      }
      playerPoints = p;
      cpuPoints = q;
      difficulty = d;
      hits = h;
      puck = b;
      velocity = v;
      player = human;
      cpu = ai;
      target = human;
      score = p * 120;
      stage = d + 1;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
