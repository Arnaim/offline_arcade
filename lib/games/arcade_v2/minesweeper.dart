import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class MinesweeperEngine extends ArcadeEngine {
  MinesweeperEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  int difficulty = 0;
  int get side => [8, 10, 12][difficulty];
  int get mineCount => [10, 18, 30][difficulty];
  final Set<int> mines = {}, revealed = {}, flags = {};
  bool generated = false, flagMode = false;
  int? exploded;
  @override String get id => 'minesweeper';
  @override String get title => 'Minesweeper';
  @override String get instruction => 'Reveal every safe square. Numbers tell you how many adjacent mines there are. Long-press a square or use Flag mode to mark mines.';
  @override String get environment => 'mine';
  @override Color get accent => const Color(0xFFF084C8);
  @override String get status => 'Mines $mineCount • Flags ${flags.length} • ${flagMode ? "Flag" : "Reveal"} mode';
  @override List<String> get controls => [flagMode ? 'Reveal mode' : 'Flag mode', if (!generated) ...['Easy','Medium','Hard']];

  @override void reset() {
    mines.clear(); revealed.clear(); flags.clear();
    generated = false; flagMode = false; exploded = null;
    score = 0; stage = difficulty + 1; finished = false; won = false;
  }
  List<int> neighbors(int i) {
    final r = i ~/ side, col = i % side;
    return [
      for (var y = math.max(0, r - 1); y <= math.min(side - 1, r + 1); y++)
        for (var x = math.max(0, col - 1); x <= math.min(side - 1, col + 1); x++)
          if (y != r || x != col) y * side + x,
    ];
  }
  int adjacent(int i) => neighbors(i).where(mines.contains).length;
  void _generate(int first) {
    final safe = {first, ...neighbors(first)};
    final candidates = List.generate(side * side, (i) => i).where((i) => !safe.contains(i)).toList()..shuffle(random);
    mines.addAll(candidates.take(mineCount));
    generated = true;
  }
  void reveal(int i) {
    if (finished || i < 0 || i >= side * side || flags.contains(i) || revealed.contains(i)) return;
    if (!generated) _generate(i);
    if (mines.contains(i)) {
      exploded = i; finished = true; return;
    }
    final pending = <int>[i];
    while (pending.isNotEmpty) {
      final next = pending.removeLast();
      if (flags.contains(next) || mines.contains(next) || !revealed.add(next)) continue;
      if (adjacent(next) == 0) pending.addAll(neighbors(next));
    }
    score = revealed.length * (difficulty + 1);
    if (revealed.length == side * side - mineCount) {
      won = true; finished = true; score += 100 * (difficulty + 1);
    }
  }
  @override void tap(Offset p) {
    if (finished || p.dx < 0 || p.dx >= 100 || p.dy < 0 || p.dy >= 100) return;
    final i = (p.dy * side / 100).floor() * side + (p.dx * side / 100).floor();
    if (flagMode) {
      if (!revealed.contains(i) && !flags.remove(i) && flags.length < mineCount) flags.add(i);
    } else {
      reveal(i);
    }
  }
  @override void longPress(Offset p) {
    if (finished || p.dx < 0 || p.dx >= 100 || p.dy < 0 || p.dy >= 100) return;
    final i = (p.dy * side / 100).floor() * side + (p.dx * side / 100).floor();
    if (!revealed.contains(i) && !flags.remove(i) && flags.length < mineCount) flags.add(i);
  }
  @override void command(String label) {
    if (label.endsWith('mode')) {
      flagMode = !flagMode;
    } else if (!generated && ['Easy','Medium','Hard'].contains(label)) {
      difficulty = ['Easy','Medium','Hard'].indexOf(label);
      reset();
    }
  }
  @override List<BoardTarget> get semanticTargets => [
    for(var i=0;i<side*side;i++) BoardTarget(PixelArt.cell(i~/side,i%side,side,side),
      'Row ${i~/side+1}, column ${i%side+1}: ${flags.contains(i)?"flagged":revealed.contains(i)?"${adjacent(i)} nearby mines":"hidden"}',longPress:true,selected:flags.contains(i)),
  ];
  @override void paint(Canvas c) {
    for (var i = 0; i < side * side; i++) {
      final r = PixelArt.cell(i ~/ side, i % side, side, side);
      final open = revealed.contains(i);
      PixelArt.tile(c, r, open ? const Color(0xFF54616E) : const Color(0xFF87959D));
      if ((finished && mines.contains(i))) {
        PixelArt.orb(c, r.center, r.width * 0.29, i == exploded ? arcadePalette[0] : const Color(0xFF20212C));
        PixelArt.label(c, '*', r.center, size: r.width * 0.5);
      } else if (flags.contains(i)) {
        PixelArt.rect(c, Rect.fromLTWH(r.center.dx - r.width * 0.13, r.top + r.height * 0.2, r.width * 0.10, r.height * 0.58), Colors.white);
        PixelArt.rect(c, Rect.fromLTWH(r.center.dx, r.top + r.height * 0.2, r.width * 0.3, r.height * 0.26), arcadePalette[0]);
      } else if (open && adjacent(i) > 0) {
        PixelArt.label(c, '${adjacent(i)}', r.center, size: r.width * 0.52,
          color: arcadePalette[(adjacent(i) - 1) % arcadePalette.length]);
      }
    }
  }
}
