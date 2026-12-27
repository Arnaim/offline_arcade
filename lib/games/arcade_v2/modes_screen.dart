import 'package:flutter/material.dart';
import '../../core/models/player_progress.dart';
import '../../core/storage/local_storage.dart';
import 'arcade_screen.dart';
import 'challenge_plan.dart';
import 'maze_escape.dart';
import 'simon_says.dart';
import 'tower_stack.dart';

class ModesScreen extends StatefulWidget {
  const ModesScreen({super.key});
  @override State<ModesScreen> createState()=>_ModesScreenState();
}

class _ModesScreenState extends State<ModesScreen> {
  bool _busy=false;
  final _store=LocalStorage.instance;

  Future<ArcadeRunResult?> _trial(GameTrial t,String mode,int seconds,{String? player}) =>
      Navigator.of(context).push<ArcadeRunResult>(MaterialPageRoute(builder: (_) =>
        ArcadeScreen(create:t.create,mode:mode,goal:t.goal,limitSeconds:seconds,
          returnResult:true,playerLabel:player)));

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));
  }

  Future<void> _daily() async {
    if (_busy) return;
    final now=DateTime.now(), day=arcadeDay(now);
    if (_store.dailyDone(day)) return;
    setState(()=>_busy=true);
    try {
      final result=await _trial(dailyTrial(now),'daily',90);
      if (result?.success==true) {
        final claimed=await _store.completeDaily(day);
        _message(claimed?'Daily complete! +100 XP • +25 coins':'Already completed today.');
      } else if (result!=null) {
        _message('Goal not reached. Try again.');
      }
    } finally {if(mounted)setState(()=>_busy=false);}
  }

  Future<void> _marathon() async {
    if (_busy) return;
    setState(()=>_busy=true);
    try {
      final trials=marathonTrials(DateTime.now().microsecondsSinceEpoch);
      for(var i=0;i<trials.length;i++) {
        if(!mounted)return;
        final t=trials[i];
        final result=await _trial(t,'marathon',75,player:'Round ${i+1}/3 • ${t.title}');
        if(result?.success!=true) {
          _message('Marathon ended after $i of 3 rounds.');return;
        }
      }
      await _store.completeMarathon();
      _message('Marathon cleared! +120 XP • +30 coins');
    } finally {if(mounted)setState(()=>_busy=false);}
  }

  Future<void> _versus() async {
    if(_busy)return;
    setState(()=>_busy=true);
    try {
      final scores=<int>[];
      for(var player=1;player<=2;player++) {
        if(!mounted)return;
        final result=await Navigator.of(context).push<ArcadeRunResult>(MaterialPageRoute(builder:(_)=>
          ArcadeScreen(create:TowerStackEngine.new,mode:'versus',limitSeconds:45,
            returnResult:true,playerLabel:'Player $player • Tower Stack')));
        if(result==null)return;
        scores.add(result.score);
      }
      if(!mounted)return;
      final winner=scores[0]==scores[1]?'Draw!':scores[0]>scores[1]?'Player 1 wins!':'Player 2 wins!';
      await showDialog<void>(context:context,builder:(context)=>AlertDialog(
        title:Text(winner),content:Text('Player 1: ${scores[0]}\nPlayer 2: ${scores[1]}'),
        actions:[FilledButton(onPressed:()=>Navigator.pop(context),child:const Text('Done'))],
      ));
    } finally {if(mounted)setState(()=>_busy=false);}
  }

  @override Widget build(BuildContext context) {
    final today=DateTime.now(), daily=dailyTrial(today);
    final done=_store.dailyDone(arcadeDay(today));
    return Scaffold(appBar:AppBar(title:const Text('Arcade modes')),
      body:ListView(padding:const EdgeInsets.all(16),children:[
        Text('CHOOSE YOUR CHALLENGE',style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:10),
        _ModeCard(icon:Icons.calendar_today,title:'Daily challenge',
          description:'${daily.title} • ${daily.goal} points in 90 seconds. Same seeded challenge all day.',
          action:done?'Completed today':'Play daily',onTap:_busy||done?null:_daily),
        _ModeCard(icon:Icons.emoji_events,title:'Arcade marathon',
          description:'Three different games, 75 seconds each. Meet every score target to win.',
          action:'Start marathon',onTap:_busy?null:_marathon),
        _ModeCard(icon:Icons.spa,title:'Zen maze',
          description:'Explore five dungeons with no timer. Separate records.',
          action:'Relax',onTap:_busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>
            ArcadeScreen(create:()=>MazeEscapeEngine(zen:true),mode:'zen')))),
        _ModeCard(icon:Icons.all_inclusive,title:'Endless Simon',
          description:'Repeat sequences with no final level. Separate high score.',
          action:'Play endless',onTap:_busy?null:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>
            ArcadeScreen(create:()=>SimonSaysEngine(endless:true),mode:'endless')))),
        _ModeCard(icon:Icons.people,title:'Local multiplayer',
          description:'Two players, one phone. Take turns stacking towers for up to 45 seconds.',
          action:'Start versus',onTap:_busy?null:_versus),
        const Padding(padding:EdgeInsets.all(12),child:Text('Classic play remains available from the Games tab. All modes work offline.')),
      ]),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.icon,required this.title,required this.description,required this.action,required this.onTap});
  final IconData icon;
  final String title,description,action;
  final VoidCallback? onTap;
  @override Widget build(BuildContext context)=>Card(child:Padding(padding:const EdgeInsets.all(14),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Icon(icon,color:Theme.of(context).colorScheme.primary),const SizedBox(width:10),
        Expanded(child:Text(title,style:Theme.of(context).textTheme.titleLarge))]),
      const SizedBox(height:8),Text(description),const SizedBox(height:10),
      SizedBox(width:double.infinity,child:FilledButton(onPressed:onTap,child:Text(action))),
    ])));
}
