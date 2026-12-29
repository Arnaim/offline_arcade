import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Four-color Ludo with exact home entry, safe squares, captures and bonus rolls.
/// Tokens can share squares; blockades are not used in this casual variant.
class LudoEngine extends ArcadeEngine {
  LudoEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const colors = [
    Color(0xFFFBBF24),
    Color(0xFFF472B6),
    Color(0xFF61A8FF),
    Color(0xFF86EFAC),
  ];
  static const names = ['Gold', 'Rose', 'Blue', 'Mint'];
  static const track = <(int, int)>[
    (1, 6),
    (2, 6),
    (3, 6),
    (4, 6),
    (5, 6),
    (6, 5),
    (6, 4),
    (6, 3),
    (6, 2),
    (6, 1),
    (6, 0),
    (7, 0),
    (8, 0),
    (8, 1),
    (8, 2),
    (8, 3),
    (8, 4),
    (8, 5),
    (9, 6),
    (10, 6),
    (11, 6),
    (12, 6),
    (13, 6),
    (14, 6),
    (14, 7),
    (14, 8),
    (13, 8),
    (12, 8),
    (11, 8),
    (10, 8),
    (9, 8),
    (8, 9),
    (8, 10),
    (8, 11),
    (8, 12),
    (8, 13),
    (8, 14),
    (7, 14),
    (6, 14),
    (6, 13),
    (6, 12),
    (6, 11),
    (6, 10),
    (6, 9),
    (5, 8),
    (4, 8),
    (3, 8),
    (2, 8),
    (1, 8),
    (0, 8),
    (0, 7),
    (0, 6),
  ];
  static const safe = {0, 8, 13, 21, 26, 34, 39, 47};
  List<List<int>> tokens = [];
  int turn = 0, dice = 0, sixes = 0, rolls = 0, winner = -1, humans = 1;
  bool awaiting = false;
  String note = 'Roll a six to leave base';
  @override
  String get id => 'ludo';
  @override
  String get title => 'Ludo';
  @override
  String get instruction =>
      'Roll six to leave base. Move four tokens around the track and into your home lane. Land on opponents outside safe squares to capture. Six or capture earns another roll; three consecutive sixes forfeit the third. Exact roll to finish.';
  @override
  String get environment => 'city';
  @override
  Color get accent => colors[0];
  @override
  String get status =>
      '${names[turn]} • ${awaiting ? 'Choose token ($dice)' : note}';
  @override
  String? get resultTitle => humans > 1
      ? '${names[winner]} WINS'
      : winner == 0
      ? 'VICTORY'
      : 'CPU WINS';
  @override
  bool? get recordedWin => humans > 1 ? null : won;
  @override
  List<String> get controls => [
    if (!awaiting) 'Roll dice',
    if (awaiting)
      for (final i in legalTokens) 'Token ${i + 1}',
    if (rolls == 0) 'Humans: $humans',
  ];
  @override
  void reset() {
    tokens = List.generate(4, (_) => List.filled(4, -1));
    turn = 0;
    dice = 0;
    sixes = 0;
    rolls = 0;
    winner = -1;
    awaiting = false;
    note = 'Roll a six to leave base';
    finished = false;
    won = false;
    score = 0;
    stage = 1;
  }

  int trackIndex(int player, int progression) =>
      (player * 13 + progression) % 52;
  List<int> get legalTokens => [
    for (var i = 0; i < 4; i++)
      if (tokens[turn][i] < 0
          ? dice == 6
          : tokens[turn][i] < 56 && tokens[turn][i] + dice <= 56)
        i,
  ];
  void _next() {
    turn = (turn + 1) % 4;
    sixes = 0;
    awaiting = false;
  }

  void applyRoll(int value) {
    if (finished || awaiting || value < 1 || value > 6) {
      return;
    }
    dice = value;
    rolls++;
    if (value == 6) {
      sixes++;
    } else {
      sixes = 0;
    }
    if (sixes >= 3) {
      note = 'Three sixes: turn passed';
      _next();
      return;
    }
    if (legalTokens.isEmpty) {
      note = 'No legal token ($value)';
      if (value != 6) {
        _next();
      }
      return;
    }
    awaiting = true;
    note = 'Choose a token';
  }

  bool moveToken(int i) {
    if (finished || !awaiting || !legalTokens.contains(i)) {
      return false;
    }
    final target = tokens[turn][i] < 0 ? 0 : tokens[turn][i] + dice;
    tokens[turn][i] = target;
    awaiting = false;
    var capture = false;
    if (target < 51) {
      final square = trackIndex(turn, target);
      if (!safe.contains(square)) {
        for (var p = 0; p < 4; p++) {
          if (p == turn) {
            continue;
          }
          for (var t = 0; t < 4; t++) {
            final v = tokens[p][t];
            if (v >= 0 && v < 51 && trackIndex(p, v) == square) {
              tokens[p][t] = -1;
              capture = true;
            }
          }
        }
      }
    }
    if (tokens[turn].every((p) => p == 56)) {
      finished = true;
      winner = turn;
      won = turn == 0;
      score = won
          ? math.max(500, 2000 - rolls)
          : tokens[0].where((x) => x == 56).length * 200;
      return true;
    }
    note = capture
        ? 'Captured! Roll again'
        : target == 56
        ? 'Token home!'
        : dice == 6
        ? 'Six! Roll again'
        : 'Moved $dice';
    if (dice != 6 && !capture) {
      _next();
    }
    return true;
  }

