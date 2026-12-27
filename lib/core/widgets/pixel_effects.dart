import 'dart:math' as math;
import 'package:flutter/material.dart';

/// One-shot square particles. No ongoing animation or external asset.
class PixelBurst extends StatelessWidget {
  const PixelBurst({super.key, required this.color,this.count=24,this.spread=110,this.duration=const Duration(milliseconds:650)});
  final Color color;
  final int count;
  final double spread;
  final Duration duration;
  @override Widget build(BuildContext context) {
    if(MediaQuery.disableAnimationsOf(context))return const SizedBox.shrink();
    return IgnorePointer(child:TweenAnimationBuilder<double>(
      tween:Tween(begin:0,end:1),duration:duration,
      builder:(context,t,_)=>CustomPaint(painter:_BurstPainter(t,color,count,spread),size:Size.infinite),
    ));
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter(this.t,this.color,this.count,this.spread);
  final double t,spread;
  final Color color;
  final int count;
  @override void paint(Canvas canvas,Size size) {
    final center=size.center(Offset.zero), life=(1-t).clamp(0.0,1.0).toDouble();
    final palette=[color,const Color(0xFFFBBF24),const Color(0xFF67E8F9),const Color(0xFFF472B6),Colors.white];
    final paint=Paint()..isAntiAlias=false;
    for(var i=0;i<count;i++) {
      final angle=i*2.399963, speed=spread*(0.45+(i%7)*0.09);
      final p=center+Offset(math.cos(angle)*speed*t,math.sin(angle)*speed*t+t*t*35);
      final side=(3+i%4)*life+1;
      paint.color=palette[i%palette.length].withValues(alpha:life);
      canvas.drawRect(Rect.fromCenter(center:p,width:side,height:side),paint);
    }
  }
  @override bool shouldRepaint(covariant _BurstPainter oldDelegate)=>oldDelegate.t!=t || oldDelegate.color!=color || oldDelegate.count!=count || oldDelegate.spread!=spread;
}
