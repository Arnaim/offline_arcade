import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class SnakesLaddersEngine extends ArcadeEngine {
  SnakesLaddersEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const ladders = {
    3: 22,
    8: 30,
    15: 44,
    28: 55,
    36: 57,
    51: 72,
    71: 92,
    80: 98,
  };
  static const snakes = {
    17: 7,
    32: 12,
    48: 26,
    59: 39,
    64: 42,
    82: 60,
    91: 69,
    97: 76,
  };
  List<int> positions = [0, 0], dice = [0, 0];
  int turn = 0, winner = -1, moves = 0;
  bool local = false;
  String note = 'Roll to begin';
  @override
  String get id => 'snakes_ladders';
  @override
  String get title => 'Snakes & Ladders';
  @override
  String get instruction =>
      'Roll the dice and race to square 100. Ladders take you up; snakes take you down. You need the exact roll to finish.';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFF86EFAC);
  @override
  String get status => '${turn == 0 ? 'Gold' : 'Rose'} turn • $note';
  @override
  String? get resultTitle => local
      ? '${winner == 0 ? 'GOLD' : 'ROSE'} WINS'
      : winner == 0
      ? 'VICTORY'
      : 'CPU WINS';
  @override
  bool? get recordedWin => local ? null : won;
  @override
  List<String> get controls => [
    'Roll dice',
    if (moves == 0) local ? 'Play CPU' : '2 Players',
  ];
  @override
  void reset() {
    positions = [0, 0];
    dice = [0, 0];
    turn = 0;
    winner = -1;
    moves = 0;
    note = 'Roll to begin';
    finished = false;
    won = false;
    score = 0;
    stage = 1;
  }

  static Offset center(int square) {
    final n = math.max(0, square - 1), row = n ~/ 10, col = n % 10;
    return Offset(
      (row.isEven ? col + .5 : 9 - col + .5) * 10,
      (9 - row + .5) * 10,
    );
  }

  void applyRoll(int value) {
    if (finished || value < 1 || value > 6) {
      return;
    }
    dice[turn] = value;
    final start = positions[turn], target = start + value;
    if (target <= 100) {
      positions[turn] = ladders[target] ?? snakes[target] ?? target;
      note = ladders.containsKey(target)
          ? 'Ladder!'
          : snakes.containsKey(target)
          ? 'Snake!'
          : 'Rolled $value';
    } else {
      note = 'Need exact roll';
    }
    moves++;
    if (positions[turn] == 100) {
      finished = true;
      winner = turn;
      won = turn == 0;
      score = won ? math.max(100, 1000 - moves * 5) : positions[0] * 5;
      return;
    }
    turn = 1 - turn;
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (moves == 0 && (label == '2 Players' || label == 'Play CPU')) {
      local = !local;
      return;
    }
    if (label == 'Roll dice' && (local || turn == 0)) {
      applyRoll(random.nextInt(6) + 1);
      if (!local && !finished && turn == 1) {
        applyRoll(random.nextInt(6) + 1);
        note = 'You ${dice[0]} • CPU ${dice[1]}';
      }
    }
  }

  @override
  void paint(Canvas c) {
    for (var n = 1; n <= 100; n++) {
      final p = center(n),
          r = Rect.fromCenter(center: p, width: 9.8, height: 9.8);
      PixelArt.rect(
        c,
        r,
        n == 100
            ? const Color(0xFFB48336)
            : n.isEven
            ? const Color(0xFF285344)
            : const Color(0xFF183E34),
      );
      PixelArt.label(
        c,
        '$n',
        p + const Offset(0, -2.5),
        size: 2.7,
        color: Colors.white,
      );
    }
    for (final e in ladders.entries) {
      final from = center(e.key), to = center(e.value), d = to - from;
      final normal = Offset(-d.dy, d.dx) / d.distance * 1.15;
      final p = Paint()
        ..color = const Color(0xFF86EFAC)
        ..strokeWidth = .65;
      c.drawLine(from + normal, to + normal, p);
      c.drawLine(from - normal, to - normal, p);
      final steps = math.max(3, (d.distance / 4).round());
      for (var i = 0; i <= steps; i++) {
        final at = from + d * (i / steps);
        c.drawLine(at - normal, at + normal, p);
      }
    }
    for (final e in snakes.entries) {
      final from = center(e.key), to = center(e.value), d = to - from;
      final n = Offset(-d.dy, d.dx) / d.distance * 3;
      final path = Path()..moveTo(from.dx, from.dy);
      for (var i = 1; i <= 12; i++) {
        final t = i / 12, p = from + d * t + n * (math.sin(t * math.pi * 4));
        path.lineTo(p.dx, p.dy);
      }
      c.drawPath(
        path,
        Paint()
          ..color = const Color(0xFFF472B6)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke,
      );
      c.drawCircle(from, 1.5, Paint()..color = const Color(0xFFF472B6));
    }
    for (var i = 0; i < 2; i++) {
      final p = center(positions[i]) + Offset(i == 0 ? -2.2 : 2.2, 1.5);
      PixelArt.orb(
        c,
        p,
        2.25,
        i == 0 ? const Color(0xFFFFCB59) : const Color(0xFFF472B6),
      );
      PixelArt.label(
        c,
        '${i + 1}',
        p,
        size: 2.9,
        color: const Color(0xFF10101C),
      );
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < 2; i++)
      BoardTarget(
        Rect.fromCenter(
          center: center(positions[i]) + Offset(i == 0 ? -2.2 : 2.2, 1.5),
          width: 5,
          height: 5,
        ),
        'Player ${i + 1}, square ${positions[i]}',
      ),
  ];
  @override
  List<(String, String)> get resultStats => [
    ('Gold', '${positions[0]}'),
    ('Rose', '${positions[1]}'),
  ];
  @override
  String save() => jsonEncode({
    'v': 1,
    'positions': positions,
    'dice': dice,
    'turn': turn,
    'moves': moves,
    'local': local,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final p = List<int>.from(m['positions']), d = List<int>.from(m['dice']);
      final t = m['turn'] as int, n = m['moves'] as int, l = m['local'] as bool;
      if (m['v'] != 1 ||
          p.length != 2 ||
          d.length != 2 ||
          p.any((v) => v < 0 || v >= 100) ||
          d.any((v) => v < 0 || v > 6) ||
          t < 0 ||
          t > 1 ||
          n < 0 ||
          (!l && t != 0)) {
        return false;
      }
      positions = p;
      dice = d;
      turn = t;
      moves = n;
      local = l;
      note = 'Resume race';
      winner = -1;
      finished = false;
      won = false;
      score = 0;
      stage = 1;
      return true;
    } catch (_) {
      return false;
    }
  }
}
