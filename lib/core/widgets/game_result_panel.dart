import 'package:flutter/material.dart';
import 'pixel_effects.dart';

/// Data shown on the shared result panel.
class GameResultData {
  const GameResultData({
    this.score,
    this.scoreLabel = 'Score',
    this.bestLabel,
    this.isNewBest = false,
    this.stats = const [],
    this.title = 'Result',
  });

  /// Numeric score shown large (optional — reaction shows ms instead).
  final int? score;

  /// Label above the big number.
  final String scoreLabel;

  /// E.g. "Best 913".
  final String? bestLabel;

  /// Whether this session set a new record.
  final bool isNewBest;

  /// Additional stat rows, e.g. `('Accuracy', '94%')`.
  final List<(String, String)> stats;

  final String title;
}

/// Shared end-of-session panel shown inside each game screen.
class GameResultPanel extends StatelessWidget {
  const GameResultPanel({
    super.key,
    required this.data,
    required this.onPlayAgain,
    required this.onHome,
    this.playAgainLabel = 'Play Again',
    this.showHome = true,
  });

  final GameResultData data;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;
  final String playAgainLabel;
  final bool showHome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.title.toUpperCase(),
                  style: theme.textTheme.labelLarge?.copyWith(
                    letterSpacing: 3,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (data.isNewBest)
                  const _NewBestBadge()
                else
                  Icon(Icons.sports_esports, size: 38, color: scheme.primary),
                const SizedBox(height: 12),
                if (data.score != null) ...[
                  Text(
                    '${data.score}',
                    style: theme.textTheme.displayLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                  Text(
                    data.scoreLabel.toUpperCase(),
                    style: theme.textTheme.labelMedium?.copyWith(
                      letterSpacing: 2,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                if (data.stats.isNotEmpty)
                  ...data.stats.map(
                    (row) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${row.$1}:',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          const SizedBox(width: 8),
                          Flexible(child: Text(
                            row.$2,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                            textAlign: TextAlign.center,
                          )),
                        ],
                      ),
                    ),
                  ),
                if (data.bestLabel != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      data.bestLabel!,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onPlayAgain,
                    icon: const Icon(Icons.replay),
                    label: Text(playAgainLabel),
                  ),
                ),
                if (showHome) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onHome,
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('Home'),
                  ),
                ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NewBestBadge extends StatelessWidget {
  const _NewBestBadge();
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
      Positioned.fill(child: PixelBurst(color: scheme.primary,spread: 95,count: 30)),
      TweenAnimationBuilder<double>(
      tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1.0 : 0.4, end: 1),
      duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 600),
      curve: Curves.elasticOut,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(999),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.4),
                blurRadius: 18,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            'NEW BEST!',
            style: TextStyle(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
      ),
    ]);
  }
}