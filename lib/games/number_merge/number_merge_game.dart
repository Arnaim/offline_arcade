import 'dart:math';

enum MergeDirection { up, down, left, right }

/// An immutable tile on the board. [id] stays stable while a tile slides, so
/// the UI can animate it; merged tiles reuse the left/up tile's id (with a
/// pop animation) and spawned tiles get fresh ids.
class MergeCell {
  const MergeCell({required this.id, required this.value});

  final int id;
  final int value;
}

class MoveResult {
  const MoveResult({required this.moved, required this.gained});

  final bool moved;
  final int gained;
}

/// Pure 4×4 tile-merge board (the "Number Merge" game).
///
/// Movement, merging, win/lose detection and undo are deterministic and
/// unit-testable; the screen owns gestures and animations.
class NumberMergeBoard {
  NumberMergeBoard({Random? random, this.dimension = size}) : _random = random ?? Random() {
    assert(dimension >= 3 && dimension <= 5);
    reset();
  }

  static const int size = 4;
  static const int winValue = 2048;

  final Random _random;
  final int dimension;

  /// Row-major cells; `null` is an empty cell.
  late List<MergeCell?> cells;
  int score = 0;
  bool hasWon = false;
  int _nextId = 1;
  List<MergeCell?>? _lastSnapshot;
  int _lastScore = 0;
  bool _lastWon = false;
  int _lastNextId = 1;

  /// When false, no tile is spawned after a successful move (test seam).
  bool autoSpawn = true;

  MergeCell? cellAt(int row, int col) => cells[row * dimension + col];
  int? valueAt(int row, int col) => cells[row * dimension + col]?.value;

  int get emptyCount => cells.where((c) => c == null).length;

  bool get canMove => emptyCount > 0 || _hasMergeablePair();

  bool get isGameOver => !canMove;

  MergeCell _newCell(int value) => MergeCell(id: _nextId++, value: value);

  void reset() {
    cells = List<MergeCell?>.filled(dimension * dimension, null);
    score = 0;
    hasWon = false;
    _nextId = 1;
    _lastSnapshot = null;
    _spawn();
    _spawn();
  }

  void takeSnapshot() {
    _lastSnapshot = List<MergeCell?>.from(cells);
    _lastScore = score;
    _lastWon = hasWon;
    _lastNextId = _nextId;
  }

  /// Restores the snapshot taken before the last move (single-step undo).
  bool undo() {
    final snap = _lastSnapshot;
    if (snap == null) return false;
    cells = snap;
    score = _lastScore;
    hasWon = _lastWon;
    _nextId = _lastNextId;
    _lastSnapshot = null;
    return true;
  }

  MoveResult move(MergeDirection direction) {
    final previousSnapshot = _lastSnapshot;
    final previousScore = _lastScore;
    final previousWon = _lastWon;
    final previousId = _lastNextId;
    takeSnapshot();
    final before = List<MergeCell?>.from(cells);
    var gained = 0;

    for (var line = 0; line < dimension; line++) {
      final raw = _lineCells(direction, line);
      final merged = _mergeLine(raw);
      gained += merged.$2;
      _writeLine(direction, line, merged.$1);
    }

    final moved = !_listEquals(before, cells);
    if (moved) {
      score += gained;
      if (autoSpawn) _spawn();
      if (!hasWon && cells.any((c) => c != null && c.value >= winValue)) {
        hasWon = true;
      }
    } else {
      _lastSnapshot = previousSnapshot;
      _lastScore = previousScore;
      _lastWon = previousWon;
      _lastNextId = previousId;
    }
    return MoveResult(moved: moved, gained: gained);
  }

  String encode() => [score, hasWon ? 1 : 0, ...cells.map((c) => c?.value ?? 0)].join(',');

  bool restore(String data) {
    final values = data.split(',').map(int.tryParse).toList();
    if (values.length != dimension * dimension + 2 || values.any((v) => v == null)) return false;
    final numbers = values.cast<int>();
    if (numbers[0] < 0 || ![0, 1].contains(numbers[1]) ||
        numbers.skip(2).any((v) => v < 0 || (v != 0 && (v < 2 || (v & (v - 1)) != 0))) ||
        numbers.skip(2).every((v) => v == 0)) {
      return false;
    }
    _nextId = 1;
    cells = numbers.skip(2).map((v) => v == 0 ? null : _newCell(v)).toList();
    score = numbers[0];
    hasWon = numbers[1] == 1;
    _lastSnapshot = null;
    return true;
  }

  /// Extracts one line (row or column) in movement order.
  List<MergeCell?> _lineCells(MergeDirection direction, int line) {
    switch (direction) {
      case MergeDirection.left:
        return [for (var c = 0; c < dimension; c++) cellAt(line, c)];
      case MergeDirection.right:
        return [for (var c = dimension - 1; c >= 0; c--) cellAt(line, c)];
      case MergeDirection.up:
        return [for (var r = 0; r < dimension; r++) cellAt(r, line)];
      case MergeDirection.down:
        return [for (var r = dimension - 1; r >= 0; r--) cellAt(r, line)];
    }
  }

  void _writeLine(MergeDirection direction, int line, List<MergeCell?> values) {
    for (var i = 0; i < dimension; i++) {
      switch (direction) {
        case MergeDirection.left:
          cells[line * dimension + i] = values[i];
        case MergeDirection.right:
          cells[line * dimension + (dimension - 1 - i)] = values[i];
        case MergeDirection.up:
          cells[i * dimension + line] = values[i];
        case MergeDirection.down:
          cells[(dimension - 1 - i) * dimension + line] = values[i];
      }
    }
  }

  /// Compacts a line (empties removed) and merges equal neighbours once each.
  /// Returns the compacted line and points gained.
  (List<MergeCell?>, int) _mergeLine(List<MergeCell?> raw) {
    final values = raw.whereType<MergeCell>().toList();
    final result = <MergeCell?>[];
    var gained = 0;
    var i = 0;
    while (i < values.length) {
      if (i + 1 < values.length && values[i].value == values[i + 1].value) {
        final merged = _newCell(values[i].value * 2);
        result.add(merged);
        gained += merged.value;
        i += 2;
      } else {
        result.add(values[i]);
        i++;
      }
    }
    while (result.length < dimension) {
      result.add(null);
    }
    return (result, gained);
  }

  bool _hasMergeablePair() {
    for (var r = 0; r < dimension; r++) {
      for (var c = 0; c < dimension; c++) {
        final v = valueAt(r, c);
        if (v == null) continue;
        if (c + 1 < dimension && valueAt(r, c + 1) == v) return true;
        if (r + 1 < dimension && valueAt(r + 1, c) == v) return true;
      }
    }
    return false;
  }

  void _spawn() {
    final empties = <int>[];
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] == null) empties.add(i);
    }
    if (empties.isEmpty) return;
    final index = empties[_random.nextInt(empties.length)];
    cells[index] = _newCell(_random.nextDouble() < 0.9 ? 2 : 4);
  }

  bool _listEquals(List<MergeCell?> a, List<MergeCell?> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i]?.id != b[i]?.id || a[i]?.value != b[i]?.value) return false;
    }
    return true;
  }
}