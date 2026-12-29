import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

typedef CheckerMove = ({int from, int to, int? capture});

/// American checkers/draughts: mandatory capture, multi-jumps and kings.
/// Crowned men end their turn on promotion.
class CheckersEngine extends ArcadeEngine {
  CheckersEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> board = []; // 1/2 men, 3/4 kings
  int turn = 1, selected = -1, forced = -1, moves = 0, quiet = 0, winner = 0;
  bool local = false, smart = true;
  final Map<String, int> _repetitions = {};
  static int side(int piece) => piece == 0
      ? 0
      : piece.isOdd
      ? 1
      : 2;
  @override
  String get id => 'checkers';
  @override
  String get title => 'Checkers';
  @override
  String get instruction =>
      'Move diagonally on dark squares. Captures are mandatory, continue multi-jumps, and crown a piece on the last row. Win when your opponent has no legal move.';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFFFCB59);
  @override
  String get status =>
      '${turn == 1 ? 'Gold' : 'Rose'} turn${forced >= 0
          ? ' • Finish jump'
          : legalMoves().any((m) => m.capture != null)
          ? ' • Capture required'
          : ''}';
  @override
  String? get resultTitle => winner == 0
      ? 'DRAW'
      : local
      ? '${winner == 1 ? 'GOLD' : 'ROSE'} WINS'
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
    board = [
      for (var i = 0; i < 64; i++)
        if ((i ~/ 8 + i % 8).isOdd && i ~/ 8 < 3)
          2
        else if ((i ~/ 8 + i % 8).isOdd && i ~/ 8 > 4)
          1
        else
          0,
    ];
    turn = 1;
    selected = -1;
    forced = -1;
    moves = 0;
    quiet = 0;
    winner = 0;
    score = 0;
    stage = 1;
    finished = false;
    won = false;
    _repetitions
      ..clear()
      ..[_key()] = 1;
  }

  String _key() => '${board.join()}:$turn';
  static List<CheckerMove> _from(
    List<int> b,
    int i, {
    bool onlyCaptures = false,
  }) {
    final p = b[i], s = side(p);
    if (s == 0) {
      return [];
    }
    final out = <CheckerMove>[];
    final y = i ~/ 8, x = i % 8;
    for (final dy
        in (p >= 3
            ? [-1, 1]
            : s == 1
            ? [-1]
            : [1])) {
      for (final dx in [-1, 1]) {
        final nx = x + dx, ny = y + dy;
        if (nx < 0 || nx >= 8 || ny < 0 || ny >= 8) {
          continue;
        }
        final j = ny * 8 + nx;
        if (b[j] == 0 && !onlyCaptures) {
          out.add((from: i, to: j, capture: null));
        } else if (b[j] != 0 && side(b[j]) != s) {
          final tx = x + 2 * dx, ty = y + 2 * dy;
          if (tx >= 0 && tx < 8 && ty >= 0 && ty < 8 && b[ty * 8 + tx] == 0) {
            out.add((from: i, to: ty * 8 + tx, capture: j));
          }
        }
      }
    }
    return out;
  }

  List<CheckerMove> legalMoves() {
    if (forced >= 0) {
      return _from(board, forced, onlyCaptures: true);
    }
    final moves = [
      for (var i = 0; i < 64; i++)
        if (side(board[i]) == turn) ..._from(board, i),
    ];
    return moves.any((m) => m.capture != null)
        ? moves.where((m) => m.capture != null).toList()
        : moves;
  }

  void _endTurn() {
    forced = -1;
    selected = -1;
    turn = 3 - turn;
    moves++;
    if (legalMoves().isEmpty) {
      winner = 3 - turn;
      finished = true;
    } else {
      final key = _key();
      _repetitions[key] = (_repetitions[key] ?? 0) + 1;
      if (quiet >= 80 || _repetitions[key]! >= 3) {
        winner = 0;
        finished = true;
      }
    }
    if (finished) {
      won = winner == 1;
      score = won
          ? 1000
          : winner == 0
          ? 350
          : 100;
    }
  }

  bool _move(CheckerMove m) {
    if (finished || !legalMoves().contains(m)) {
      return false;
    }
    final piece = board[m.from];
    board[m.from] = 0;
    board[m.to] = piece;
    if (m.capture != null) {
      board[m.capture!] = 0;
      quiet = 0;
    } else {
      quiet++;
    }
    final crown = piece == 1 && m.to ~/ 8 == 0 || piece == 2 && m.to ~/ 8 == 7;
    if (crown) {
      board[m.to] = piece + 2;
      quiet = 0;
    }
    if (m.capture != null &&
        !crown &&
        _from(board, m.to, onlyCaptures: true).isNotEmpty) {
      forced = m.to;
      selected = m.to;
      return true;
    }
    _endTurn();
    return true;
  }

  void _cpu() {
    while (!local && !finished && turn == 2) {
      final legal = legalMoves();
      if (legal.isEmpty) {
        break;
      }
      var pick = legal[random.nextInt(legal.length)];
      if (smart) {
        int priority(CheckerMove m) =>
            (m.capture != null ? 50 : 0) +
            (board[m.from] < 3 && m.to ~/ 8 == 7 ? 30 : 0) -
            ((m.to % 8) - 3.5).abs().round();
        for (final m in legal) {
          if (priority(m) > priority(pick)) {
            pick = m;
          }
        }
      }
      if (!_move(pick)) {
        break;
      }
    }
  }

  bool playMove(int from, int to) {
    if (!local && turn != 1) {
      return false;
    }
    final legal = legalMoves()
        .where((m) => m.from == from && m.to == to)
        .firstOrNull;
    if (legal == null) {
      return false;
    }
    final ok = _move(legal);
    if (ok) {
      _cpu();
    }
    return ok;
  }

  @override
  void tap(Offset p) {
    if (finished || p.dx < 0 || p.dx >= 100 || p.dy < 0 || p.dy >= 100) {
      return;
    }
    final i = (p.dy * 8 / 100).floor() * 8 + (p.dx * 8 / 100).floor();
    if (selected >= 0 && playMove(selected, i)) {
      return;
    }
    if (forced >= 0) {
      return;
    }
    selected = legalMoves().any((m) => m.from == i) ? i : -1;
  }

  @override
  void command(String label) {
    if (moves != 0 || forced >= 0) {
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
    for (var i = 0; i < 64; i++)
      if ((i ~/ 8 + i % 8).isOdd)
        BoardTarget(
          PixelArt.cell(i ~/ 8, i % 8, 8, 8),
          'Row ${i ~/ 8 + 1}, column ${i % 8 + 1}: ${board[i] == 0
              ? 'empty'
              : side(board[i]) == 1
              ? 'gold'
              : 'rose'}${board[i] >= 3 ? ' king' : ''}',
          selected: selected == i,
        ),
  ];
  @override
  void paint(Canvas c) {
    final dest = legalMoves()
        .where((m) => m.from == selected)
        .map((m) => m.to)
        .toSet();
    for (var i = 0; i < 64; i++) {
      final r = PixelArt.cell(i ~/ 8, i % 8, 8, 8);
      PixelArt.rect(
        c,
        r,
        i == selected
            ? const Color(0xFF67A39B)
            : (i ~/ 8 + i % 8).isEven
            ? const Color(0xFF62587D)
            : const Color(0xFF24213E),
      );
      if (board[i] != 0) {
        PixelArt.orb(
          c,
          r.center,
          5.3,
          side(board[i]) == 1 ? accent : const Color(0xFFF472B6),
        );
        if (board[i] >= 3) {
          PixelArt.label(
            c,
            'K',
            r.center,
            size: 5,
            color: const Color(0xFF10101C),
          );
        }
      }
      if (dest.contains(i)) {
        c.drawCircle(r.center, 1.8, Paint()..color = const Color(0xFF86EFAC));
      }
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'board': board,
    'turn': turn,
    'forced': forced,
    'moves': moves,
    'quiet': quiet,
    'local': local,
    'smart': smart,
    'repeat': _repetitions,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final b = List<int>.from(m['board']);
      final t = m['turn'] as int,
          f = m['forced'] as int,
          n = m['moves'] as int,
          q = m['quiet'] as int,
          l = m['local'] as bool,
          ai = m['smart'] as bool;
      final repeats = Map<String, int>.from(m['repeat']);
      if (m['v'] != 1 ||
          b.length != 64 ||
          b.any((v) => v < 0 || v > 4) ||
          t < 1 ||
          t > 2 ||
          f < -1 ||
          f >= 64 ||
          n < 0 ||
          q < 0 ||
          q >= 80 ||
          (!l && t != 1) ||
          repeats.values.any((v) => v < 1 || v > 2)) {
        return false;
      }
      for (var i = 0; i < 64; i++) {
        if (b[i] != 0 && (i ~/ 8 + i % 8).isEven) {
          return false;
        }
      }
      if (f >= 0 &&
          (side(b[f]) != t || _from(b, f, onlyCaptures: true).isEmpty)) {
        return false;
      }
      if (f < 0 &&
          !List.generate(
            64,
            (i) => i,
          ).any((i) => side(b[i]) == t && _from(b, i).isNotEmpty)) {
        return false;
      }
      board = b;
      turn = t;
      forced = f;
      selected = f;
      moves = n;
      quiet = q;
      local = l;
      smart = ai;
      _repetitions
        ..clear()
        ..addAll(repeats);
      winner = 0;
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
