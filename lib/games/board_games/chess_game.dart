import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:chess_controller/chess_controller.dart' as rules;

import '../arcade_v2/arcade_engine.dart';
import 'art/chess_pixels.dart';

class ChessEngine extends ArcadeEngine {
  ChessEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  rules.Chess game = rules.Chess();
  bool local = false, smart = true;
  int selected = -1, winner = 0;
  String? promotionTarget;
  final List<Map<String, String>> played = [];
  @override
  String get id => 'chess';
  @override
  String get title => 'Chess';
  @override
  String get environment => 'city';
  @override
  Color get accent => const Color(0xFFFFE0A1);
  @override
  String get instruction =>
      'Tap a piece and a highlighted legal destination. Checkmate wins. Play the CPU or switch to 2 Players; choose Queen, Rook, Bishop or Knight when promoting.';
  bool get white => game.turn == rules.Color.WHITE;
  @override
  String get status => promotionTarget != null
      ? 'Choose a promotion'
      : '${white ? 'White' : 'Black'} turn${game.in_check ? ' • CHECK' : ''} • ${local
            ? '2 players'
            : smart
            ? 'CPU normal'
            : 'CPU easy'}';
  @override
  String? get resultTitle => winner == 0
      ? 'DRAW'
      : local
      ? '${winner == 1 ? 'WHITE' : 'BLACK'} WINS'
      : winner == 1
      ? 'CHECKMATE'
      : 'CPU WINS';
  @override
  bool? get recordedWin => local || winner == 0 ? null : won;
  @override
  List<(String, String)> get resultStats => [('Moves', '${played.length}')];
  @override
  List<String> get controls => promotionTarget != null
      ? ['Queen', 'Rook', 'Bishop', 'Knight', 'Cancel']
      : [
          if (played.isEmpty) ...[
            local ? 'Play CPU' : '2 Players',
            if (!local) smart ? 'CPU: Normal' : 'CPU: Easy',
          ],
          'Undo',
        ];
  static String square(int i) => '${'abcdefgh'[i % 8]}${8 - i ~/ 8}';
  static int index(String s) =>
      (8 - int.parse(s[1])) * 8 + 'abcdefgh'.indexOf(s[0]);
  @override
  void reset() {
    game = rules.Chess();
    played.clear();
    selected = -1;
    promotionTarget = null;
    winner = 0;
    score = 0;
    stage = 1;
    finished = false;
    won = false;
  }

  List<rules.Move> legalMoves() => game.generate_moves();
  List<rules.Move> get destinations => selected < 0
      ? []
      : legalMoves().where((m) => m.fromAlgebraic == square(selected)).toList();
  void _finishCheck() {
    if (game.game_over) {
      finished = true;
      winner = game.in_checkmate ? (white ? 2 : 1) : 0;
      won = winner == 1;
      score = winner == 1
          ? 1000
          : winner == 0
          ? 400
          : 100;
    }
  }

  bool _move(rules.Move m) {
    final record = {
      'from': m.fromAlgebraic,
      'to': m.toAlgebraic,
      if (m.promotion != null) 'promotion': m.promotion!.name,
    };
    if (!game.move(record)) {
      return false;
    }
    played.add(record);
    selected = -1;
    promotionTarget = null;
    _finishCheck();
    return true;
  }

  int _value(rules.PieceType? p) => switch (p?.name) {
    'p' => 10,
    'n' => 30,
    'b' => 32,
    'r' => 50,
    'q' => 90,
    'k' => 1000,
    _ => 0,
  };
  void _computer() {
    if (local || finished || white) {
      return;
    }
    final legal = legalMoves();
    if (legal.isEmpty) {
      _finishCheck();
      return;
    }
    rules.Move best = legal[random.nextInt(legal.length)];
    if (smart) {
      var bestValue = -99999;
      for (final m in legal) {
        final next = game.copy();
        next.make_move(m);
        var value = _value(m.captured) * 10 + _value(m.promotion) * 5;
        if (next.in_checkmate) {
          value += 100000;
        } else {
          final responses = next.generate_moves();
          var loss = 0;
          for (final r in responses) {
            loss = math.max(loss, _value(r.captured));
          }
          value -= loss * 9;
          final to = index(m.toAlgebraic);
          value += 7 - ((to % 8 - 3.5).abs() + (to ~/ 8 - 3.5).abs()).round();
        }
        if (value > bestValue) {
          best = m;
          bestValue = value;
        }
      }
    }
    _move(best);
  }

  bool moveSquare(String from, String to, {String? promotion}) {
    if (finished || (!local && !white)) {
      return false;
    }
    final matches = legalMoves()
        .where((m) => m.fromAlgebraic == from && m.toAlgebraic == to)
        .toList();
    if (matches.isEmpty) {
      return false;
    }
    if (matches.any((m) => m.promotion != null) && promotion == null) {
      selected = index(from);
      promotionTarget = to;
      return true;
    }
    final move = matches
        .where((m) => m.promotion?.name == promotion || m.promotion == null)
        .firstOrNull;
    if (move == null) {
      return false;
    }
    final ok = _move(move);
    if (ok) {
      _computer();
    }
    return ok;
  }

  @override
  void tap(Offset p) {
    if (finished ||
        promotionTarget != null ||
        p.dx < 0 ||
        p.dx >= 100 ||
        p.dy < 0 ||
        p.dy >= 100) {
      return;
    }
    final i = (p.dy * 8 / 100).floor() * 8 + (p.dx * 8 / 100).floor();
    if (selected >= 0 && moveSquare(square(selected), square(i))) {
      return;
    }
    final piece = game.get(square(i));
    selected = piece != null && piece.color == game.turn ? i : -1;
  }

  @override
  void command(String label) {
    if (promotionTarget != null) {
      if (label == 'Cancel') {
        promotionTarget = null;
        return;
      }
      final p = const {
        'Queen': 'q',
        'Rook': 'r',
        'Bishop': 'b',
        'Knight': 'n',
      }[label];
      if (p != null) {
        moveSquare(square(selected), promotionTarget!, promotion: p);
      }
      return;
    }
    if (label == 'Undo' && played.isNotEmpty && !finished) {
      final count = local ? 1 : math.min(2, played.length);
      for (var i = 0; i < count; i++) {
        game.undo();
        played.removeLast();
      }
      selected = -1;
      return;
    }
    if (played.isEmpty) {
      if (label == '2 Players' || label == 'Play CPU') {
        local = !local;
      } else if (label.startsWith('CPU:')) {
        smart = !smart;
      }
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < 64; i++)
      BoardTarget(
        PixelArt.cell(i ~/ 8, i % 8, 8, 8),
        '${square(i)}: ${game.get(square(i)) == null ? 'empty' : game.get(square(i))!.type.fullName}',
        selected: i == selected,
      ),
  ];
  @override
  void paint(Canvas c) {
    final allowed = destinations.map((m) => index(m.toAlgebraic)).toSet();
    for (var i = 0; i < 64; i++) {
      final r = PixelArt.cell(i ~/ 8, i % 8, 8, 8);
      PixelArt.rect(
        c,
        r,
        i == selected
            ? const Color(0xFF60A5A0)
            : (i ~/ 8 + i % 8).isEven
            ? const Color(0xFFBAC0D5)
            : const Color(0xFF545783),
      );
      final piece = game.get(square(i));
      if (piece != null) {
        paintChessPiece(
          c,
          r.deflate(.8),
          piece.type.fullName,
          piece.color == rules.Color.WHITE,
        );
      }
      if (allowed.contains(i)) {
        c.drawCircle(
          r.center,
          r.width * .13,
          Paint()..color = const Color(0xFFFBBF24),
        );
      }
    }
  }

  @override
  String save() =>
      jsonEncode({'v': 1, 'moves': played, 'local': local, 'smart': smart});
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final moves = (m['moves'] as List)
          .map((e) => Map<String, String>.from(e))
          .toList();
      final l = m['local'] as bool, q = m['smart'] as bool;
      if (m['v'] != 1 || moves.length > 20000) {
        return false;
      }
      final restored = rules.Chess();
      for (final move in moves) {
        if (restored.game_over || !restored.move(move)) {
          return false;
        }
      }
      if (restored.game_over || (!l && restored.turn != rules.Color.WHITE)) {
        return false;
      }
      game = restored;
      played
        ..clear()
        ..addAll(moves);
      local = l;
      smart = q;
      selected = -1;
      promotionTarget = null;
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
