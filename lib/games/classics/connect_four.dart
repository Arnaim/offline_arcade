import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class ConnectFourEngine extends ArcadeEngine {
  ConnectFourEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> board = [];
  int turn = 1, winner = 0, moves = 0;
  bool local = false, smart = true;
  @override
  String get id => 'connect_four';
  @override
  String get title => 'Connect Four';
  @override
  String get instruction =>
      'Drop a disc into a column. Connect four horizontally, vertically or diagonally before your opponent. Switch to 2 Players for pass-and-play.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFFFCB59);
  @override
  String get status => finished
      ? (winner == 0
            ? 'Draw'
            : winner == 1
            ? 'Gold wins'
            : 'Rose wins')
      : '${turn == 1 ? 'Gold' : 'Rose'} turn • ${local
            ? '2 players'
            : smart
            ? 'CPU normal'
            : 'CPU easy'}';
  @override
  String? get resultTitle => winner == 0
      ? 'DRAW'
      : local
      ? 'PLAYER $winner WINS'
      : winner == 1
      ? 'VICTORY'
      : 'CPU WINS';
  @override
  bool? get recordedWin => local || winner == 0 ? null : won;
  @override
  List<String> get controls => moves == 0
      ? [
          local ? 'Play CPU' : '2 Players',
          if (!local) smart ? 'CPU: Normal' : 'CPU: Easy',
        ]
      : const [];
  @override
  void reset() {
    board = List.filled(42, 0);
    turn = 1;
    winner = 0;
    moves = 0;
    score = 0;
    stage = 1;
    won = false;
    finished = false;
  }

  static int openRow(List<int> b, int col) {
    if (col < 0 || col >= 7) {
      return -1;
    }
    for (var r = 5; r >= 0; r--) {
      if (b[r * 7 + col] == 0) {
        return r;
      }
    }
    return -1;
  }

  static int winningSide(List<int> b) {
    for (var r = 0; r < 6; r++) {
      for (var c = 0; c < 7; c++) {
        final v = b[r * 7 + c];
        if (v == 0) {
          continue;
        }
        for (final (dr, dc) in const [(0, 1), (1, 0), (1, 1), (1, -1)]) {
          final er = r + dr * 3, ec = c + dc * 3;
          if (er < 0 || er >= 6 || ec < 0 || ec >= 7) {
            continue;
          }
          if ([1, 2, 3].every((i) => b[(r + dr * i) * 7 + c + dc * i] == v)) {
            return v;
          }
        }
      }
    }
    return 0;
  }

  bool _drop(int col) {
    final r = openRow(board, col);
    if (r < 0 || finished) {
      return false;
    }
    board[r * 7 + col] = turn;
    moves++;
    winner = winningSide(board);
    if (winner != 0 || moves == 42) {
      finished = true;
      won = winner == 1;
      score = winner == 0
          ? 400
          : winner == 1
          ? math.max(500, 1000 - moves * 5)
          : 100;
    } else {
      turn = 3 - turn;
    }
    return true;
  }

  int _cpu() {
    final legal = [
      for (var i = 0; i < 7; i++)
        if (openRow(board, i) >= 0) i,
    ];
    if (!smart) {
      return legal[random.nextInt(legal.length)];
    }
    // Try an immediate win, then block an immediate loss. Otherwise compare
    // shallow minimax positions; the center gets a small positional bonus.
    for (final side in [2, 1]) {
      for (final col in legal) {
        final b = [...board];
        b[openRow(b, col) * 7 + col] = side;
        if (winningSide(b) == side) {
          return col;
        }
      }
    }
    int eval(List<int> b, int side, int depth) {
      final winner = winningSide(b);
      if (winner != 0) {
        return winner == 2 ? 1000 + depth : -1000 - depth;
      }
      if (depth == 0 || !b.contains(0)) {
        var s = 0;
        for (var r = 0; r < 6; r++) {
          s += b[r * 7 + 3] == 2
              ? 3
              : b[r * 7 + 3] == 1
              ? -3
              : 0;
        }
        return s;
      }
      final values = <int>[];
      for (var col = 0; col < 7; col++) {
        final row = openRow(b, col);
        if (row < 0) {
          continue;
        }
        final next = [...b];
        next[row * 7 + col] = side;
        values.add(eval(next, 3 - side, depth - 1));
      }
      return values.isEmpty
          ? 0
          : side == 2
          ? values.reduce(math.max)
          : values.reduce(math.min);
    }

    var best = legal.first, bestScore = -99999;
    for (final col in legal) {
      final b = [...board];
      b[openRow(b, col) * 7 + col] = 2;
      final value = eval(b, 1, 2) * 10 - (col - 3).abs();
      if (value > bestScore) {
        best = col;
        bestScore = value;
      }
    }
    return best;
  }

  void playColumn(int col) {
    if (finished || (!local && turn != 1)) {
      return;
    }
    if (_drop(col) && !local && !finished) {
      _drop(_cpu());
    }
  }

  @override
  void tap(Offset p) {
    if (p.dx >= 0 && p.dx < 100 && p.dy >= 0 && p.dy < 100) {
      playColumn((p.dx * 7 / 100).floor());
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
    for (var col = 0; col < 7; col++)
      BoardTarget(
        Rect.fromLTWH(col * 100 / 7, 0, 100 / 7, 100),
        'Column ${col + 1}, ${openRow(board, col) < 0 ? 'full' : 'drop disc'}',
      ),
  ];
  @override
  void paint(Canvas c) {
    PixelArt.rect(
      c,
      const Rect.fromLTWH(0, 0, 100, 100),
      const Color(0xFF243B68),
    );
    for (var i = 0; i < 42; i++) {
      final center = Offset((i % 7 + .5) * 100 / 7, (i ~/ 7 + .5) * 100 / 6);
      PixelArt.orb(
        c,
        center,
        6.35,
        board[i] == 0
            ? const Color(0xFF10101C)
            : board[i] == 1
            ? accent
            : const Color(0xFFF472B6),
      );
      if (board[i] != 0) {
        PixelArt.label(
          c,
          board[i] == 1 ? '1' : '2',
          center,
          size: 4,
          color: const Color(0xFF10101C),
        );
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
          b.length != 42 ||
          b.any((v) => v < 0 || v > 2) ||
          t < 1 ||
          t > 2 ||
          winningSide(b) != 0 ||
          !b.contains(0)) {
        return false;
      }
      final one = b.where((v) => v == 1).length,
          two = b.where((v) => v == 2).length;
      if (one < two ||
          one > two + 1 ||
          t != (one == two ? 1 : 2) ||
          (!l && t != 1)) {
        return false;
      }
      for (var col = 0; col < 7; col++) {
        var empty = false;
        for (var r = 5; r >= 0; r--) {
          if (b[r * 7 + col] == 0) {
            empty = true;
          } else if (empty) {
            return false;
          }
        }
      }
      board = b;
      turn = t;
      local = l;
      smart = q;
      moves = one + two;
      score = 0;
      stage = 1;
      winner = 0;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
