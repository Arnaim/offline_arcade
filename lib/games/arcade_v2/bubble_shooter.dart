import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class BubbleShooterEngine extends ArcadeEngine {
  BubbleShooterEngine({math.Random? random}) : random = random ?? math.Random();
  final math.Random random;
  static const cols=9, rows=10;
  static const radius=4.7;
  List<int> grid=[];
  int loaded=0, next=0, misses=0;
  Offset? shot;
  Offset velocity=Offset.zero;
  Offset aim=const Offset(50,25);
  @override String get id=>'bubble_shooter';
  @override String get title=>'Bubble Shooter';
  @override String get instruction=>'Aim and tap to shoot. Connect three or more matching bubbles. Bank shots off the side walls and drop unsupported clusters.';
  @override String get environment=>'space';
  @override Color get accent=>const Color(0xFFF084C8);
  @override bool get realtime=>true;
  @override String get status=>'Shots until descent ${5-misses} • Match 3';
  Offset center(int i) => Offset(8+(i%cols)*10.0+(i~/cols).isOdd.toIntShift(), 6+(i~/cols)*8.7);
  int get colors=>math.min(3+stage,6);

  void _build() {
    grid=List.generate(rows*cols,(i)=>i~/cols<3+stage?random.nextInt(colors):-1);
    loaded=_randomColor();next=_randomColor();misses=0;shot=null;
  }
  int _randomColor() {
    final available=grid.where((v)=>v>=0).toSet().toList();
    return available.isEmpty?0:available[random.nextInt(available.length)];
  }
  @override void reset() {
    score=0;stage=1;finished=false;won=false;aim=const Offset(50,25);_build();
  }
  List<int> neighbors(int i) {
    final p=center(i);
    return [for(var j=0;j<grid.length;j++) if(j!=i && (center(j)-p).distance<10.4) j];
  }
  Set<int> _cluster(int i) {
    final color=grid[i];final found=<int>{i};final todo=[i];
    while(todo.isNotEmpty) {
      for(final n in neighbors(todo.removeLast())) {
        if(grid[n]==color && found.add(n)) todo.add(n);
      }
    }
    return found;
  }
  void _dropFloating() {
    final anchored=<int>{for(var i=0;i<cols;i++) if(grid[i]>=0) i};
    final todo=anchored.toList();
    while(todo.isNotEmpty) {
      for(final n in neighbors(todo.removeLast())) {
        if(grid[n]>=0 && anchored.add(n)) todo.add(n);
      }
    }
    for(var i=0;i<grid.length;i++) {
      if(grid[i]>=0 && !anchored.contains(i)) {grid[i]=-1;score+=15;}
    }
  }
  @override void pointer(Offset p) {if(shot==null && p.dy<91) aim=p;}
  @override void drag(Offset from,Offset to)=>tap(to);
  @override void tap(Offset p) {
    if(finished || shot!=null || p.dy>=92)return;
    aim=p;
    final d=p-const Offset(50,95);
    final safe=Offset(d.dx,math.min(-12.0,d.dy));
    velocity=safe/safe.distance*75;
    shot=const Offset(50,91);
  }
  void _land(Offset p) {
    final open=[for(var i=0;i<grid.length;i++) if(grid[i]<0 && (i<cols || neighbors(i).any((n)=>grid[n]>=0))) i]
      ..sort((a,b)=>(center(a)-p).distance.compareTo((center(b)-p).distance));
    shot=null;
    if(open.isEmpty || (center(open.first)-p).distance>20) {finished=true;return;}
    final i=open.first;grid[i]=loaded;
    final matched=_cluster(i);
    if(matched.length>=3) {
      for(final n in matched) {grid[n]=-1;score+=10;}
      _dropFloating();misses=0;
    } else {
      misses++;
      if(misses>=5) {
        if(grid.skip((rows-1)*cols).any((v)=>v>=0)) {finished=true;return;}
        grid=[...List.generate(cols,(_)=>random.nextInt(colors)),...grid.take((rows-1)*cols)];misses=0;
      }
    }
    if(grid.every((v)=>v<0)) {
      score+=100;
      if(stage>=3) {finished=true;won=true;return;}
      stage++;_build();return;
    }
    if(grid.skip((rows-1)*cols).any((v)=>v>=0)) {finished=true;return;}
    loaded=grid.contains(next)?next:_randomColor();next=_randomColor();
  }
  @override void tick(double seconds) {
    if(shot==null || finished)return;
    final steps=math.max(1,(seconds/0.007).ceil());
    for(var i=0;i<steps && shot!=null && !finished;i++) {
      var p=shot!+velocity*(seconds/steps);
      if(p.dx<radius || p.dx>100-radius) {
        p=Offset(p.dx.clamp(radius,100-radius).toDouble(),p.dy);velocity=Offset(-velocity.dx,velocity.dy);
      }
      shot=p;
      if(p.dy<=6 || List.generate(grid.length,(j)=>j).any((j)=>grid[j]>=0&&(center(j)-p).distance<=radius*1.93)) _land(p);
    }
  }
  @override void paint(Canvas c) {
    for(var i=0;i<grid.length;i++) {
      if(grid[i]>=0) {
        PixelArt.orb(c,center(i),radius,arcadePalette[grid[i]]);
        PixelArt.label(c,arcadeColorMarks[grid[i]],center(i),size:3.7,color:const Color(0xFF151A32));
      }
    }
    if(shot==null) {
      final d=aim-const Offset(50,95);final safe=Offset(d.dx,math.min(-12.0,d.dy));final unit=safe/safe.distance;
      for(var i=1;i<=9;i++) {
        var p=const Offset(50,95)+unit*i.toDouble()*4;
        var x=p.dx;
        while(x<radius || x>100-radius) {x=x<radius?2*radius-x:2*(100-radius)-x;}
        p=Offset(x,p.dy);PixelArt.orb(c,p,0.5,const Color(0xFF91A6D2));
      }
    }
    PixelArt.orb(c,shot??const Offset(50,95),radius,arcadePalette[loaded]);
    PixelArt.label(c,arcadeColorMarks[loaded],shot??const Offset(50,95),size:3.7,color:const Color(0xFF151A32));
    PixelArt.orb(c,const Offset(66,95),3,arcadePalette[next]);
    PixelArt.label(c,arcadeColorMarks[next],const Offset(66,95),size:2.6,color:const Color(0xFF151A32));
    PixelArt.label(c,'NEXT',const Offset(77,95),size:3);
  }
}

extension on bool {
  double toIntShift()=>this?4.5:0;
}
