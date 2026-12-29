import 'dart:math' as math;

import 'package:chess_controller/chess_controller.dart' as rules;
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/board_games/ludo.dart';
import 'package:offline_games/games/board_games/snakes_ladders.dart';
import 'package:offline_games/games/board_games/chess_game.dart';
import 'package:offline_games/games/board_games/checkers.dart';
import 'package:offline_games/games/board_games/tic_tac_toe.dart';
import 'package:offline_games/games/card_games/color_clash.dart';

void main() {
  test('Tic-Tac-Toe local wins and draws, CPU uses legal optimal moves', () {
    final g = TicTacToeEngine(random: math.Random(3))..reset();
    g.command('2 Players');
    for (final i in [0, 3, 1, 4, 2]) {
      g.playCell(i);
    }
    expect(g.winner, 1);
    expect(g.finished, isTrue);
    g.reset();
    for (final i in [0, 1, 2, 4, 3, 5, 7, 6, 8]) {
      g.playCell(i);
    }
    expect(g.winner, 0);
    expect(g.finished, isTrue);
    final cpu = TicTacToeEngine(random: math.Random(1))..reset();
    cpu.playCell(0);
    expect(cpu.board[4], 2);
    final copy = TicTacToeEngine()..reset();
    expect(copy.restore(cpu.save()), isTrue);
    expect(copy.board, cpu.board);
  });
  test('Checkers forces captures, multi-jumps and crowning', () {
    final g = CheckersEngine()..reset();
    g.command('2 Players');
    g.board = List.filled(64, 0);
    g.board[42] = 1;
    g.board[35] = 2;
    g.board[21] = 2;
    g.board[7] = 2;
    expect(g.legalMoves().every((m) => m.capture != null), isTrue);
    expect(g.playMove(42, 28), isTrue);
    expect(g.forced, 28);
    expect(g.turn, 1);
    expect(g.board[35], 0);
    final saved = CheckersEngine()..reset();
    expect(saved.restore(g.save()), isTrue);
    expect(saved.forced, 28);
    expect(g.playMove(28, 14), isTrue);
    expect(g.board[21], 0);
    expect(g.forced, -1);
    expect(g.turn, 2);
    g.reset();
    g.board = List.filled(64, 0);
    g.board[10] = 1;
    g.board[55] = 2;
    expect(g.playMove(10, 1), isTrue);
    expect(g.board[1], 3);
    expect(g.turn, 2);
    final cpu = CheckersEngine(random: math.Random(2))..reset();
    final m = cpu.legalMoves().first;
    expect(cpu.playMove(m.from, m.to), isTrue);
    expect(cpu.turn, 1);
  });
  test('Chess rejects illegal moves, castles and restores history', () {
    final g = ChessEngine(random: math.Random(1))..reset();
    g.command('2 Players');
    expect(g.legalMoves(), hasLength(20));
    expect(g.moveSquare('e2', 'e5'), isFalse);
    for (final (a, b) in [
      ('e2', 'e4'),
      ('e7', 'e5'),
      ('g1', 'f3'),
      ('b8', 'c6'),
      ('f1', 'e2'),
      ('g8', 'f6'),
      ('e1', 'g1'),
    ]) {
      expect(g.moveSquare(a, b), isTrue);
    }
    expect(g.game.get('g1')!.type.name, 'k');
    expect(g.game.get('f1')!.type.name, 'r');
    expect(g.game.get('e1'), isNull);
    final copy = ChessEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.game.fen, g.game.fen);
    expect(copy.played, g.played);
    g.reset();
    for (final (a, b) in [
      ('e2', 'e4'),
      ('a7', 'a6'),
      ('e4', 'e5'),
      ('d7', 'd5'),
      ('e5', 'd6'),
    ]) {
      expect(g.moveSquare(a, b), isTrue);
    }
    expect(g.game.get('d5'), isNull);
    expect(g.game.get('d6')!.type.name, 'p');
  });
  test('Chess checkmate, promotion choices and CPU legal response', () {
    final g = ChessEngine()..reset();
    g.command('2 Players');
    for (final (a, b) in [
      ('f2', 'f3'),
      ('e7', 'e5'),
      ('g2', 'g4'),
      ('d8', 'h4'),
    ]) {
      expect(g.moveSquare(a, b), isTrue);
    }
    expect(g.finished, isTrue);
    expect(g.winner, 2);
    g.reset();
    g.game = rules.Chess.fromFEN('4k3/P7/8/8/8/8/8/4K3 w - - 0 1');
    expect(g.moveSquare('a7', 'a8'), isTrue);
    expect(g.promotionTarget, 'a8');
    g.command('Knight');
    expect(g.game.get('a8')!.type.name, 'n');
    expect(g.promotionTarget, isNull);
    final cpu = ChessEngine(random: math.Random(2))..reset();
    expect(cpu.moveSquare('e2', 'e4'), isTrue);
    expect(cpu.played, hasLength(2));
    expect(cpu.white, isTrue);
  });
  test('Snakes and Ladders travels up/down and needs exact final roll', () {
    final g = SnakesLaddersEngine()..reset();
    g.command('2 Players');
    g.applyRoll(3);
    expect(g.positions[0], 22);
    g.applyRoll(2);
    g.positions[0] = 16;
    g.applyRoll(1);
    expect(g.positions[0], 7);
    g.applyRoll(2);
    g.positions[0] = 96;
    g.applyRoll(6);
    expect(g.positions[0], 96);
    g.applyRoll(2);
    final copy = SnakesLaddersEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    g.applyRoll(4);
    expect(g.positions[0], 100);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
  });
  test(
    'Ludo six starts a token, capture grants bonus, safe and exact home rules',
    () {
      final g = LudoEngine()..reset();
      g.command('Humans: 1');
      g.command('Humans: 2');
      expect(g.humans, 4);
      expect(LudoEngine.track.toSet(), hasLength(52));
      g.applyRoll(3);
      expect(g.turn, 1);
      expect(g.awaiting, isFalse);
      g.turn = 0;
      g.applyRoll(6);
      expect(g.legalTokens, [0, 1, 2, 3]);
      expect(g.moveToken(0), isTrue);
      expect(g.tokens[0][0], 0);
      expect(g.turn, 0);
      g.tokens[0][0] = 4;
      g.tokens[1][0] = 44;
      g.applyRoll(1);
      expect(g.moveToken(0), isTrue);
      expect(g.tokens[1][0], -1);
      expect(g.turn, 0);
      g.tokens[0][0] = 7;
      g.tokens[1][0] = 47;
      g.applyRoll(1);
      g.moveToken(0);
      expect(g.tokens[1][0], 47);
      g.turn = 0;
      g.tokens[0] = [55, 56, 56, 56];
      g.applyRoll(2);
      expect(g.awaiting, isFalse);
      expect(g.turn, 1);
      g.turn = 0;
      g.applyRoll(1);
      final saved = LudoEngine()..reset();
      expect(saved.restore(g.save()), isTrue);
      expect(saved.awaiting, isTrue);
      g.moveToken(0);
      expect(g.finished, isTrue);
      expect(g.winner, 0);
    },
  );
  test('Ludo three sixes forfeits third roll', () {
    final g = LudoEngine()..reset();
    g.command('Humans: 1');
    g.command('Humans: 2');
    g.applyRoll(6);
    g.moveToken(0);
    g.applyRoll(6);
    g.moveToken(1);
    g.applyRoll(6);
    expect(g.turn, 1);
    expect(g.awaiting, isFalse);
    expect(g.tokens[0], [0, 0, -1, -1]);
  });
  ColorClashEngine fixture(List<int> own, {int top = 1}) {
    final g = ColorClashEngine(random: math.Random(3))..reset();
    g.humans = 4;
    g.handoff = false;
    g.hands = [
      own,
      [25, 26],
      [50, 51],
      [75, 76],
    ];
    g.discard = [top];
    g.active = ColorClashEngine.color(top);
    final used = {top, ...g.hands.expand((v) => v)};
    g.deck = [
      for (var c = 0; c < 108; c++)
        if (!used.contains(c)) c,
    ];
    g.turn = 0;
    g.moves = 0;
    return g;
  }

  test(
    'Color Clash deck uniqueness, last-card call, wild legality and privacy',
    () {
      final randomGame = ColorClashEngine(random: math.Random(2))..reset();
      expect(
        [
          ...randomGame.deck,
          ...randomGame.discard,
          ...randomGame.hands.expand((v) => v),
        ].toSet(),
        hasLength(108),
      );
      final g = fixture([2, 104]);
      expect(g.legalCard(0, 104), isFalse);
      g.command('Last card');
      expect(g.playCard(2), isTrue);
      expect(g.hands[0], hasLength(1));
      expect(g.turn, 1);
      expect(g.handoff, isTrue);
      expect(g.visible, isEmpty);
      final copy = ColorClashEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.handoff, isTrue);
      g.command('Ready P2');
      expect(g.visible, isNotEmpty);
      final w = fixture([100, 104]);
      expect(w.playCard(100), isTrue);
      expect(w.pendingWild, 100);
      w.command('Blue');
      expect(w.active, 2);
      expect(w.hands[0].length, 3); // missed last-card call
    },
  );
  test('Color Clash skip, reverse and draw penalties', () {
    // Rose skip is card 19/20, reverse 21/22, draw two 23/24.
    final skip = fixture([19, 100]);
    skip.command('Last card');
    skip.playCard(19);
    expect(skip.turn, 2);
    final reverse = fixture([21, 100]);
    reverse.command('Last card');
    reverse.playCard(21);
    expect(reverse.direction, -1);
    expect(reverse.turn, 3);
    final draw = fixture([23, 100]);
    draw.command('Last card');
    draw.playCard(23);
    expect(draw.hands[1].length, 4);
    expect(draw.turn, 2);
    final win = fixture([2]);
    expect(win.playCard(2), isTrue);
    expect(win.finished, isTrue);
    expect(win.winner, 0);
  });
  test('Every M2 engine rejects malformed snapshots', () {
    for (final g in [
      ChessEngine(),
      CheckersEngine(),
      TicTacToeEngine(),
      LudoEngine(),
      SnakesLaddersEngine(),
      ColorClashEngine(),
    ]) {
      g.reset();
      final original = g.save();
      expect(g.restore('{"v":1}'), isFalse);
      expect(g.save(), original);
    }
  });
}
