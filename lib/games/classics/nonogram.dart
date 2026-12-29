import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';

class NonogramEngine extends ArcadeEngine {
  NonogramEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  int side = 5, moves = 0, difficulty = 0;
  bool crossing = false;
  List<bool> picture = [];
  List<int> cells = []; // 0 unknown, 1 filled, 2 crossed
  List<List<int>> rowClues = [], colClues = [];
  @override
  String get id => 'nonogram';
  @override
  String get title => 'Nonogram';
  @override
  String get instruction =>
      'Fill groups of squares to match the numbered clues. Use Cross mode to mark empty squares. Any picture satisfying every clue wins.';
  @override
  String get environment => 'lab';
  @override
  Color get accent => const Color(0xFFF472B6);
  @override
  String get status => '$side×$side • ${crossing ? 'Cross' : 'Fill'} mode';
  @override
  List<String> get controls => [
    crossing ? 'Fill mode' : 'Cross mode',
    'Undo',
    if (moves == 0) 'Size: $side×$side',
  ];
  final List<(int, int)> _undo = [];
  static List<int> clues(Iterable<bool> line) {
    final out = <int>[];
    var n = 0;
    for (final v in line) {
      if (v) {
        n++;
      } else if (n > 0) {
        out.add(n);
        n = 0;
      }
    }
    if (n > 0) {
      out.add(n);
    }
    return out.isEmpty ? [0] : out;
  }

  void _clues() {
    rowClues = [
      for (var r = 0; r < side; r++) clues(picture.skip(r * side).take(side)),
    ];
    colClues = [
      for (var c = 0; c < side; c++)
        clues([for (var r = 0; r < side; r++) picture[r * side + c]]),
    ];
  }

  @override
  void reset() {
    side = [5, 7, 9][difficulty];
    picture = [for (var i = 0; i < side * side; i++) random.nextDouble() < .48];
    if (!picture.contains(true)) {
      picture[0] = true;
    }
    if (!picture.contains(false)) {
      picture[0] = false;
    }
    cells = List.filled(side * side, 0);
    _clues();
    crossing = false;
    moves = 0;
    _undo.clear();
    score = 0;
    stage = difficulty + 1;
    finished = false;
    won = false;
  }

  double get offset => side == 9 ? 34 : 28;
  double get unit => (100 - offset) / side;
  Rect rect(int i) => Rect.fromLTWH(
    offset + (i % side) * unit,
    offset + (i ~/ side) * unit,
    unit,
    unit,
  );
  bool _equal(List<int> a, List<int> b) =>
      a.length == b.length &&
      List.generate(a.length, (i) => a[i] == b[i]).every((v) => v);
  bool rowSolved(int r) => _equal(
    rowClues[r],
    clues(cells.skip(r * side).take(side).map((v) => v == 1)),
  );
  bool colSolved(int c) => _equal(
    colClues[c],
    clues([for (var r = 0; r < side; r++) cells[r * side + c] == 1]),
  );
  @override
  void tap(Offset p) {
    if (finished ||
        p.dx < offset ||
        p.dy < offset ||
        p.dx >= 100 ||
        p.dy >= 100) {
      return;
    }
    final i =
        ((p.dy - offset) / unit).floor() * side +
        ((p.dx - offset) / unit).floor();
    final value = crossing ? 2 : 1;
    _undo.add((i, cells[i]));
    cells[i] = cells[i] == value ? 0 : value;
    moves++;
    if (List.generate(side, rowSolved).every((v) => v) &&
        List.generate(side, colSolved).every((v) => v)) {
      finished = true;
      won = true;
      score = math.max(100, 600 + difficulty * 300 - moves * 2);
    }
  }

  @override
  void command(String label) {
    if (finished) {
      return;
    }
    if (label.startsWith('Size:') && moves == 0) {
      difficulty = (difficulty + 1) % 3;
      reset();
    } else if (label == 'Undo' && _undo.isNotEmpty) {
      final (i, v) = _undo.removeLast();
      cells[i] = v;
    } else if (label == 'Fill mode') {
      crossing = false;
    } else if (label == 'Cross mode') {
      crossing = true;
    }
  }

  @override
  List<BoardTarget> get semanticTargets => [
    for (var i = 0; i < cells.length; i++)
      BoardTarget(
        rect(i),
        'Row ${i ~/ side + 1} clues ${rowClues[i ~/ side].join(" ")}; column ${i % side + 1} clues ${colClues[i % side].join(" ")}; ${['empty', 'filled', 'crossed'][cells[i]]}',
        selected: cells[i] == 1,
      ),
  ];
  @override
  void paint(Canvas c) {
    for (var r = 0; r < side; r++) {
      PixelArt.label(
        c,
        rowClues[r].join(' '),
        Offset(offset / 2, offset + (r + .5) * unit),
        size: side == 9 ? 3.1 : 4,
        color: rowSolved(r) ? const Color(0xFF86EFAC) : Colors.white,
      );
    }
    for (var col = 0; col < side; col++) {
      final clues = colClues[col];
      for (var i = 0; i < clues.length; i++) {
        PixelArt.label(
          c,
          '${clues[i]}',
          Offset(
            offset + (col + .5) * unit,
            offset - (clues.length - i - .5) * 5,
          ),
          size: side == 9 ? 3.1 : 4,
          color: colSolved(col) ? const Color(0xFF86EFAC) : Colors.white,
        );
      }
    }
    for (var i = 0; i < cells.length; i++) {
      final r = rect(i).deflate(.45);
      PixelArt.rect(c, r, cells[i] == 1 ? accent : const Color(0xFF253B4B));
      if (cells[i] == 2) {
        PixelArt.label(
          c,
          '×',
          r.center,
          size: unit * .6,
          color: const Color(0xFFB6C2D5),
        );
      }
    }
  }

  @override
  String save() => jsonEncode({
    'v': 1,
    'side': side,
    'picture': picture,
    'cells': cells,
    'moves': moves,
    'crossing': crossing,
  });
  @override
  bool restore(String data) {
    try {
      final m = jsonDecode(data) as Map<String, dynamic>;
      final n = m['side'] as int;
      final p = List<bool>.from(m['picture']), b = List<int>.from(m['cells']);
      final mvs = m['moves'] as int;
      final cross = m['crossing'] as bool;
      if (m['v'] != 1 ||
          ![5, 7, 9].contains(n) ||
          p.length != n * n ||
          b.length != n * n ||
          b.any((v) => v < 0 || v > 2) ||
          mvs < 0 ||
          !p.contains(true) ||
          !p.contains(false)) {
        return false;
      }
      side = n;
      difficulty = [5, 7, 9].indexOf(n);
      picture = p;
      cells = b;
      moves = mvs;
      crossing = cross;
      _undo.clear();
      _clues();
      score = 0;
      stage = difficulty + 1;
      finished = false;
      won = false;
      return true;
    } catch (_) {
      return false;
    }
  }
}
