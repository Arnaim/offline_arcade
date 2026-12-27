import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class ColorSortEngine extends ArcadeEngine {
  ColorSortEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const capacity = 4;
  List<List<int>> tubes = [];
  final List<List<List<int>>> history = [];
  int? selected;
  int moves = 0;
  int get colors => math.min(3 + stage, 6);
  @override String get id => 'color_sort';
  @override String get title => 'Color Sort';
  @override String get instruction => 'Tap a potion bottle, then a matching or empty bottle. Sort each color into its own full bottle. Undo is available.';
  @override String get environment => 'lab';
  @override Color get accent => const Color(0xFF49DCA2);
  @override String get status => 'Potion lab • Moves $moves';
  @override List<String> get controls => const ['Undo'];
  bool get solved => tubes.every((t) => t.isEmpty || (t.length == capacity && t.every((v) => v == t.first)));
  List<List<int>> _copy() => tubes.map((t) => [...t]).toList();

  void _generate() {
    // Reverse legal single-unit pours starting from a solved state.
    // Each inverse move is legal, so a solution always exists.
    for (var attempt = 0; attempt < 20; attempt++) {
      tubes = [for (var i = 0; i < colors; i++) List<int>.filled(capacity, i, growable: true), [], []];
      for (var step = 0; step < 80 + stage * 20; step++) {
        final options = <(int,int)>[];
        for (var i = 0; i < tubes.length; i++) {
          final a = tubes[i];
          if (a.isEmpty || (a.length > 1 && a[a.length - 2] != a.last)) continue;
          for (var j = 0; j < tubes.length; j++) {
            if (i != j && tubes[j].length < capacity) options.add((i,j));
          }
        }
        if (options.isEmpty) break;
        final move = options[random.nextInt(options.length)];
        tubes[move.$2].add(tubes[move.$1].removeLast());
      }
      if (!solved && tubes.any((t) => t.toSet().length > 1)) break;
    }
    if (solved || !tubes.any((t) => t.toSet().length > 1)) {
      // A known-solvable mixed fallback with two spare bottles.
      tubes = [for (var i = 0; i < colors; i++) List<int>.filled(capacity, i, growable: true), [], []];
      tubes[colors].add(tubes[0].removeLast());
      tubes[0].add(tubes[1].removeLast());
    }
    history.clear(); selected = null; moves = 0;
  }
  @override void reset() {
    score = 0; stage = 1; finished = false; won = false; _generate();
  }
  bool pour(int from, int to) {
    if (finished || from == to || from < 0 || to < 0 || from >= tubes.length || to >= tubes.length) return false;
    final a = tubes[from], b = tubes[to];
    if (a.isEmpty || b.length >= capacity || (b.isNotEmpty && b.last != a.last)) return false;
    history.add(_copy());
    b.add(a.removeLast());
    moves++;
    if (solved) {
      score += math.max(50, 400 * stage - moves * 2);
      if (stage >= 3) {
        finished = true; won = true;
      } else {
        stage++; _generate();
      }
    }
    return true;
  }
  @override void command(String label) {
    if (label == 'Undo' && history.isNotEmpty && !finished) {
      tubes = history.removeLast(); moves = math.max(0, moves - 1); selected = null;
    }
  }
  Rect _bottle(int i) => Rect.fromLTWH(5 + (i % 4) * 24.0, 8 + (i ~/ 4) * 45.0, 18, 36);
  @override void tap(Offset p) {
    for (var i = 0; i < tubes.length; i++) {
      if (!_bottle(i).inflate(2).contains(p)) continue;
      if (selected == i) { selected = null; return; }
      if (selected != null && pour(selected!, i)) { selected = null; return; }
      selected = tubes[i].isEmpty ? null : i;
      return;
    }
  }
  @override List<BoardTarget> get semanticTargets => [
    for(var i=0;i<tubes.length;i++) BoardTarget(_bottle(i),
      'Bottle ${i+1}: ${tubes[i].isEmpty?"empty":tubes[i].reversed.map((v)=>arcadeColorNames[v]).join(", ")}',selected:selected==i),
  ];
  @override void paint(Canvas c) {
    for (var i = 0; i < tubes.length; i++) {
      final r = _bottle(i);
      final outline = selected == i ? const Color(0xFFFFCB59) : const Color(0xFF9BCACD);
      PixelArt.rect(c, r, outline);
      PixelArt.rect(c, r.deflate(1.4), const Color(0xFF0B1D29));
      for (var j = 0; j < tubes[i].length; j++) {
        final liquid = Rect.fromLTWH(r.left + 2, r.bottom - 2 - (j + 1) * 8, r.width - 4, 8);
        PixelArt.tile(c, liquid, arcadePalette[tubes[i][j]]);
        PixelArt.label(c,arcadeColorMarks[tubes[i][j]],liquid.center,size:4,color:const Color(0xFF151A32));
      }
      PixelArt.rect(c, Rect.fromLTWH(r.left + 3, r.top + 2, 1, r.height - 4), Colors.white.withValues(alpha: 0.22));
      PixelArt.label(c, '${i + 1}', Offset(r.center.dx, r.bottom + 3), size: 3);
    }
  }
}
