import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class TowerStackEngine extends ArcadeEngine {
  final List<(double,double)> floors=[];
  double movingX=0, movingWidth=55, direction=1;
  int perfect=0;
  @override String get id=>'tower_stack';
  @override String get title=>'Tower Stack';
  @override String get instruction=>'Tap when the moving floor lines up with the tower. Perfect placements keep the full width. Missing the tower ends the run.';
  @override String get environment=>'city';
  @override Color get accent=>const Color(0xFFFFCB59);
  @override bool get realtime=>true;
  @override String get status=>'Floors ${floors.length-1} • Perfect $perfect';
  @override List<String> get controls=>const ['Drop'];

  @override void reset() {
    score=0;stage=1;finished=false;won=false;perfect=0;floors.clear();floors.add((22.5,55));
    movingWidth=55;movingX=0;direction=1;
  }
  @override void tick(double seconds) {
    if(finished)return;
    final speed=math.min(115.0,34+stage*5.0);
    movingX+=direction*speed*seconds;
    if(movingX<0){movingX=-movingX;direction=1;}
    if(movingX+movingWidth>100){movingX=math.max(0.0,2*(100-movingWidth)-movingX);direction=-1;}
  }
  void drop() {
    if(finished)return;
    final last=floors.last;
    final left=math.max(last.$1,movingX),right=math.min(last.$1+last.$2,movingX+movingWidth);
    if(right-left<0.7){finished=true;return;}
    final precise=(movingX-last.$1).abs()<1.3;
    final floor=precise?last:(left,right-left);
    floors.add(floor);
    if(precise)perfect++;
    score+=precise?25:10;
    stage=1+(floors.length-1)~/5;
    movingWidth=floor.$2;
    movingX=floors.length.isEven?100-movingWidth:0;
    direction=floors.length.isEven?-1:1;
  }
  @override void tap(Offset p)=>drop();
  @override void command(String label)=>drop();
  @override void paint(Canvas c) {
    final start=math.max(0,floors.length-12);
    for(var i=start;i<floors.length;i++) {
      final floor=floors[i], y=91-(i-start)*6.0;
      PixelArt.tile(c,Rect.fromLTWH(floor.$1,y,floor.$2,6),arcadePalette[i%arcadePalette.length]);
      for(var x=floor.$1+2;x<floor.$1+floor.$2-2;x+=5) {
        PixelArt.rect(c,Rect.fromLTWH(x,y+2,2,2),const Color(0xFFF8DD93));
      }
    }
    final top=91-(floors.length-start)*6.0;
    final target=floors.last;
    c.drawLine(Offset(target.$1,top),Offset(target.$1+target.$2,top),Paint()..color=Colors.white.withValues(alpha:0.4)..strokeWidth=0.5);
    PixelArt.tile(c,Rect.fromLTWH(movingX,top,movingWidth,6),arcadePalette[floors.length%arcadePalette.length]);
  }
}
