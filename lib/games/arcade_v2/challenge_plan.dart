import 'dart:math';
import 'arcade_engine.dart';
import 'block_puzzle.dart';
import 'brick_breaker.dart';
import 'bubble_shooter.dart';
import 'color_sort.dart';
import 'maze_escape.dart';
import 'minesweeper.dart';
import 'simon_says.dart';
import 'snake.dart';
import 'tower_stack.dart';

class GameTrial {
  const GameTrial(this.id,this.title,this.goal,this.seed);
  final String id,title;
  final int goal,seed;

  ArcadeEngine create() {
    final r = Random(seed);
    return switch(id) {
      'snake'=>SnakeEngine(random:r),
      'block_puzzle'=>BlockPuzzleEngine(random:r),
      'brick_breaker'=>BrickBreakerEngine(random:r),
      'minesweeper'=>MinesweeperEngine(random:r),
      'color_sort'=>ColorSortEngine(random:r),
      'bubble_shooter'=>BubbleShooterEngine(random:r),
      'simon_says'=>SimonSaysEngine(random:r),
      'maze_escape'=>MazeEscapeEngine(random:r),
      'tower_stack'=>TowerStackEngine(),
      _=>throw ArgumentError.value(id),
    };
  }
}

const _trials = [
  ('snake','Snake',30),('block_puzzle','Block Puzzle',50),
  ('brick_breaker','Brick Breaker',80),('minesweeper','Minesweeper',20),
  ('color_sort','Color Sort',100),('bubble_shooter','Bubble Shooter',30),
  ('simon_says','Simon Says',30),('maze_escape','Maze Escape',45),
  ('tower_stack','Tower Stack',50),
];

int seedForDay(DateTime day)=>day.year*10000+day.month*100+day.day;
GameTrial dailyTrial(DateTime day) {
  final seed=seedForDay(day);
  final i=Random(seed).nextInt(_trials.length);
  final t=_trials[i];
  return GameTrial(t.$1,t.$2,t.$3,seed);
}
List<GameTrial> marathonTrials(int seed) {
  final r=Random(seed);
  final order=[..._trials]..shuffle(r);
  return [for(final t in order.take(3)) GameTrial(t.$1,t.$2,t.$3,r.nextInt(1<<30))];
}
