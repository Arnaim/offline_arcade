import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../storage/local_storage.dart';
import '../models/game_definition.dart';
import 'arcade_art.dart';
import 'game_registry_color.dart';

class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game, this.onTap});
  final GameDefinition game;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: LocalStorage.instance, builder: (context, _) => _content(context));

  Widget _content(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = gameAccentFor(game, isDark: Theme.of(context).brightness == Brightness.dark);
    final best = LocalStorage.instance.getBestScore(game.id);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: scheme.outlineVariant),
    );
    return Material(
      color: scheme.surfaceContainer,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => Navigator.of(context).push(MaterialPageRoute(builder: game.builder)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    border: Border.all(color: accent.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: GameSprite(game: game, color: accent),
                ),
                const SizedBox(width: 6),
                Expanded(child: Text(game.difficulty.label.toUpperCase(),
                    textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: accent))),
              ]),
              const Spacer(),
              Text(game.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 4),
              Text(game.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 8),
              Text(best == null ? 'PLAY >' : 'BEST: ${game.formatBest(best)}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent)),
            ],
          ),
        ),
      ),
    );
  }
}

class FeaturedGameCard extends StatelessWidget {
  const FeaturedGameCard({super.key, required this.game});
  final GameDefinition game;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: LocalStorage.instance, builder: (context, _) => _content(context));

  Widget _content(BuildContext context) {
    final best = LocalStorage.instance.getBestScore(game.id);
    return Material(
      color: AppColors.cabinet,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: AppColors.gold, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: game.builder)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('FEATURED // DAILY PICK', style: TextStyle(
              color: AppColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 12),
            Row(children: [
              GameSprite(game: game, color: AppColors.gold, size: 60),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(game.title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: Colors.white)),
                Text(game.description, style: const TextStyle(color: Color(0xFFC9C0DA))),
              ])),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Text(best == null ? 'INSERT FUN' : 'BEST: ${game.formatBest(best)}',
                  style: const TextStyle(color: AppColors.cyan, fontWeight: FontWeight.w800))),
              const Icon(Icons.play_arrow, color: AppColors.gold, size: 32),
            ]),
          ]),
        ),
      ),
    );
  }
}
