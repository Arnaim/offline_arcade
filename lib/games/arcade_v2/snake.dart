import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class SnakeEngine extends ArcadeEngine {
  SnakeEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const side = 16;
  List<math.Point<int>> body = [];
  final Set<math.Point<int>> rocks = {};
  math.Point<int> direction = const math.Point(1,0);
  math.Point<int> pending = const math.Point(1,0);
  math.Point<int>? fruit;
  double elapsed = 0;
  @override String get id => 'snake';
  @override String get title => 'Snake';
  @override String get instruction => 'Swipe on the playfield or use the D-pad to steer. Eat fruit, avoid the walls, rocks and your own tail.';
  @override String get environment => 'jungle';
  @override Color get accent => const Color(0xFF49DCA2);
  @override bool get realtime => true;
  @override String get status => 'Length ${body.length} • Jungle zone $stage';
  @override List<String> get controls => const ['↑','←','↓','→'];

  @override void reset() {
    body = const [math.Point(7,8),math.Point(6,8),math.Point(5,8)].toList();
    rocks.clear(); direction = const math.Point(1,0); pending = direction;
    score = 0; stage = 1; elapsed = 0; finished = false; won = false; _spawn();
  }
  void _spawn() {
    final free = [for (var y = 0; y < side; y++) for (var x = 0; x < side; x++)
      if (!body.contains(math.Point(x,y)) && !rocks.contains(math.Point(x,y))) math.Point(x,y)];
    if (free.isEmpty) {
      fruit = null; won = true; finished = true;
    } else {
      fruit = free[random.nextInt(free.length)];
    }
  }
  void turn(math.Point<int> next) {
    if (next.x.abs() + next.y.abs() != 1) return;
    if (next.x != -direction.x || next.y != -direction.y) pending = next;
  }
  @override void command(String label) {
    final d = switch(label) {
      '↑' => const math.Point(0,-1), '↓' => const math.Point(0,1),
      '←' => const math.Point(-1,0), '→' => const math.Point(1,0),
      _ => direction,
    };
    turn(d);
  }
  @override void drag(Offset from, Offset to) {
    final delta = to - from;
    if (delta.distance < 3) return;
    if (delta.dx.abs() > delta.dy.abs()) {
      turn(math.Point(delta.dx > 0 ? 1 : -1, 0));
    } else {
      turn(math.Point(0, delta.dy > 0 ? 1 : -1));
    }
  }
  void step() {
    if (finished) return;
    direction = pending;
    final head = body.first + direction;
    final eating = head == fruit;
    if (head.x < 0 || head.y < 0 || head.x >= side || head.y >= side ||
        rocks.contains(head) || (eating ? body : body.take(body.length - 1)).contains(head)) {
      finished = true; return;
    }
    body.insert(0, head);
    if (eating) {
      score += 10;
      final nextStage = 1 + score ~/ 50;
      if (nextStage > stage) {
        stage = nextStage;
        final candidates = [
          for (var y = 1; y < side - 1; y++) for (var x = 1; x < side - 1; x++)
            if (!body.contains(math.Point(x,y)) && !rocks.contains(math.Point(x,y)) &&
                (x - head.x).abs() + (y - head.y).abs() > 4) math.Point(x,y),
        ];
        if (candidates.isNotEmpty && rocks.length < 12) rocks.add(candidates[random.nextInt(candidates.length)]);
      }
      _spawn();
    } else {
      body.removeLast();
    }
  }
  @override void tick(double seconds) {
    elapsed += seconds;
    final interval = math.max(0.075, 0.21 - (stage - 1) * 0.016);
    while (elapsed >= interval && !finished) {
      elapsed -= interval; step();
    }
  }
  @override void paint(Canvas c) {
    for (var y = 0; y < side; y++) {
      for (var x = 0; x < side; x++) {
        if ((x+y).isEven) PixelArt.rect(c, PixelArt.cell(y,x,side,side), const Color(0xFF174038));
      }
    }
    for (final rock in rocks) {
      PixelArt.tile(c, PixelArt.cell(rock.y,rock.x,side,side), const Color(0xFF697C78));
    }
    if (fruit != null) {
      final r = PixelArt.cell(fruit!.y,fruit!.x,side,side);
      PixelArt.orb(c,r.center,r.width*0.46,const Color(0xFFFF626C));
      PixelArt.rect(c,Rect.fromLTWH(r.center.dx,r.top,1.4,1.3),accent);
    }
    for (var i = body.length-1; i >= 0; i--) {
      final p = body[i];
      final r = PixelArt.cell(p.y,p.x,side,side,inset:0.25);
      PixelArt.tile(c,r,i==0?const Color(0xFFB6F87D):const Color(0xFF3BBD77));
      if (i==0) {
        PixelArt.rect(c,Rect.fromLTWH(r.left+1,r.top+1,1.2,1.2),const Color(0xFF102D29));
        PixelArt.rect(c,Rect.fromLTWH(r.right-2.2,r.top+1,1.2,1.2),const Color(0xFF102D29));
      }
    }
  }
}
