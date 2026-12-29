import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

/// Generates Sudoku puzzles by removing clues only while the solution is unique.
class SudokuEngine extends ArcadeEngine {
  SudokuEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> solution = [], givens = [], cells = [];
  int selected = -1, moves = 0, difficulty = 1;
  final List<(int, int)> _undo = [];
  @override
  String get id => 'sudoku';
  @override
  String get title => 'Sudoku';
  @override
  String get instruction =>
      'Fill every row, column and 3×3 box with digits 1–9. Select a cell, then a number. Red marks a conflict.';
  @override
  String get environment => 'lab';
  @override
  Color get accent => const Color(0xFF67E8F9);
  @override
  String get status =>
      '${['Easy', 'Normal', 'Hard'][difficulty]} • ${cells.where((v) => v != 0).length}/81 filled';
  @override
  List<String> get controls => [
    for (var i = 1; i <= 9; i++) '$i',
    'Erase',
    'Undo',
    if (moves == 0) 'Difficulty: ${['Easy', 'Normal', 'Hard'][difficulty]}',
  ];

  @override
  void reset() {
    List<int> order() => [0, 1, 2]..shuffle(random);
    final rows = [
      for (final band in order())
        for (final row in order()) band * 3 + row,
    ];
    final cols = [
      for (final stack in order())
        for (final col in order()) stack * 3 + col,
    ];
    final digits = [for (var i = 1; i <= 9; i++) i]..shuffle(random);
    solution = [
      for (final r in rows)
        for (final c in cols) digits[(r * 3 + r ~/ 3 + c) % 9],
    ];
    givens = [...solution];
    var removed = 0;
    final target = [34, 42, 49][difficulty];
    for (final index in List.generate(81, (i) => i)..shuffle(random)) {
      final old = givens[index];
      givens[index] = 0;
      if (countSolutions(givens, limit: 2) == 1) {
        removed++;
      } else {
        givens[index] = old;
      }
      if (removed >= target) {
        break;
      }
    }
    cells = [...givens];
    selected = -1;
    moves = 0;
    _undo.clear();
    score = 0;
    stage = difficulty + 1;
    finished = false;
    won = false;
  }

  static Set<int> candidates(List<int> grid, int i) {
    final r = i ~/ 9, c = i % 9, br = (r ~/ 3) * 3, bc = (c ~/ 3) * 3;
    final used = <int>{
      for (var n = 0; n < 9; n++) ...[
        grid[r * 9 + n],
        grid[n * 9 + c],
        grid[(br + n ~/ 3) * 9 + bc + n % 3],
      ],
    };
    return {
      for (var n = 1; n <= 9; n++)
        if (!used.contains(n)) n,
    };
  }

  static int countSolutions(List<int> puzzle, {int limit = 2}) {
    if (puzzle.length != 81 || puzzle.any((v) => v < 0 || v > 9)) {
      return 0;
    }
    final grid = [...puzzle];
    for (var i = 0; i < 81; i++) {
      final v = grid[i];
      if (v == 0) {
        continue;
      }
      grid[i] = 0;
      final ok = candidates(grid, i).contains(v);
      grid[i] = v;
      if (!ok) {
        return 0;
      }
    }
    var solutions = 0;
    void solve() {
      if (solutions >= limit) {
        return;
      }
      int best = -1;
      Set<int>? options;
      for (var i = 0; i < 81; i++) {
        if (grid[i] != 0) {
          continue;
        }
        final available = candidates(grid, i);
        if (available.isEmpty) {
          return;
        }
        if (options == null || available.length < options.length) {
          best = i;
          options = available;
          if (available.length == 1) {
            break;
          }
        }
      }
      if (best < 0) {
        solutions++;
        return;
      }
      for (final n in options!) {
        grid[best] = n;
        solve();
        grid[best] = 0;
        if (solutions >= limit) {
          return;
        }
      }
    }

    solve();
    return solutions;
  }

