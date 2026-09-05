import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../core/models/game_definition.dart';
import '../core/widgets/game_cards.dart';
import '../games/game_registry.dart';

/// Home tab: app name, a rotating featured game and the quick-play grid.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Picks the featured game — rotates once per day.
  static GameDefinition featuredGame() {
    final day = DateTime.now().difference(
      DateTime(DateTime.now().year),
    ).inDays;
    return gameRegistry[day % gameRegistry.length];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [
                AppColors.seed,
                Color(0xFFEC4899),
                Color(0xFFF97316),
              ],
            ).createShader(bounds),
            child: Text(
              'OFFLINE ARCADE',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                    color: Colors.white,
                  ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Think. Tap. Repeat.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '10 tiny games · works with no signal, ever',
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          FeaturedGameCard(game: featuredGame()),
          const SizedBox(height: 24),
          Text(
            'Quick Play',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: gameRegistry.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
            ),
            itemBuilder: (context, index) =>
                GameCard(game: gameRegistry[index]),
          ),
        ],
      ),
    );
  }
}