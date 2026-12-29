import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/classics/sudoku.dart';
import 'package:offline_games/games/classics/nonogram.dart';
import 'package:offline_games/games/classics/solitaire.dart';
import 'package:offline_games/games/classics/connect_four.dart';
import 'package:offline_games/games/classics/reversi.dart';

void main() {
  test('Sudoku has unique solutions at each difficulty, immutable clues, erase, undo and completion', () {
    final g = SudokuEngine(random: math.Random(4));
    for (var d = 0; d < 3; d++) {
      g.difficulty = d;
      g.reset();
      expect(SudokuEngine.countSolutions(g.givens), 1);
      expect(g.givens.where((v) => v == 0).length, greaterThanOrEqualTo(30));
      expect(SudokuEngine.countSolutions(g.solution), 1);
      final fixed = g.givens.indexWhere((v) => v != 0),
          empty = g.givens.indexOf(0);
      g.tap(g.cell(fixed).center);
      g.command('Erase');
      expect(g.cells[fixed], g.givens[fixed]);
      g.tap(g.cell(empty).center);
      g.command('${g.solution[empty]}');
      expect(g.cells[empty], g.solution[empty]);
      g.command('Undo');
      expect(g.cells[empty], 0);
      g.command('${g.solution[empty]}');
      g.command('Erase');
      expect(g.cells[empty], 0);
      final restored = SudokuEngine()..reset();
      expect(restored.restore(g.save()), isTrue);
      expect(restored.cells, g.cells);
      for (var i = 0; i < 81; i++) {
        if (g.givens[i] == 0) {
          g.tap(g.cell(i).center);
          g.command('${g.solution[i]}');
        }
      }
      expect(g.finished, isTrue);
      expect(g.won, isTrue);
      expect(g.score, greaterThan(0));
    }
    expect(g.restore('{"v":1}'), isFalse);
    expect(SudokuEngine.countSolutions(List.filled(81, 1)), 0);
  });
  test('Nonogram generates clues, supports fill/cross/undo and validates solutions for all sizes', () {
    expect(NonogramEngine.clues([true, true, false, true]), [2, 1]);
    expect(NonogramEngine.clues([false, false]), [0]);
    final g = NonogramEngine(random: math.Random(3));
    for (var d = 0; d < 3; d++) {
      g.difficulty = d;
      g.reset();
      final n = g.side;
      expect(g.rowClues.length, n);
      expect(g.colClues.length, n);
      final empty = g.picture.indexOf(false);
      g.command('Cross mode');
      g.tap(g.rect(empty).center);
      expect(g.cells[empty], 2);
      g.command('Undo');
      expect(g.cells[empty], 0);
      g.command('Fill mode');
      final copy = NonogramEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.rowClues, g.rowClues);
      for (var i = 0; i < g.picture.length; i++) {
        if (g.picture[i]) {
          g.tap(g.rect(i).center);
        }
      }
      expect(g.finished, isTrue);
      expect(g.won, isTrue);
      expect(g.score, greaterThan(0));
    }
    expect(g.restore('{"v":1}'), isFalse);
  });
  test('Connect Four gravity, full column, win and CPU block', () {
    final g = ConnectFourEngine(random: math.Random(4))..reset();
    g.command('2 Players');
    for (var i = 0; i < 6; i++) {
      g.playColumn(0);
    }
    expect(g.moves, 6);
    g.playColumn(0);
    expect(g.moves, 6);
    final restored = ConnectFourEngine()..reset();
    expect(restored.restore(g.save()), isTrue);
    expect(restored.board, g.board);
    g.reset();
    for (final c in [0, 1, 0, 1, 0, 1, 0]) {
      g.playColumn(c);
    }
    expect(g.finished, isTrue);
    expect(g.winner, 1);
    expect(g.resultTitle, 'PLAYER 1 WINS');
    final diagonal = List.filled(42, 0);
    for (var i = 0; i < 4; i++) {
      diagonal[(i + 2) * 7 + i] = 2;
    }
    expect(ConnectFourEngine.winningSide(diagonal), 2);
    final cpu = ConnectFourEngine(random: math.Random(1))..reset();
    // Bottom row has a threat; human's unrelated move must force a block.
    cpu.board[35] = 1;
    cpu.board[36] = 1;
    cpu.board[37] = 1;
    cpu.board[41] = 2;
    cpu.board[34] = 2;
    cpu.board[40] = 2;
    cpu.moves = 6;
    cpu.playColumn(5);
    expect(cpu.board[38], 2);
    expect(cpu.turn, 1);
    expect(cpu.restore('bad'), isFalse);
  });
  test('Reversi flips correctly, passes unavailable turns and terminates', () {
    final g = ReversiEngine(random: math.Random(7))..reset();
    g.command('2 Players');
    expect(ReversiEngine.legal(g.board, 1), [19, 26, 37, 44]);
    g.playCell(19);
    expect(g.count(1), 4);
    expect(g.count(2), 1);
    expect(g.turn, 2);
    g.playCell(19);
    expect(g.moves, 1);
    final copy = ReversiEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.board, g.board);
    final rng = math.Random(16);
    var passes = 0;
    while (!g.finished) {
      final legal = ReversiEngine.legal(g.board, g.turn);
      expect(legal, isNotEmpty);
      g.playCell(legal[rng.nextInt(legal.length)]);
      if (g.lastPass != null) {
        passes++;
      }
      expect(g.moves, lessThanOrEqualTo(60));
    }
    expect(g.count(1) + g.count(2), lessThanOrEqualTo(64));
    expect(g.resultTitle, isNotNull);
    expect(passes, greaterThanOrEqualTo(0));
    final cpu = ReversiEngine(random: math.Random(1))..reset();
    cpu.playCell(19);
    expect(cpu.moves, 2);
    expect(cpu.turn, 1);
    expect(cpu.restore('{"v":1}'), isFalse);
  });
  test('Klondike deals each card once; legal stacked moves expose cards and undo is exact', () {
    final g = SolitaireEngine(random: math.Random(2))..reset();
    expect(g.stock.length, 24);
    expect(g.tableau.map((p) => p.length), [1, 2, 3, 4, 5, 6, 7]);
    expect({...g.stock, ...g.tableau.expand((p) => p)}.length, 52);
    final before = g.save();
    g.draw();
    expect(g.waste.length, 1);
    g.command('Undo');
    expect(g.save(), before);
    g.command('Draw 1');
    g.draw();
    expect(g.waste.length, 3);
    while (g.stock.isNotEmpty) {
      g.draw();
    }
    final oldWaste = [...g.waste];
    g.draw();
    expect(g.stock, oldWaste.reversed.toList());
    expect(g.waste, isEmpty);
    g.tableau = [
      [0, 24],
      [12],
      [],
      [],
      [],
      [],
      [],
    ];
    g.faceDown = [1, 0, 0, 0, 0, 0, 0];
    g.foundations = List.generate(4, (_) => []);
    g.waste = [];
    g.stock = [
      for (var i = 0; i < 52; i++)
        if (![0, 24, 12].contains(i)) i,
    ];
    expect(g.move(('tableau', 0, 1), 'tableau', 2), isFalse);
    expect(g.move(('tableau', 0, 1), 'tableau', 1), isTrue);
    expect(g.faceDown.first, 0);
    expect(g.tableau[1], [12, 24]);
    expect(g.move(('tableau', 0, 0), 'home', 1), isFalse);
    expect(g.move(('tableau', 0, 0), 'home', 0), isTrue);
    expect(g.foundations[0], [0]);
    expect(g.score, 10);
    final copy = SolitaireEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.save(), g.save());
    g.command('Undo');
    expect(g.tableau[0], [0]);
    expect(g.foundations[0], isEmpty);
    expect(g.restore('{"v":1}'), isFalse);
    // One final king on the tableau can complete every foundation.
    g.stock = [];
    g.waste = [];
    g.tableau = [
      [51],
      [],
      [],
      [],
      [],
      [],
      [],
    ];
    g.faceDown = List.filled(7, 0);
    g.foundations = [
      for (var suit = 0; suit < 4; suit++)
        [
          for (var rank = 0; rank < (suit == 3 ? 12 : 13); rank++)
            suit * 13 + rank,
        ],
    ];
    expect(g.move(('tableau', 0, 0), 'home', 3), isTrue);
    expect(g.finished, isTrue);
    expect(g.score, 520);
  });
  test(
    'new game snapshots reject malformed data without changing a valid board',
    () {
      final c = ConnectFourEngine()..reset();
      final b = c.save();
      expect(c.restore('[]'), isFalse);
      expect(c.save(), b);
      final s = SudokuEngine(random: math.Random(1))..reset();
      final sb = s.save();
      expect(s.restore('[]'), isFalse);
      expect(s.save(), sb);
      final n = NonogramEngine()..reset();
      final nb = n.save();
      expect(n.restore('[]'), isFalse);
      expect(n.save(), nb);
      final r = ReversiEngine()..reset();
      final rb = r.save();
      expect(r.restore('[]'), isFalse);
      expect(r.save(), rb);
      final k = SolitaireEngine()..reset();
      final kb = k.save();
      expect(k.restore('[]'), isFalse);
      expect(k.save(), kb);
    },
  );
  test('Reversi automatically passes a player with no legal moves', () {
    final g = ReversiEngine()..reset();
    g.command('2 Players');
    g.board = List.filled(64, 1);
    g.board[0] = 0;
    g.board[1] = 2;
    g.board[6] = 2;
    g.board[7] = 0;
    g.turn = 1;
    g.moves = 58;
    g.playCell(0);
    expect(g.finished, isFalse);
    expect(g.turn, 1);
    expect(g.lastPass, 'White passes');
    expect(ReversiEngine.legal(g.board, 1), [7]);
    g.playCell(7);
    expect(g.finished, isTrue);
    expect(g.winner, 1);
    expect(g.count(1), 64);
  });
}
