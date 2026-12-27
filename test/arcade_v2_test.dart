import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/arcade_v2/block_puzzle.dart';
import 'package:offline_games/games/arcade_v2/minesweeper.dart';
import 'package:offline_games/games/arcade_v2/color_sort.dart';
import 'package:offline_games/games/arcade_v2/snake.dart';
import 'package:offline_games/games/arcade_v2/brick_breaker.dart';
import 'package:offline_games/games/arcade_v2/bubble_shooter.dart';
import 'package:offline_games/games/arcade_v2/simon_says.dart';
import 'package:offline_games/games/arcade_v2/maze_escape.dart';
import 'package:offline_games/games/arcade_v2/tower_stack.dart';

void main() {
  test('block puzzle clears a complete line and saves state', () {
    final g=BlockPuzzleEngine(random:math.Random(1))..reset();
    g.board.setRange(0,7,List.filled(7,1));
    g.tray=[0,1,2];
    expect(g.place(0,0,7),isTrue);
    expect(g.board.take(8).every((v)=>v==0),isTrue);
    expect(g.score,21);
    final other=BlockPuzzleEngine()..reset();
    expect(other.restore(g.save()),isTrue);
    expect(other.board,g.board);
    expect(other.score,g.score);
  });
  test('minesweeper first reveal and adjacent squares are safe', () {
    final g=MinesweeperEngine(random:math.Random(2))..reset();
    g.reveal(27);
    expect(g.mines.length,g.mineCount);
    expect(g.mines.contains(27),isFalse);
    expect(g.neighbors(27).any(g.mines.contains),isFalse);
    expect(g.revealed.contains(27),isTrue);
  });
  test('minesweeper wins after every safe cell is opened', () {
    final g=MinesweeperEngine(random:math.Random(3))..reset();
    g.reveal(0);
    for(var i=0;i<g.side*g.side;i++){
      if(!g.mines.contains(i))g.reveal(i);
    }
    expect(g.finished,isTrue);
    expect(g.won,isTrue);
  });
  test('color sort conserves liquid and supports undo', () {
    final g=ColorSortEngine(random:math.Random(4))..reset();
    expect(g.tubes.expand((t)=>t).length,g.colors*4);
    expect(g.solved,isFalse);
    g.tubes=[[0,1],[1],[0],[],[]];
    final before=g.tubes.map((t)=>[...t]).toList();
    expect(g.pour(0,1),isTrue);
    g.command('Undo');
    expect(g.tubes,before);
  });
  test('long press flags without revealing a mine', () {
    final g=MinesweeperEngine()..reset();
    g.longPress(const Offset(15,15));
    expect(g.flags.length,1);
    expect(g.generated,isFalse);
    g.longPress(const Offset(15,15));
    expect(g.flags,isEmpty);
  });
  test('snake grows, does not reverse and detects wall collision', () {
    final g=SnakeEngine(random:math.Random(5))..reset();
    g.fruit=const math.Point(8,8);
    g.turn(const math.Point(-1,0));
    g.step();
    expect(g.body.first,const math.Point(8,8));
    expect(g.body.length,4);
    expect(g.score,10);
    g.body=[const math.Point(15,8),const math.Point(14,8)];
    g.step();
    expect(g.finished,isTrue);
  });
  test('brick breaker launches and loses a life when missing the paddle', () {
    final g=BrickBreakerEngine(random:math.Random(6))..reset();
    g.command('Launch');
    expect(g.launched,isTrue);
    g.ball=const Offset(1,101.9);
    g.velocity=const Offset(0,40);
    g.tick(0.05);
    expect(g.lives,2);
    expect(g.launched,isFalse);
  });
  test('bubble shooter clears a connected group of three', () {
    final g=BubbleShooterEngine(random:math.Random(7))..reset();
    g.grid=List.filled(90,-1);
    g.grid[3]=0;g.grid[4]=0;g.grid[8]=1;
    g.loaded=0;
    g.tap(const Offset(43,0));
    for(var i=0;i<250&&g.shot!=null;i++){g.tick(0.02);}
    expect(g.score,greaterThanOrEqualTo(30));
  });
  test('simon grows sequence after correct replay and ends on wrong input', () {
    final g=SimonSaysEngine(random:math.Random(8))..reset();
    for(var i=0;i<200&&g.showing;i++){g.tick(0.02);}
    g.select(g.sequence.first);
    expect(g.stage,2);
    expect(g.sequence.length,2);
    for(var i=0;i<300&&g.showing;i++){g.tick(0.02);}
    g.select((g.sequence.first+1)%4);
    expect(g.finished,isTrue);
  });
  test('maze always has a connected route to the exit', () {
    for(var seed=0;seed<20;seed++){
      final g=MazeEscapeEngine(random:math.Random(seed))..reset();
      final seen=<int>{g.player};final todo=[g.player];
      while(todo.isNotEmpty){
        final i=todo.removeLast();
        for(final n in [i-1,i+1,i-g.side,i+g.side]){
          if(n>=0&&n<g.walls.length&&!g.walls[n]&&seen.add(n))todo.add(n);
        }
      }
      expect(seen.contains(g.exit),isTrue);
    }
  });
  test('tower rewards perfect alignment and ends on a miss', () {
    final g=TowerStackEngine()..reset();
    g.movingX=g.floors.last.$1;g.drop();
    expect(g.perfect,1);
    expect(g.score,25);
    g.floors.add((0,10));g.movingWidth=10;g.movingX=90;g.drop();
    expect(g.finished,isTrue);
  });
}
