import 'package:flutter/material.dart';

import '../app/theme/app_colors.dart';
import '../core/models/game_definition.dart';
import '../core/widgets/game_cards.dart';
import 'game_registry.dart';

/// Games tab: browse the full collection, filtered by category.
class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  GameCategory? _filter;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final games = browseGames(category: _filter, query: _query);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Text(
              'Games',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              key: const Key('game_search'),
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'Search games', prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _CategoryChip(
                  label: 'All',
                  accent: Theme.of(context).colorScheme.primary,
                  selected: _filter == null,
                  onTap: () => setState(() => _filter = null),
                ),
                for (final category in playableCategories)
                  _CategoryChip(
                    label: category.label,
                    icon: category.icon,
                    accent: AppColors.categoryAccent(category),
                    selected: _filter == category,
                    onTap: () => setState(() => _filter = category),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: games.isEmpty
                ? const Center(child: Text('No matching games. Try another search.'))
                : GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              itemCount: games.length,
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 245,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 194 + (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0.0, 70.0).toDouble() * 4,
              ),
              itemBuilder: (context, index) => GameCard(game: games[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected
            ? accent
            : isDark
                ? Colors.white.withValues(alpha: 0.06)
                : accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? Colors.white : accent,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
