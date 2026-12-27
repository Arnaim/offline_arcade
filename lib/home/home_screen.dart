import 'package:flutter/material.dart';

import '../core/models/game_definition.dart';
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
    final scheme = Theme.of(context).colorScheme;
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
            ]),
            const SizedBox(height: 12),
            Text('RETRO EDITION  /  ${gameRegistry.length} GAMES  /  OFFLINE',
                style: TextStyle(color: scheme.secondary, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
            const SizedBox(height: 16),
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
