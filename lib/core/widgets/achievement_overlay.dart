import 'package:flutter/material.dart';
import '../services/achievement_catalog.dart';
import '../services/sound_service.dart';
import '../storage/local_storage.dart';

/// A non-blocking in-app banner. Previously earned achievements are not
/// announced again when the app opens or when a route changes.
class AchievementOverlay extends StatefulWidget {
  const AchievementOverlay({super.key,required this.child});
  final Widget child;
  @override State<AchievementOverlay> createState()=>_AchievementOverlayState();
}

class _AchievementOverlayState extends State<AchievementOverlay> with SingleTickerProviderStateMixin {
  late final LocalStorage _store;
  late final AnimationController _animation;
  late Set<String> _earned;
  late int _level;
  String? _message;
  Set<String> _current()=>achievementsFor(_store).where((a)=>a.earned).map((a)=>a.title).toSet();

  @override void initState() {
    super.initState();
    _store=LocalStorage.instance;
    _earned=_current();
    _level=_store.playerLevel;
    _animation=AnimationController(vsync:this,duration:const Duration(milliseconds:3200), animationBehavior:AnimationBehavior.preserve);
    _animation.addStatusListener((status) {
      if(status==AnimationStatus.completed && mounted) setState(()=>_message=null);
    });
    _store.addListener(_changed);
  }

  void _changed() {
    final now=_current(), newBadges=now.difference(_earned), level=_store.playerLevel;
    final previousLevel=_level;
    _earned=now;_level=level;
    if(newBadges.isEmpty && level<=previousLevel)return;
    final message=newBadges.isNotEmpty
      ? (newBadges.length==1?'Achievement: ${newBadges.first}':'${newBadges.length} achievements unlocked!')
      : 'LEVEL UP! • Level $level';
    if(!mounted)return;
    // Storage can notify during route transitions; defer the UI mutation.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(!mounted)return;
      setState(()=>_message=message);
      SoundService.achievement();
      _animation.forward(from:0);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override void dispose() {
    _store.removeListener(_changed);
    _animation.dispose();
    super.dispose();
  }

  @override Widget build(BuildContext context) {
    return Stack(fit:StackFit.expand,children:[
      widget.child,
      if(_message!=null) Positioned(top:0,left:12,right:12,child:SafeArea(bottom:false,child:
        IgnorePointer(child:AnimatedBuilder(animation:_animation,builder:(context,child) {
          final reduced=MediaQuery.disableAnimationsOf(context);
          final t=_animation.value;
          final opacity=reduced?1.0:(t<0.07?t/0.07:t>0.90?(1-t)/0.10:1.0).clamp(0.0,1.0).toDouble();
          return Opacity(opacity:opacity,child:Transform.translate(offset:Offset(0,reduced?0:-(1-opacity)*20),child:child));
        },child:Semantics(liveRegion:true,child:Material(
          color:const Color(0xFF24213E),elevation:5,borderRadius:BorderRadius.circular(8),
          child:Container(padding:const EdgeInsets.all(12),decoration:BoxDecoration(
            border:Border.all(color:const Color(0xFFFBBF24)),borderRadius:BorderRadius.circular(8)),
            child:Row(children:[const Icon(Icons.emoji_events,color:Color(0xFFFBBF24)),const SizedBox(width:10),
              Expanded(child:Text(_message!,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),
            ])),
        ))))),
      ),
    ]);
  }
}
