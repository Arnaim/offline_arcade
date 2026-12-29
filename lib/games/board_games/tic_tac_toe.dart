import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class TicTacToeEngine extends ArcadeEngine {
  TicTacToeEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> board = [];
  int turn = 1, winner = 0, moves = 0;
  bool local = false, smart = true;
  @override
  String get id => 'tic_tac_toe';
  @override
  String get title => 'Tic-Tac-Toe';
  @override
  String get instruction =>
      'Connect three X or O marks in a row, column or diagonal. Choose local 2 Players or CPU.';
  @override
  String get environment => 'lab';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  String get status =>
      '${turn == 1 ? 'X' : 'O'} turn • ${local
          ? '2 players'
          : smart
          ? 'CPU normal'
          : 'CPU easy'}';
  @override
  String? get resultTitle => winner == 0
      ? 'DRAW'
      : local
      ? '${winner == 1 ? 'X' : 'O'} WINS'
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
      : [];
  @override
  void reset() {
    board = List.filled(9, 0);
    turn = 1;
    winner = 0;
    moves = 0;
    score = 0;
    stage = 1;
    finished = false;
    won = false;
  }

  static int winnerOf(List<int> b) {
    for (final line in const [
      [0, 1, 2],
      [3, 4, 5],
      [6, 7, 8],
      [0, 3, 6],
      [1, 4, 7],
      [2, 5, 8],
      [0, 4, 8],
      [2, 4, 6],
    ]) {
      final v = b[line.first];
      if (v != 0 && line.every((i) => b[i] == v)) {
        return v;
      }
    }
    return 0;
  }

  bool _place(int i) {
    if (i < 0 || i >= 9 || board[i] != 0 || finished) {
      return false;
    }
    board[i] = turn;
    moves++;
    winner = winnerOf(board);
    if (winner != 0 || moves == 9) {
      finished = true;
      won = winner == 1;
      score = won
          ? 500
          : winner == 0
          ? 250
          : 50;
    } else {
      turn = 3 - turn;
    }
    return true;
  }

  int _cpu() {
    final legal = [
      for (var i = 0; i < 9; i++)
        if (board[i] == 0) i,
    ];
    if (!smart) {
      return legal[random.nextInt(legal.length)];
    }
    int value(List<int> b, int p, int depth) {
      final w = winnerOf(b);
      if (w != 0) {
        return w == 2 ? 10 - depth : depth - 10;
      }
      if (!b.contains(0)) {
        return 0;
      }
      final scores = <int>[];
      for (var i = 0; i < 9; i++) {
        if (b[i] == 0) {
          b[i] = p;
          scores.add(value(b, 3 - p, depth + 1));
          b[i] = 0;
        }
      }
      return p == 2 ? scores.reduce(math.max) : scores.reduce(math.min);
    }

    var best = legal.first, bestValue = -99;
    for (final i in legal) {
      board[i] = 2;
      final v = value(board, 1, 1);
      board[i] = 0;
      if (v > bestValue) {
        best = i;
        bestValue = v;
      }
    }
    return best;
  }

  void playCell(int i) {
    if (!local && turn != 1) {
      return;
    }
    if (_place(i) && !local && !finished) {
      _place(_cpu());
    }
  }

  @override
  void tap(Offset p) {
    if (p.dx >= 0 && p.dx < 100 && p.dy >= 0 && p.dy < 100) {
      playCell((p.dy * 3 / 100).floor() * 3 + (p.dx * 3 / 100).floor());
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
    for (var i = 0; i < 9; i++)
      BoardTarget(
        PixelArt.cell(i ~/ 3, i % 3, 3, 3),
        'Cell ${i + 1}, ${['empty', 'X', 'O'][board[i]]}',
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var i = 0; i < 9; i++) {
      final r = PixelArt.cell(i ~/ 3, i % 3, 3, 3, inset: 1);
      PixelArt.tile(c, r, const Color(0xFF233C51));
      if (board[i] != 0) {
        PixelArt.label(
          c,
          board[i] == 1 ? 'X' : 'O',
          r.center,
          size: 19,
          color: board[i] == 1 ? accent : const Color(0xFFF472B6),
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
      final t = m['turn'] as int,
          l = m['local'] as bool,
          q = m['smart'] as bool;
      if (m['v'] != 1 ||
          b.length != 9 ||
          b.any((v) => v < 0 || v > 2) ||
          !b.contains(0) ||
          winnerOf(b) != 0) {
        return false;
      }
      final n1 = b.where((v) => v == 1).length,
          n2 = b.where((v) => v == 2).length;
      if (n1 < n2 || n1 > n2 + 1 || t != (n1 == n2 ? 1 : 2) || (!l && t != 1)) {
        return false;
      }
      board = b;
      turn = t;
      local = l;
      smart = q;
      moves = n1 + n2;
      winner = 0;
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