  void _cpu() {
    var guard = 0;
    while (!finished && turn >= humans && guard++ < 1000) {
      if (!awaiting) {
        applyRoll(random.nextInt(6) + 1);
      }
      if (!awaiting) {
        continue;
      }
      final legal = legalTokens;
      final best = legal.reduce((a, b) {
        final av = tokens[turn][a], bv = tokens[turn][b];
        return (bv < 0 && av >= 0 || bv >= 0 && av >= 0 && bv > av) ? b : a;
      });
      moveToken(best);
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label.startsWith('Humans:') && rolls == 0) {
      humans = humans == 1
          ? 2
          : humans == 2
          ? 4
          : 1;
      return;
    }
    if (turn >= humans) {
      _cpu();
      return;
    }
    if (label == 'Roll dice' && !awaiting) {
      applyRoll(random.nextInt(6) + 1);
      _cpu();
    } else if (label.startsWith('Token ')) {
      final index = int.tryParse(label.split(' ').last);
      if (index != null) {
        moveToken(index - 1);
        _cpu();
      }
    }
  }

  (int, int) coord(int p, int i) {
    final v = tokens[p][i];
    if (v < 0) {
      final base = const [(1, 1), (10, 1), (10, 10), (1, 10)][p];
      return (base.$1 + (i % 2) * 2, base.$2 + (i ~/ 2) * 2);
    }
    if (v < 51) {
      return track[trackIndex(p, v)];
    }
    final n = v - 50;
    return switch (p) {
      0 => (n, 7),
      1 => (7, n),
      2 => (14 - n, 7),
      _ => (7, 14 - n),
    };
  }

  Offset center(int p, int i) {
    final (x, y) = coord(p, i);
    return Offset((x + .5) * 100 / 15, (y + .5) * 100 / 15);
  }

  @override
  void tap(Offset p) {
    if (!awaiting || turn >= humans) {
      return;
    }
    for (final i in legalTokens) {
      if ((center(turn, i) - p).distance <= 4) {
        moveToken(i);
        _cpu();
        return;
      }
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    if (awaiting)
      for (final i in legalTokens)
        BoardTarget(
          Rect.fromCenter(center: center(turn, i), width: 6, height: 6),
          '${names[turn]} token ${i + 1}',
        ),
  ];
  @override
  void paint(Canvas c) {
    double unit = 100 / 15;
    Rect tile(int x, int y) =>
        Rect.fromLTWH(x * unit, y * unit, unit, unit).deflate(.22);
    for (var p = 0; p < 4; p++) {
      final (x, y) = const [(0, 0), (9, 0), (9, 9), (0, 9)][p];
      PixelArt.rect(
        c,
        Rect.fromLTWH(x * unit, y * unit, 6 * unit, 6 * unit).deflate(.6),
        colors[p].withValues(alpha: .38),
      );
      for (var v = 1; v <= 6; v++) {
        final (a, b) = switch (p) {
          0 => (v, 7),
          1 => (7, v),
          2 => (14 - v, 7),
          _ => (7, 14 - v),
        };
        PixelArt.rect(c, tile(a, b), colors[p].withValues(alpha: .55));
      }
    }
    for (var i = 0; i < 52; i++) {
      final (x, y) = track[i];
      PixelArt.rect(c, tile(x, y), const Color(0xFF5B6079));
      if (safe.contains(i)) {
        PixelArt.label(
          c,
          '✦',
          tile(x, y).center,
          size: 4,
          color: const Color(0xFFFFE0A1),
        );
      }
    }
    PixelArt.rect(c, tile(7, 7), const Color(0xFF20233F));
    PixelArt.label(c, '$dice', tile(7, 7).center, size: 5, color: colors[turn]);
    for (var p = 0; p < 4; p++) {
      for (var i = 0; i < 4; i++) {
        final pos = center(p, i);
        final same = [
          for (var t = 0; t < 4; t++)
            if (coord(p, t) == coord(p, i)) t,
        ];
        final shift = same.length > 1
            ? Offset((same.indexOf(i) - (same.length - 1) / 2) * 1.4, 0)
            : Offset.zero;
        PixelArt.orb(c, pos + shift, 2.7, colors[p]);
        PixelArt.label(
          c,
          '${i + 1}',
          pos + shift,
          size: 2.9,
          color: const Color(0xFF10101C),
        );
        if (p == turn && awaiting && legalTokens.contains(i)) {
          c.drawCircle(
            pos + shift,
            3.1,
            Paint()
              ..color = Colors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = .55,
          );
        }
      }
    }
  }

  @override
  List<(String, String)> get resultStats => [('Rolls', '$rolls')];
  @override
  String save() => jsonEncode({
    'v': 1,
    'tokens': tokens,
    'turn': turn,
    'dice': dice,
    'sixes': sixes,
    'rolls': rolls,
    'humans': humans,
    'awaiting': awaiting,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final t = (m['tokens'] as List).map((e) => List<int>.from(e)).toList();
      final p = m['turn'] as int,
          d = m['dice'] as int,
          s = m['sixes'] as int,
          n = m['rolls'] as int,
          h = m['humans'] as int,
          a = m['awaiting'] as bool;
      if (m['v'] != 1 ||
          t.length != 4 ||
          t.any(
            (l) =>
                l.length != 4 ||
                l.any((v) => v < -1 || v > 56) ||
                l.every((v) => v == 56),
          ) ||
          p < 0 ||
          p >= 4 ||
          d < 0 ||
          d > 6 ||
          s < 0 ||
          s > 2 ||
          n < 0 ||
          ![1, 2, 4].contains(h) ||
          p >= h ||
          (a &&
              (d == 0 ||
                  !t[p].any((v) => v < 0 ? d == 6 : v < 56 && v + d <= 56)))) {
        return false;
      }
      tokens = t;
      turn = p;
      dice = d;
      sixes = s;
      rolls = n;
      humans = h;
      awaiting = a;
      winner = -1;
      note = 'Resume game';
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
