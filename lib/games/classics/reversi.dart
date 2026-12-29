import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class ReversiEngine extends ArcadeEngine {
  ReversiEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> board = [];
  int turn = 1, moves = 0, winner = 0;
  bool local = false, smart = true;
  String? lastPass;
  @override
  String get id => 'reversi';
  @override
  String get title => 'Reversi';
  @override
  String get instruction =>
      'Place a disc on a marked square to trap and flip opposing discs. Most discs wins. A player without a legal move passes automatically.';
  @override
  String get environment => 'jungle';
  @override
  Color get accent => const Color(0xFF86EFAC);
  int count(int player) => board.where((p) => p == player).length;
  @override
  String get status =>
      '${count(1)} Black • ${count(2)} White • ${turn == 1 ? 'Black' : 'White'} turn${lastPass == null ? '' : ' • $lastPass'}';
  @override
  String? get resultTitle => winner == 0
      ? 'DRAW'
      : local
      ? '${winner == 1 ? 'BLACK' : 'WHITE'} WINS'
      : winner == 1
      ? 'VICTORY'
      : 'CPU WINS';
  @override
  bool? get recordedWin => local || winner == 0 ? null : won;
  @override
  List<(String, String)> get resultStats => [
    ('Black', '${count(1)}'),
    ('White', '${count(2)}'),
  ];
  @override
  List<String> get controls => moves == 0
      ? [
          local ? 'Play CPU' : '2 Players',
          if (!local) smart ? 'CPU: Normal' : 'CPU: Easy',
        ]
      : const [];
  @override
  void reset() {
    board = List.filled(64, 0);
    board[27] = 2;
    board[28] = 1;
    board[35] = 1;
    board[36] = 2;
    turn = 1;
    moves = 0;
    winner = 0;
    lastPass = null;
    finished = false;
    won = false;
    score = 0;
    stage = 1;
  }

  static List<int> flips(List<int> b, int i, int player) {
    if (i < 0 || i >= 64 || b[i] != 0) {
      return [];
    }
    final out = <int>[];
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) {
          continue;
        }
        var x = i % 8 + dx, y = i ~/ 8 + dy;
        final line = <int>[];
        while (x >= 0 &&
            x < 8 &&
            y >= 0 &&
            y < 8 &&
            b[y * 8 + x] == 3 - player) {
          line.add(y * 8 + x);
          x += dx;
          y += dy;
        }
        if (line.isNotEmpty &&
            x >= 0 &&
            x < 8 &&
            y >= 0 &&
            y < 8 &&
            b[y * 8 + x] == player) {
          out.addAll(line);
        }
      }
    }
    return out;
  }

  static List<int> legal(List<int> b, int p) => [
    for (var i = 0; i < 64; i++)
      if (flips(b, i, p).isNotEmpty) i,
  ];
  bool _move(int i) {
    final f = flips(board, i, turn);
    if (f.isEmpty || finished) {
      return false;
    }
    board[i] = turn;
    for (final j in f) {
      board[j] = turn;
    }
    moves++;
    lastPass = null;
    final other = 3 - turn;
    if (legal(board, other).isNotEmpty) {
      turn = other;
    } else if (legal(board, turn).isNotEmpty) {
      lastPass = other == 1 ? 'Black passes' : 'White passes';
    } else {
      finished = true;
      winner = count(1) == count(2)
          ? 0
          : count(1) > count(2)
          ? 1
          : 2;
      won = winner == 1;
      score = count(1) * 10 + (won ? 400 : 0);
    }
    return true;
  }

  int _cpu() {
    final available = legal(board, 2);
    if (!smart) {
      return available[random.nextInt(available.length)];
    }
    const corners = {0, 7, 56, 63};
    const danger = {1, 8, 9, 6, 14, 15, 48, 49, 57, 54, 55, 62};
    var best = available.first, bestScore = -9999;
    for (final i in available) {
      final b = [...board];
      final f = flips(b, i, 2);
      b[i] = 2;
      for (final j in f) {
        b[j] = 2;
      }
      final mobility = legal(b, 1).length;
      final value =
          (corners.contains(i)
              ? 100
              : danger.contains(i)
              ? -20
              : 0) +
          f.length * 2 -
          mobility * 3;
      if (value > bestScore) {
        best = i;
        bestScore = value;
      }
    }
    return best;
  }

  void playCell(int index) {
    if (finished || (!local && turn != 1)) {
      return;
    }
    if (!_move(index)) {
      return;
    }
    while (!local && !finished && turn == 2) {
      _move(_cpu());
    }
  }

  @override
  void tap(Offset p) {
    if (p.dx >= 0 && p.dx < 100 && p.dy >= 0 && p.dy < 100) {
      playCell((p.dy * 8 / 100).floor() * 8 + (p.dx * 8 / 100).floor());
    }
  }

  @override
  void command(String label) {
    if (moves != 0) {
      return;
    }
    if (label == '2 Players' || label == 'Play CPU') {
      local = !local;
    } else if (label.startsWith('CPU:')) {
      smart = !smart;
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (final i in legal(board, turn))
      BoardTarget(
        PixelArt.cell(i ~/ 8, i % 8, 8, 8),
        'Place ${turn == 1 ? 'black' : 'white'} at row ${i ~/ 8 + 1}, column ${i % 8 + 1}',
      ),
  ];
  @override
  void paint(Canvas c) {
    final moves = legal(board, turn).toSet();
    for (var i = 0; i < 64; i++) {
      final r = PixelArt.cell(i ~/ 8, i % 8, 8, 8, inset: .4);
      PixelArt.rect(
        c,
        r,
        (i ~/ 8 + i % 8).isEven
            ? const Color(0xFF1F664F)
            : const Color(0xFF195540),
      );
      if (board[i] != 0) {
        PixelArt.orb(
          c,
          r.center,
          r.width * .42,
          board[i] == 1 ? const Color(0xFF10101C) : const Color(0xFFFFF3D7),
        );
        PixelArt.label(
          c,
          board[i] == 1 ? 'B' : 'W',
          r.center,
          size: 4,
          color: board[i] == 1 ? Colors.white : Colors.black,
        );
      } else if (moves.contains(i)) {
        c.drawCircle(r.center, r.width * .13, Paint()..color = accent);
      }
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'board': board,
    'turn': turn,
    'local': local,
    'smart': smart,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final b = List<int>.from(m['board']);
      final t = m['turn'] as int;
      final l = m['local'] as bool, q = m['smart'] as bool;
      if (m['v'] != 1 ||
          b.length != 64 ||
          b.any((v) => v < 0 || v > 2) ||
          t < 1 ||
          t > 2 ||
          b.where((v) => v != 0).length < 4 ||
          legal(b, t).isEmpty ||
          (!l && t != 1)) {
        return false;
      }
      board = b;
      turn = t;
      local = l;
      smart = q;
      moves = b.where((v) => v != 0).length - 4;
      winner = 0;
      lastPass = null;
      score = 0;
      stage = 1;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
