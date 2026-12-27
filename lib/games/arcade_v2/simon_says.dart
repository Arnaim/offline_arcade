import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'arcade_engine.dart';

class SimonSaysEngine extends ArcadeEngine {
  SimonSaysEngine({math.Random? random, this.endless = false}) : random = random ?? math.Random();
  final math.Random random;
  final bool endless;
  final List<int> sequence=[];
  int input=0, displayIndex=0;
  double elapsed=0, flash=0;
  int? highlighted;
  int? _pendingTone;
  @override int? takeTone() { final tone = _pendingTone; _pendingTone = null; return tone; }
  bool showing=true;
  @override String get id=>'simon_says';
  @override String get title=>'Simon Says';
  @override String get instruction=>'Watch the lights, then repeat the sequence in order. One wrong pad ends the run.';
  @override String get environment=>'lab';
  @override Color get accent=>const Color(0xFFBA8BFF);
  @override bool get realtime=>true;
  @override String get status=>showing?'Watch the sequence':'Repeat ${input+1} / ${sequence.length}';
  @override List<String> get controls=>const ['1','2','3','4'];
  double get beat=>math.max(0.32,0.78-(stage-1)*0.035);

  @override void reset() {
    score=0;stage=1;finished=false;won=false;_pendingTone=null;sequence.clear();sequence.add(random.nextInt(4));_show();
  }
  void _show() {
    showing=true;input=0;displayIndex=0;elapsed=0;highlighted=null;flash=0;
  }
  @override void tick(double seconds) {
    if(finished)return;
    if(showing) {
      elapsed+=seconds;
      if(elapsed>=beat) {
        elapsed-=beat;displayIndex++;
      }
      if(displayIndex>sequence.length) {
        showing=false;highlighted=null;elapsed=0;
      } else {
        final next=displayIndex==0 || elapsed>beat*0.65?null:sequence[displayIndex-1];
        if (next != null && next != highlighted) _pendingTone=next;
        highlighted=next;
      }
    } else if(flash>0) {
      flash=math.max(0.0,flash-seconds);
      if(flash==0)highlighted=null;
    }
  }
  void select(int pad) {
    if(showing || finished || pad<0 || pad>3)return;
    highlighted=pad;flash=0.18;_pendingTone=pad;
    if(pad!=sequence[input]) {finished=true;return;}
    input++;
    if(input==sequence.length) {
      score+=stage*10;
      if(!endless && stage>=24) {finished=true;won=true;return;}
      stage++;sequence.add(random.nextInt(4));_show();
    }
  }
  Rect padRect(int i)=>Rect.fromLTWH(7+(i%2)*45.0,7+(i~/2)*45.0,41,41);
  @override void tap(Offset p) {
    for(var i=0;i<4;i++) {
      if(padRect(i).contains(p)) {select(i);return;}
    }
  }
  @override void command(String label) {final i=int.tryParse(label);if(i!=null)select(i-1);}
  @override List<BoardTarget> get semanticTargets => [for(var i=0;i<4;i++) BoardTarget(padRect(i),'Pad ${i+1}, ${arcadeColorNames[i]}${highlighted==i?", lit":""}',selected:highlighted==i)];
  @override void paint(Canvas c) {
    for(var i=0;i<4;i++) {
      final r=padRect(i), color=arcadePalette[i];
      PixelArt.tile(c,r,highlighted==i?color:Color.lerp(color,Colors.black,0.58)!,
        selected:highlighted==i);
      PixelArt.label(c,'${i+1}',r.center,size:13,color:highlighted==i?const Color(0xFF151A32):Colors.white);
      PixelArt.rect(c,Rect.fromLTWH(r.left+5,r.bottom-7,r.width-10,2),highlighted==i?Colors.white:color);
    }
  }
}
