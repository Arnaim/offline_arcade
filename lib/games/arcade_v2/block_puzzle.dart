import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class BlockPuzzleEngine extends ArcadeEngine {
  BlockPuzzleEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const side = 8;
  static const shapes = <List<math.Point<int>>>[
    [math.Point(0,0)],
    [math.Point(0,0),math.Point(1,0)],
    [math.Point(0,0),math.Point(0,1),math.Point(0,2)],
    [math.Point(0,0),math.Point(1,0),math.Point(2,0)],
    [math.Point(0,0),math.Point(1,0),math.Point(0,1),math.Point(1,1)],
    [math.Point(0,0),math.Point(0,1),math.Point(1,1)],
    [math.Point(0,0),math.Point(1,0),math.Point(2,0),math.Point(1,1)],
    [math.Point(0,0),math.Point(1,0),math.Point(2,0),math.Point(3,0)],
    [math.Point(0,0),math.Point(0,1),math.Point(0,2),math.Point(1,2)],
  ];
  List<int> board = List.filled(64, 0);
  List<int> tray = [];
  int selected = 0;
  int combo = 0;
  int? _dragSlot;
  Offset? _preview;
  @override String get id => 'block_puzzle';
  @override String get title => 'Block Puzzle';
  @override String get instruction => 'Select a piece below, then tap its top-left position on the board. Fill rows or columns to clear them.';
  @override String get environment => 'space';
  @override Color get accent => const Color(0xFFFFCB59);
  @override String get status => 'Select a block • Combo $combo';

  void _deal() {
    tray = List.generate(3, (_) => random.nextInt(shapes.length));
    selected = 0;
    cancelDrag();
  }

  @override void reset() {
    board = List.filled(64, 0);
    score = 0; stage = 1; combo = 0; finished = false; won = false;
    _deal();
  }

  bool canPlace(int shape, int row, int col) {
    if (shape < 0 || shape >= shapes.length) return false;
    return shapes[shape].every((p) {
      final x = col + p.x, y = row + p.y;
      return x >= 0 && x < side && y >= 0 && y < side && board[y * side + x] == 0;
    });
  }

  bool get anyMove {
    for (final shape in tray.where((s) => s >= 0)) {
      for (var r = 0; r < side; r++) {
        for (var c = 0; c < side; c++) {
          if (canPlace(shape, r, c)) return true;
        }
      }
    }
    return false;
  }

  bool place(int slot, int row, int col) {
    if (finished || slot < 0 || slot >= tray.length || !canPlace(tray[slot], row, col)) return false;
    final shape = tray[slot];
    for (final p in shapes[shape]) {
      board[(row + p.y) * side + col + p.x] = shape % arcadePalette.length + 1;
    }
    score += shapes[shape].length;
    final clear = <int>{};
    var lines = 0;
    for (var i = 0; i < side; i++) {
      if (List.generate(side, (j) => board[i * side + j]).every((v) => v > 0)) {
        lines++; clear.addAll(List.generate(side, (j) => i * side + j));
      }
      if (List.generate(side, (j) => board[j * side + i]).every((v) => v > 0)) {
        lines++; clear.addAll(List.generate(side, (j) => j * side + i));
      }
    }
    for (final index in clear) {
      board[index] = 0;
    }
    combo = lines > 0 ? combo + 1 : 0;
    score += lines * 20 * math.max(1, combo);
    stage = 1 + score ~/ 150;
    tray[slot] = -1;
    if (tray.every((v) => v == -1)) {
      _deal();
    } else {
      selected = tray.indexWhere((v) => v >= 0);
    }
    finished = !anyMove;
    return true;
  }

  int _slot(Offset p) => (p.dx / (100 / 3)).floor().clamp(0, 2).toInt();
  @override void tap(Offset p) {
    if (p.dx < 0 || p.dx >= 100 || p.dy < 0 || p.dy >= 100) return;
    if (p.dy >= 78) {
      final i = _slot(p);
      if (tray[i] >= 0) selected = i;
    } else if (p.dx >= 11 && p.dx < 89 && p.dy < 78) {
      place(selected, (p.dy / 9.75).floor(), ((p.dx - 11) / 9.75).floor());
    }
  }
  @override void beginDrag(Offset p) {
    if (p.dy < 78 || p.dy >= 100 || p.dx < 0 || p.dx >= 100) return;
    final slot = _slot(p);
    if (tray[slot] >= 0) { selected = slot; _dragSlot = slot; _preview = p; }
  }
  @override void pointer(Offset p) { if (_dragSlot != null) _preview = p; }
  @override void cancelDrag() { _dragSlot = null; _preview = null; }
  @override void drag(Offset from, Offset to) {
    final slot = _dragSlot;
    if (slot != null && to.dx >= 11 && to.dx < 89 && to.dy >= 0 && to.dy < 78) {
      place(slot, (to.dy / 9.75).floor(), ((to.dx - 11) / 9.75).floor());
    }
    cancelDrag();
  }

  @override String save() => jsonEncode({'board': board, 'tray': tray, 'score': score, 'combo': combo, 'selected': selected});
  @override bool restore(String data) {
    try {
      final json = jsonDecode(data) as Map<String, dynamic>;
      final cells = List<int>.from(json['board'] as List);
      final pieces = List<int>.from(json['tray'] as List);
      final points = json['score'] as int;
      final chain = json['combo'] as int;
      final pick = json['selected'] as int;
      if (cells.length != 64 || cells.any((v) => v < 0 || v > arcadePalette.length) ||
          pieces.length != 3 || pieces.any((v) => v < -1 || v >= shapes.length) ||
          pick < 0 || pick > 2 || pieces[pick] < 0 || points < 0 || chain < 0) {
        return false;
      }
      board = cells; tray = pieces; score = points; combo = chain; selected = pick;
      stage = 1 + score ~/ 150; finished = !anyMove;
      return true;
    } catch (_) { return false; }
  }

  @override void paint(Canvas c) {
    for (var i = 0; i < 64; i++) {
      final rect = Rect.fromLTWH(11 + (i % 8) * 9.75, (i ~/ 8) * 9.75, 9.75, 9.75);
      PixelArt.tile(c, rect, board[i] == 0 ? const Color(0xFF28334D) : arcadePalette[board[i] - 1]);
    }
    final preview = _preview;
    if (preview != null && _dragSlot != null && preview.dx >= 11 && preview.dx < 89 && preview.dy >= 0 && preview.dy < 78) {
      final shape = tray[_dragSlot!];
      final row = (preview.dy / 9.75).floor(), col = ((preview.dx - 11) / 9.75).floor();
      if (shape >= 0) {
        final valid = canPlace(shape, row, col);
        for (final p in shapes[shape]) {
          PixelArt.tile(c, Rect.fromLTWH(11 + (col + p.x) * 9.75, (row + p.y) * 9.75, 9.75, 9.75),
            (valid ? arcadePalette[shape % arcadePalette.length] : Colors.redAccent).withValues(alpha: 0.65), selected: true);
        }
      }
    }
    for (var i = 0; i < tray.length; i++) {
      final shape = tray[i];
      if (shape < 0) continue;
      final origin = Offset(i * 100 / 3 + 4, 82);
      for (final p in shapes[shape]) {
        PixelArt.tile(c, Rect.fromLTWH(origin.dx + p.x * 6, origin.dy + p.y * 5, 6, 5),
            arcadePalette[shape % arcadePalette.length], selected: selected == i);
      }
    }
  }
}