  bool conflict(int i) {
    final v = cells[i];
    if (v == 0) {
      return false;
    }
    for (var j = 0; j < 81; j++) {
      if (j == i || cells[j] != v) {
        continue;
      }
      if (i ~/ 9 == j ~/ 9 ||
          i % 9 == j % 9 ||
          ((i ~/ 9) ~/ 3 == (j ~/ 9) ~/ 3 && (i % 9) ~/ 3 == (j % 9) ~/ 3)) {
        return true;
      }
    }
    return false;
  }

  Rect cell(int i) => PixelArt.cell(i ~/ 9, i % 9, 9, 9, inset: 0.55);
  @override
  void tap(Offset p) {
    if (finished || p.dx < 0 || p.dx >= 100 || p.dy < 0 || p.dy >= 100) {
      return;
    }
    selected = (p.dy * 9 / 100).floor() * 9 + (p.dx * 9 / 100).floor();
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label.startsWith('Difficulty:') && moves == 0) {
      difficulty = (difficulty + 1) % 3;
      reset();
      return;
    }
    if (label == 'Undo') {
      if (_undo.isNotEmpty) {
        final (i, v) = _undo.removeLast();
        cells[i] = v;
        selected = i;
      }
      return;
    }
    if (selected < 0 || givens[selected] != 0) {
      return;
    }
    final value = label == 'Erase' ? 0 : int.tryParse(label);
    if (value == null || value < 0 || value > 9 || cells[selected] == value) {
      return;
    }
    _undo.add((selected, cells[selected]));
    cells[selected] = value;
    moves++;
    if (cells.every((v) => v != 0) &&
        !List.generate(81, conflict).contains(true)) {
      finished = true;
      won = true;
      score = math.max(100, 1000 + 300 * difficulty - moves * 3);
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < 81; i++)
      BoardTarget(
        cell(i),
        'Row ${i ~/ 9 + 1}, column ${i % 9 + 1}: ${cells[i] == 0 ? 'empty' : cells[i]}${givens[i] != 0 ? ', given' : ''}',
        selected: selected == i,
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var i = 0; i < 81; i++) {
      final r = cell(i);
      final fixed = givens[i] != 0;
      PixelArt.rect(
        c,
        r,
        selected == i
            ? const Color(0xFF45647A)
            : ((i ~/ 27 + i % 9 ~/ 3).isEven
                  ? const Color(0xFF183342)
                  : const Color(0xFF233E50)),
      );
      if (selected == i) {
        c.drawRect(
          r.deflate(.4),
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = .7,
        );
      }
      if (cells[i] != 0) {
        PixelArt.label(
          c,
          '${cells[i]}',
          r.center,
          size: 6,
          color: conflict(i)
              ? const Color(0xFFFF8995)
              : fixed
              ? const Color(0xFFFFE1A4)
              : Colors.white,
        );
      }
    }
    for (var i = 1; i <= 2; i++) {
      final p = i * 100 / 3;
      c.drawLine(
        Offset(p, 0),
        Offset(p, 100),
        Paint()
          ..color = accent
          ..strokeWidth = .8,
      );
      c.drawLine(
        Offset(0, p),
        Offset(100, p),
        Paint()
          ..color = accent
          ..strokeWidth = .8,
      );
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'givens': givens,
    'cells': cells,
    'solution': solution,
    'difficulty': difficulty,
    'moves': moves,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      if (m['v'] != 1) {
        return false;
      }
      final g = List<int>.from(m['givens']),
          b = List<int>.from(m['cells']),
          s = List<int>.from(m['solution']);
      final d = m['difficulty'] as int, n = m['moves'] as int;
      if ([
            g,
            b,
            s,
          ].any((l) => l.length != 81 || l.any((v) => v < 0 || v > 9)) ||
          d < 0 ||
          d > 2 ||
          n < 0 ||
          s.contains(0) ||
          countSolutions(s) != 1) {
        return false;
      }
      for (var i = 0; i < 81; i++) {
        if (g[i] != 0 && (g[i] != b[i] || g[i] != s[i])) {
          return false;
        }
      }
      if (countSolutions(g) != 1) {
        return false;
      }
      givens = g;
      cells = b;
      solution = s;
      difficulty = d;
      moves = n;
      selected = -1;
      _undo.clear();
      stage = d + 1;
      score = 0;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
