import 'package:flutter/material.dart';

import '../core/storage/local_storage.dart';
import '../games/game_registry.dart';

/// Stats tab: everything is computed from on-device data.
class StatisticsScreen extends StatelessWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final storage = LocalStorage.instance;
    final favorite = storage.favoriteGameId == null
        ? null
        : gameById(storage.favoriteGameId!);
    final bestReaction = storage.getBestScore('reaction');
    final memoryLevel = storage.getStatistic('memory_best_level');
    final mathStreak = storage.getStatistic('quick_math_best_streak');
    final patternLevel = storage.getStatistic('pattern_best_level');

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Text(
            'Statistics',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'All stored on this device. No account, no cloud.',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          _StatCard(
            icon: Icons.play_circle_outline,
            label: 'Total sessions',
            value: '${storage.totalSessions}',
          ),
          _StatCard(
            icon: Icons.timer_outlined,
            label: 'Total play time',
            value: _formatDuration(storage.totalPlayTime),
          ),
          _StatCard(
            icon: Icons.star_outline,
            label: 'Favorite game',
            value: favorite?.title ?? '—',
          ),
          _StatCard(
            icon: Icons.bolt,
            label: 'Best reaction',
            value: bestReaction != null ? '$bestReaction ms' : '—',
          ),
          _StatCard(
            icon: Icons.grid_on,
            label: 'Highest memory level',
            value: memoryLevel != null ? 'Level $memoryLevel' : '—',
          ),
          _StatCard(
            icon: Icons.calculate,
            label: 'Best quick math streak',
            value: mathStreak != null ? '$mathStreak' : '—',
          ),
          _StatCard(
            icon: Icons.linear_scale,
            label: 'Best pattern level',
            value: patternLevel != null ? 'Level $patternLevel' : '—',
          ),
          const SizedBox(height: 20),
          Text(
            'Best scores',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          for (final game in gameRegistry) _BestRow(gameId: game.id),
        ],
      ),
    );
  }

  static String _formatDuration(Duration d) {
    final minutes = d.inMinutes;
    if (minutes < 1) return '${d.inSeconds}s';
    if (minutes < 60) return '${minutes}m ${d.inSeconds % 60}s';
    return '${d.inHours}h ${minutes % 60}m';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: scheme.primary, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
            Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _BestRow extends StatelessWidget {
  const _BestRow({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context) {
    final game = gameById(gameId);
    if (game == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final best = LocalStorage.instance.getBestScore(gameId);
    final sessions = LocalStorage.instance.getSessions(gameId);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(game.icon, size: 20, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              game.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (sessions > 0)
            Text(
              '$sessions played · ',
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          Text(
            best != null ? game.formatBest(best) : '—',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}