import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/models/player_progress.dart';
import '../core/models/game_definition.dart';
import '../core/storage/local_storage.dart';
import '../games/game_registry.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});
  @override State<StatisticsScreen> createState()=>_StatisticsScreenState();
}
class _StatisticsScreenState extends State<StatisticsScreen> {
  int _period=7;
  @override Widget build(BuildContext context) {
    final store=LocalStorage.instance;
    return ListenableBuilder(listenable:store,builder:(context,_) {
      final now=DateTime.now();
      final days=List.generate(_period==0?30:_period,(i)=>arcadeDay(calendarOffset(now,i-(_period==0?30:_period)+1)));
      final counts=days.map(store.sessionsOn).toList();
      final sessions=_period==0?store.totalSessions:counts.fold<int>(0,(a,b)=>a+b);
      final playTime=_period==0?store.totalPlayTime.inMilliseconds:days.map(store.playMsOn).fold<int>(0,(a,b)=>a+b);
      final favorite=store.favoriteGameId==null?null:gameById(store.favoriteGameId!);
      final history=store.sessionHistory.where((r)=>_period==0||days.contains(r.date)).toList();
      final scheme=Theme.of(context).colorScheme;
      // Keep archived records discoverable without returning retired games to
      // the playable catalogue.
      final recordGames = [...gameRegistry, for (final id in retiredGameIds)
        if (store.getSessions(id)>0 || store.getBestScore(id)!=null)
          if (gameById(id) case final archived?) archived,
      ];
      return SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(16,16,16,24),children:[
        Text('Statistics',style:Theme.of(context).textTheme.headlineMedium),
        const Text('Private, on-device arcade activity.'),
        const SizedBox(height:12),
        SegmentedButton<int>(
          segments:const [ButtonSegment(value:7,label:Text('7 days')),ButtonSegment(value:30,label:Text('30 days')),ButtonSegment(value:0,label:Text('Lifetime'))],
          selected:{_period},onSelectionChanged:(s)=>setState(()=>_period=s.first)),
        const SizedBox(height:12),
        _Summary(label:'Total sessions',value:'$sessions',icon:Icons.play_circle_outline),
        _Summary(label:'Play time',value:durationLabel(playTime),icon:Icons.timer_outlined),
        _Summary(label:'Favorite game • lifetime',value:favorite?.title??'—',icon:Icons.star_outline),
        _Summary(label:'Daily streak',value:'${store.dailyStreak} days',icon:Icons.local_fire_department),
        _Summary(label:'Player level • lifetime',value:'${store.playerLevel}',icon:Icons.emoji_events),
        const SizedBox(height:16),
        Text(_period==0?'Last 30 days':'Daily sessions',style:Theme.of(context).textTheme.titleLarge),
        Card(child:Padding(padding:const EdgeInsets.all(12),child:_ActivityBars(values:counts,labels:days.map((d)=>d.substring(8)).toList()))),
        const Text('Dates and score history are recorded from v2 onward; old lifetime totals remain.'),
        const SizedBox(height:16),
        Text('Game records • lifetime',style:Theme.of(context).textTheme.titleLarge),
        for(final g in recordGames) Card(child:ListTile(
          leading:Icon(g.icon,color:scheme.primary),
          title:Text(retiredGameIds.contains(g.id)?'${g.title} (archived)':g.title),subtitle:Text('${store.getSessions(g.id)} runs • ${masteryFor(store.getSessions(g.id))}'),
          trailing:Row(mainAxisSize:MainAxisSize.min,children:[
            Text(store.getBestScore(g.id)==null?'—':g.formatBest(store.getBestScore(g.id)!)),
            const Icon(Icons.chevron_right),
          ]),
          onTap:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_GameHistory(game:g))),
        )),
        const SizedBox(height:16),
        Text('Recent sessions',style:Theme.of(context).textTheme.titleLarge),
        if(history.isEmpty) const Padding(padding:EdgeInsets.all(12),child:Text('Finish a game to start your history.')),
        for(final record in history.take(20)) ListTile(
          contentPadding:EdgeInsets.zero,title:Text(gameById(record.gameId)?.title??record.gameId),
          subtitle:Text('${record.date} • ${record.mode}'),
          trailing:Text(record.score==null?'—':(record.gameId=='reaction'?'${record.score} ms':'${record.score}')),
        ),
      ]));
    });
  }
}

