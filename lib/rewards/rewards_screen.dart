import 'package:flutter/material.dart';
import '../core/models/player_progress.dart';
import '../core/storage/local_storage.dart';
import '../games/game_registry.dart';

class PlayerProfileCard extends StatelessWidget {
  const PlayerProfileCard({super.key});
  @override Widget build(BuildContext context) {
    final store=LocalStorage.instance;
    final scheme=Theme.of(context).colorScheme;
    final skin=store.equippedSkin;
    return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[
        Container(width:44,height:44,decoration:BoxDecoration(color:skin.color.withValues(alpha:0.18),border:Border.all(color:skin.color),borderRadius:BorderRadius.circular(6)),child:Icon(Icons.sports_esports,color:scheme.primary)),
        const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('PLAYER 01 • LVL ${store.playerLevel}',style:const TextStyle(fontWeight:FontWeight.w900)),
          Text('${store.xpInLevel} / 200 XP',style:TextStyle(fontSize:12,color:scheme.onSurfaceVariant)),
        ])),
        Icon(Icons.monetization_on,color:scheme.primary,size:20),const SizedBox(width:4),
        Text('${store.coins}',style:const TextStyle(fontWeight:FontWeight.w900)),
      ]),
      const SizedBox(height:10),
      LinearProgressIndicator(value:store.xpInLevel/200,minHeight:7,borderRadius:BorderRadius.circular(3)),
    ])));
  }
}

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key});
  Future<void> _equip(BuildContext context,CabinetSkin skin) async {
    final store=LocalStorage.instance;
    if(!store.ownsSkin(skin)){
      final confirmed=await showDialog<bool>(context:context,builder:(context)=>AlertDialog(
        title:Text('Unlock ${skin.title}?'),content:Text('Spend ${skin.cost} earned arcade coins. No real money.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(context,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(context,true),child:const Text('Unlock'))],
      ));
      if(confirmed!=true || !context.mounted)return;
    }
    final ok=await store.selectSkin(skin);
    if(!context.mounted)return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(ok?'${skin.title} equipped':'Not enough coins')));
  }

  @override Widget build(BuildContext context) {
    final store=LocalStorage.instance;
    return ListenableBuilder(listenable:store,builder:(context,_) {
      final played=gameRegistry.where((g)=>store.getSessions(g.id)>0).length;
      final gold=gameRegistry.where((g)=>store.getSessions(g.id)>=15).length;
      final platinum=gameRegistry.where((g)=>store.getSessions(g.id)>=30).length;
      final bestReaction=store.getBestScore('reaction');
      final badges=<({String title,String detail,IconData icon,bool earned})>[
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
      final count=badges.where((b)=>b.earned).length;
      final scheme=Theme.of(context).colorScheme;
      return SafeArea(child:ListView(padding:const EdgeInsets.fromLTRB(16,16,16,24),children:[
        Text('Rewards',style:Theme.of(context).textTheme.headlineMedium),
        const PlayerProfileCard(),
        const SizedBox(height:12),
        Text('Achievements • $count/${badges.length}',style:Theme.of(context).textTheme.titleLarge),
        for(final badge in badges) Card(child:ListTile(
          leading:Icon(badge.icon,color:badge.earned?scheme.primary:scheme.onSurfaceVariant),
          title:Text(badge.title,style:const TextStyle(fontWeight:FontWeight.w700)),
          subtitle:Text(badge.detail),
          trailing:Icon(badge.earned?Icons.check_circle:Icons.lock_outline,color:badge.earned?scheme.primary:scheme.onSurfaceVariant),
        )),
        const SizedBox(height:16),
        Text('Cabinet cosmetics',style:Theme.of(context).textTheme.titleLarge),
        const Text('Earn coins by playing. All games are unlocked from the start.'),
        for(final skin in CabinetSkin.values) Card(child:ListTile(
          leading:Container(width:36,height:36,decoration:BoxDecoration(color:skin.color,borderRadius:BorderRadius.circular(5))),
          title:Text(skin.title),
          subtitle:Text(store.equippedSkin==skin?'Equipped':store.ownsSkin(skin)?'Owned':'${skin.cost} coins'),
          trailing:TextButton(onPressed:store.equippedSkin==skin||(!store.ownsSkin(skin)&&store.coins<skin.cost)?null:()=>_equip(context,skin),
            child:Text(store.equippedSkin==skin?'Active':store.ownsSkin(skin)?'Equip':'Unlock')),
        )),
        const SizedBox(height:16),
        Text('Game mastery',style:Theme.of(context).textTheme.titleLarge),
        const Text('Rank by completed runs: Bronze 1 • Silver 5 • Gold 15 • Platinum 30.'),
        for(final g in gameRegistry) ListTile(
          contentPadding:EdgeInsets.zero,leading:Icon(g.icon),
          title:Text(g.title),subtitle:Text('${store.getSessions(g.id)} runs'),
          trailing:Text(masteryFor(store.getSessions(g.id)),style:TextStyle(fontWeight:FontWeight.w800,color:scheme.primary)),
        ),
      ]));
    });
  }
}
