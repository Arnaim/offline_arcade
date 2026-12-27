import 'package:flutter/material.dart';

import '../core/models/game_definition.dart';
import '../core/models/player_progress.dart';
import '../core/storage/local_storage.dart';
import '../games/arcade_v2/challenge_plan.dart';
import '../games/arcade_v2/modes_screen.dart';
import '../rewards/rewards_screen.dart';
import '../settings/settings_screen.dart';
import '../core/widgets/arcade_art.dart';
import '../core/widgets/game_cards.dart';
import '../games/game_registry.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static GameDefinition featuredGame() {
    final now = DateTime.now();
    final day = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(now.year)).inDays;
    return gameRegistry[day % gameRegistry.length];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: LocalStorage.instance, builder: (context, _) => _content(context));
  }

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final today = DateTime.now();
    final daily = dailyTrial(today);
    final done = LocalStorage.instance.dailyDone(arcadeDay(today));
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      child: CustomScrollView(slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          sliver: SliverList.list(children: [
            Row(children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.85, end: 1),
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 300),
                builder: (context, value, child) => Transform.scale(scale: value, child: child),
                child: const ArcadeMark(size: 52),
              ),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('OFFLINE ARCADE', style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontSize: 24, fontWeight: FontWeight.w900, color: scheme.primary)),
                Text('Think. Tap. Repeat.', style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w600)),
              ])),
              IconButton(tooltip: 'Settings', icon: const Icon(Icons.settings_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(), body: const SettingsScreen())))),
            ]),
            const SizedBox(height: 12),
            Text('RETRO EDITION  /  ${gameRegistry.length} GAMES  /  OFFLINE',
                style: TextStyle(color: scheme.secondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
            const SizedBox(height: 8),
            const PlayerProfileCard(),
            Card(child: ListTile(
              leading: Icon(Icons.calendar_today, color: scheme.primary),
              title: Text(done ? 'Daily challenge complete' : 'Daily challenge • ${daily.title}'),
              subtitle: Text(done ? 'Explore more arcade modes' : '${daily.goal} points • +100 bonus XP'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ModesScreen())),
            )),
            Align(alignment: Alignment.centerRight, child: TextButton.icon(icon: const Icon(Icons.gamepad), label: const Text('All arcade modes'), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ModesScreen())))),
            const SizedBox(height: 4),
            FeaturedGameCard(game: featuredGame()),
            const SizedBox(height: 20),
            Text('Quick Play', style: Theme.of(context).textTheme.titleLarge),
          ]),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          sliver: SliverGrid.builder(
            itemCount: gameRegistry.length,
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 245,
              mainAxisExtent: 194 + (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, 70.0).toDouble() * 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemBuilder: (context, index) => GameCard(game: gameRegistry[index]),
          ),
        ),
      ]),
    );
  }
}
