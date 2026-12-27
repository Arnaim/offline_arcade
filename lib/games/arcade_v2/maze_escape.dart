import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class MazeEscapeEngine extends ArcadeEngine {
  MazeEscapeEngine({math.Random? random, this.zen = false}) : random = random ?? math.Random();
  final math.Random random;
  final bool zen;
  int side=11;
  List<bool> walls=[];
  int player=0, exit=0, steps=0;
  final Set<int> gems={};
  double remaining=0;
  @override String get id=>'maze_escape';
  @override String get title=>'Maze Escape';
  @override String get instruction=>zen ? 'Explore at your own pace. Swipe or use the arrows to find gems and the exit.' : 'Swipe or use the arrows to navigate the dungeon. Collect gems and reach the exit before time runs out.';
  @override String get environment=>'dungeon';
  @override Color get accent=>const Color(0xFFFFCB59);
  @override bool get realtime=>!zen;
  @override String get status=>'${zen ? "ZEN" : "Time ${remaining.ceil()}s"} • Gems ${gems.length} • Steps $steps';
  @override List<String> get controls=>const ['↑','←','↓','→'];

  @override void reset() {
    score=0;stage=1;finished=false;won=false;_generate();
  }
  void _generate() {
    side=math.min(9+stage*2,21);
    walls=List.filled(side*side,true);
    player=side+1;exit=(side-2)*side+side-2;steps=0;gems.clear();
    walls[player]=false;
    final stack=[player];
    while(stack.isNotEmpty) {
      final i=stack.last,y=i~/side,x=i%side;
      final choices=<int>[];
      for(final d in const [math.Point(2,0),math.Point(-2,0),math.Point(0,2),math.Point(0,-2)]) {
        final nx=x+d.x,ny=y+d.y;
        if(nx>0&&ny>0&&nx<side-1&&ny<side-1&&walls[ny*side+nx]) choices.add(ny*side+nx);
      }
      if(choices.isEmpty) {stack.removeLast();continue;}
      final next=choices[random.nextInt(choices.length)];
      walls[(i+next)~/2]=false;walls[next]=false;stack.add(next);
    }
    final paths=[for(var i=0;i<walls.length;i++)if(!walls[i]&&i!=player&&i!=exit)i]..shuffle(random);
    gems.addAll(paths.take(stage+2));
    remaining=45+stage*12.0;
  }
  bool move(int dx,int dy) {
    if(finished || dx.abs()+dy.abs()!=1)return false;
    final x=player%side+dx,y=player~/side+dy;
    if(x<0||y<0||x>=side||y>=side||walls[y*side+x])return false;
    player=y*side+x;steps++;
    if(gems.remove(player))score+=15;
    if(player==exit) {
      score+=100*stage+(zen ? 0 : remaining.ceil());
      if(stage>=5){finished=true;won=true;}else{stage++;_generate();}
    }
    return true;
  }
  @override void command(String label) {
    switch(label) {
      case '↑':move(0,-1);
      case '↓':move(0,1);
      case '←':move(-1,0);
      case '→':move(1,0);
    }
  }
  @override void drag(Offset from,Offset to) {
    final d=to-from;if(d.distance<2)return;
    if(d.dx.abs()>d.dy.abs()){move(d.dx>0?1:-1,0);}else{move(0,d.dy>0?1:-1);}
  }
  @override void tap(Offset p) {
    if(p.dx<0||p.dy<0||p.dx>=100||p.dy>=100)return;
    final x=(p.dx*side/100).floor(),y=(p.dy*side/100).floor();
    move(x-player%side,y-player~/side);
  }
  @override void tick(double seconds) {
    if (zen) return;
    remaining=math.max(0.0,remaining-seconds);if(remaining==0)finished=true;
  }
  @override void paint(Canvas c) {
    for(var i=0;i<walls.length;i++) {
      final r=PixelArt.cell(i~/side,i%side,side,side);
      if(walls[i]) {
        PixelArt.tile(c,r,const Color(0xFF514664));
      } else {
        PixelArt.rect(c,r,i.isEven?const Color(0xFF1E2036):const Color(0xFF262840));
      }
      if(gems.contains(i)) {
        final q=r.center,w=r.width*0.31;
        final path=Path()..moveTo(q.dx,q.dy-w)..lineTo(q.dx+w,q.dy)..lineTo(q.dx,q.dy+w)..lineTo(q.dx-w,q.dy)..close();
        c.drawPath(path,Paint()..color=const Color(0xFF61EBD5));
      }
      if(i==exit) {
        PixelArt.tile(c,r.deflate(r.width*0.12),accent);
        PixelArt.rect(c,r.deflate(r.width*0.29),const Color(0xFF483522));
      }
      if(i==player) {
        PixelArt.tile(c,r.deflate(r.width*0.15),const Color(0xFFFFA958));
        PixelArt.rect(c,Rect.fromLTWH(r.left+r.width*0.27,r.top+r.height*0.29,r.width*0.46,r.height*0.17),const Color(0xFF151A32));
      }
    }
  }
}
