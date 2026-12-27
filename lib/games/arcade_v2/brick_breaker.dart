import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class BrickBreakerEngine extends ArcadeEngine {
  BrickBreakerEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  List<int> bricks = [];
  double paddle = 50, width = 25, boost = 0;
  Offset ball = const Offset(50,82);
  Offset velocity = const Offset(25,-52);
  int lives = 3;
  bool launched = false;
  @override String get id => 'brick_breaker';
  @override String get title => 'Brick Breaker';
  @override String get instruction => 'Tap to launch, drag to move your ship, and keep the ball in play. Clear all bricks to advance.';
  @override String get environment => 'space';
  @override Color get accent => const Color(0xFF61A8FF);
  @override bool get realtime => true;
  @override String get status => 'Shields $lives • ${launched ? "Clear the bricks" : "Tap to launch"}';
  @override List<String> get controls => const ['←','Launch','→'];

  void _build() {
    bricks = List.generate(40, (i) => stage > 1 && (i + stage) % 5 == 0 ? 2 : 1);
    _serve();
  }
  void _serve() {
    launched = false; ball = Offset(paddle, 85); velocity = Offset(random.nextBool() ? 24 : -24, -48 - stage * 4.0);
  }
  @override void reset() {
    score = 0; stage = 1; lives = 3; finished = false; won = false;
    paddle = 50; width = 25; boost = 0; _build();
  }
  Rect brickRect(int i) => Rect.fromLTWH(4 + (i % 8) * 11.5, 7 + (i ~/ 8) * 6.5, 11, 6);
  void _movePaddle(double x) {
    paddle = x.clamp(width / 2, 100 - width / 2).toDouble();
    if (!launched) ball = Offset(paddle,85);
  }
  @override void beginDrag(Offset p) => _movePaddle(p.dx);
  @override void pointer(Offset p) => _movePaddle(p.dx);
  @override void drag(Offset from, Offset to) => _movePaddle(to.dx);
  @override void tap(Offset p) { _movePaddle(p.dx); launched = true; }
  @override void command(String label) {
    if (label == 'Launch') {
      launched = true;
    } else {
      _movePaddle(paddle + (label == '←' ? -9 : 9));
    }
  }
  @override void tick(double seconds) {
    if (finished) return;
    if (boost > 0) {
      boost = math.max(0.0,boost-seconds);
      if (boost == 0) { width = 25; _movePaddle(paddle); }
    }
    if (!launched) return;
    // Small substeps prevent tunnelling through thin bricks and paddle.
    final count = math.max(1,(seconds/0.006).ceil());
    final dt = seconds/count;
    for (var j=0;j<count && launched && !finished;j++) {
      final previous = ball;
      ball += velocity*dt;
      if (ball.dx < 1.6 || ball.dx > 98.4) {
        ball = Offset(ball.dx.clamp(1.6,98.4).toDouble(),ball.dy);
        velocity = Offset(-velocity.dx,velocity.dy);
      }
      if (ball.dy < 1.6) {
        ball = Offset(ball.dx,1.6); velocity = Offset(velocity.dx,velocity.dy.abs());
      }
      if (velocity.dy>0 && previous.dy<=88.4 && ball.dy>=88.4 && (ball.dx-paddle).abs() <= width/2+1.6) {
        final ratio = ((ball.dx-paddle)/(width/2)).clamp(-1.0,1.0).toDouble();
        ball = Offset(ball.dx,88.4);
        velocity = Offset(ratio*48,-math.max(38.0,velocity.dy.abs()));
      }
      for (var i=0;i<bricks.length;i++) {
        if (bricks[i]==0) continue;
        final rect=brickRect(i).inflate(1.6);
        if (!rect.contains(ball)) continue;
        bricks[i]--; score+=10;
        if (previous.dx<rect.left || previous.dx>rect.right) {
          velocity=Offset(-velocity.dx,velocity.dy);
        } else {
          velocity=Offset(velocity.dx,-velocity.dy);
        }
        ball=previous;
        if (bricks[i]==0 && (i+stage)%11==0) { width=35; boost=12; _movePaddle(paddle); }
        break;
      }
      if (bricks.every((v)=>v==0)) {
        score+=100; stage++;
        if (stage>4) { stage=4; won=true; finished=true; }
        else { _build(); }
      } else if (ball.dy>102) {
        lives--;
        if (lives<=0) { finished=true; } else { _serve(); }
      }
    }
  }
  @override void paint(Canvas c) {
    for (var i=0;i<bricks.length;i++) {
      if (bricks[i]>0) {
        PixelArt.tile(c,brickRect(i),arcadePalette[(i~/8+stage)%arcadePalette.length]);
        if (bricks[i]>1) PixelArt.label(c,'2',brickRect(i).center,size:3);
      }
    }
    PixelArt.tile(c,Rect.fromLTWH(paddle-width/2,90,width,5),boost>0?arcadePalette[3]:accent);
    PixelArt.rect(c,Rect.fromLTWH(paddle-3,88.8,6,1.2),Colors.white);
    PixelArt.orb(c,ball,1.6,Colors.white);
  }
}
