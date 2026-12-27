import 'package:flutter/material.dart';
import '../../games/game_registry.dart';
import '../storage/local_storage.dart';

typedef ArcadeAchievement = ({String title,String detail,IconData icon,bool earned});

List<ArcadeAchievement> achievementsFor(LocalStorage store) {
  final played=gameRegistry.where((g)=>store.getSessions(g.id)>0).length;
  final gold=gameRegistry.where((g)=>store.getSessions(g.id)>=15).length;
  final platinum=gameRegistry.where((g)=>store.getSessions(g.id)>=30).length;
  final bestReaction=store.getBestScore('reaction');
  return <ArcadeAchievement>[
    (title:'First Steps',detail:'Complete a game',icon:Icons.flag,earned:store.totalSessions>=1),
    (title:'Lightning Reflexes',detail:'Classic Reaction below 200 ms',icon:Icons.bolt,earned:bestReaction!=null&&bestReaction<200),
    (title:'Arcade Explorer',detail:'Complete all 19 games ($played/19)',icon:Icons.explore,earned:played==gameRegistry.length),
    (title:'Record Breaker',detail:'Set 10 new records (${store.recordCount}/10)',icon:Icons.star,earned:store.recordCount>=10),
    (title:'Daily Driver',detail:'Complete 7 daily challenges (${store.dailyCompleted}/7)',icon:Icons.calendar_today,earned:store.dailyCompleted>=7),
    (title:'Marathon Champion',detail:'Clear an arcade marathon',icon:Icons.emoji_events,earned:store.marathonsCompleted>=1),
    (title:'Arcade Master',detail:'Earn Gold mastery in all games ($gold/19)',icon:Icons.workspace_premium,earned:gold==gameRegistry.length),
    (title:'Platinum Club',detail:'Earn Platinum in 5 games ($platinum/5)',icon:Icons.diamond,earned:platinum>=5),
    (title:'Level Ten',detail:'Reach player level 10',icon:Icons.military_tech,earned:store.playerLevel>=10),
    (title:'Hundred Club',detail:'Complete 100 runs',icon:Icons.sports_esports,earned:store.totalSessions>=100),
  ];
}