String durationLabel(int milliseconds) {
  final d=Duration(milliseconds:milliseconds);
  if(d.inHours>0)return '${d.inHours}h ${d.inMinutes%60}m';
  return '${d.inMinutes}m ${d.inSeconds%60}s';
}
class _Summary extends StatelessWidget {
  const _Summary({required this.label,required this.value,required this.icon});
  final String label,value;final IconData icon;
  @override Widget build(BuildContext context)=>Card(child:ListTile(leading:Icon(icon,color:Theme.of(context).colorScheme.primary),
    title:Text(label),trailing:FlexibleText(value)));
}
class FlexibleText extends StatelessWidget {
  const FlexibleText(this.value,{super.key});
  final String value;
  @override Widget build(BuildContext context)=>ConstrainedBox(constraints:const BoxConstraints(maxWidth:130),
    child:Text(value,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.end,style:const TextStyle(fontWeight:FontWeight.w800)));
}
class _ActivityBars extends StatelessWidget {
  const _ActivityBars({required this.values,required this.labels});
  final List<int> values;final List<String> labels;
  @override Widget build(BuildContext context) {
    final maxValue=values.fold<int>(1,math.max),scheme=Theme.of(context).colorScheme;
    return SizedBox(height:124,child:Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
      for(var i=0;i<values.length;i++) Expanded(child:Tooltip(message:'${labels[i]}: ${values[i]}',child:Padding(
        padding:const EdgeInsets.symmetric(horizontal:1),
        child:Column(mainAxisAlignment:MainAxisAlignment.end,children:[
          if(values.length<=7) Text('${values[i]}',style:const TextStyle(fontSize:10)),
          Container(height:math.max(2.0,values[i]/maxValue*88),decoration:BoxDecoration(color:scheme.primary,borderRadius:BorderRadius.circular(2))),
          SizedBox(height:16,child:values.length<=7||i%5==0?FittedBox(fit:BoxFit.scaleDown,child:Text(labels[i],style:const TextStyle(fontSize:10))):null),
        ]),
      ))),
    ]));
  }
}
class _GameHistory extends StatefulWidget {
  const _GameHistory({required this.game});
  final GameDefinition game;
  @override State<_GameHistory> createState()=>_GameHistoryState();
}
class _GameHistoryState extends State<_GameHistory> {
  String _mode='classic';
  @override Widget build(BuildContext context) {
    final store=LocalStorage.instance,g=widget.game;
    final all=store.sessionHistory.where((r)=>r.gameId==g.id).toList();
    final modes={'classic',...all.map((r)=>r.mode)}.toList();
    final records=all.where((r)=>r.mode==_mode&&r.score!=null).toList();
    final recent=records.take(12).toList().reversed.toList();
    final decided=store.decided(g.id);
    return Scaffold(appBar:AppBar(title:Text(g.title)),body:ListView(padding:const EdgeInsets.all(16),children:[
      _Summary(icon:g.icon,label:'Classic best',value:store.getBestScore(g.id)==null?'—':g.formatBest(store.getBestScore(g.id)!)),
      _Summary(icon:Icons.timer_outlined,label:'Recorded play time',value:durationLabel(store.playMsFor(g.id))),
      _Summary(icon:Icons.workspace_premium,label:'Mastery',value:masteryFor(store.getSessions(g.id))),
      if(decided>0)_Summary(icon:Icons.emoji_events,label:'Classic win rate',value:'${(100*store.wins(g.id)/decided).round()}%'),
      const SizedBox(height:12),
      Wrap(spacing:8,children:[for(final mode in modes)ChoiceChip(label:Text(mode),selected:mode==_mode,onSelected:(selected){if(selected)setState(()=>_mode=mode);})]),
      Text('Recent scores • $_mode',style:Theme.of(context).textTheme.titleLarge),
      if(g.bestIsLower)const Text('Lower reaction times are better.'),
      if(recent.isNotEmpty)Card(child:Padding(padding:const EdgeInsets.all(12),child:_ActivityBars(
        values:recent.map((r)=>r.score!).toList(),labels:List.generate(recent.length,(i)=>'${i+1}')))),
      if(records.isEmpty)const Text('No recorded scores for this mode yet.'),
      for(final record in records.take(30))ListTile(contentPadding:EdgeInsets.zero,
        title:Text(g.bestIsLower?'${record.score} ms':'${record.score} points'),
        subtitle:Text(record.date),trailing:record.newBest?const Icon(Icons.star):null),
    ]));
  }
}
