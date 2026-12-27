import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'memory_grid_game.dart';

/// Game 2 — Memory Grid: memorize a highlighted pattern, then reproduce it.
class MemoryGridScreen extends StatefulWidget {
  const MemoryGridScreen({super.key});

  static const gameId = 'memory_grid';

  @override
  State<MemoryGridScreen> createState() => _MemoryGridScreenState();
}

class _MemoryGridScreenState extends GameScreenState<MemoryGridScreen> {
  late MemoryGridGame _game;
  Timer? _showTimer;
  Timer? _celebrateTimer;
  int? _bestLevel;
  int _bestScore = 0;
  bool _newBest = false;
  int _wrongIndex = -1;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _game = MemoryGridGame();
    _game.startLevel();
    _bestLevel = LocalStorage.instance.getStatistic('memory_best_level');
    _bestScore = LocalStorage.instance.getBestScore(MemoryGridScreen.gameId) ?? 0;
    _scheduleShow();
  }

  @override
  void dispose() {
    _showTimer?.cancel();
    _celebrateTimer?.cancel();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _showTimer?.cancel();
    _celebrateTimer?.cancel();
  }

  @override
  void handleAppResumed() {
    if (_game.phase == MemoryGridPhase.showing) {
      _scheduleShow();
    } else if (_game.phase == MemoryGridPhase.input && _game.levelComplete) {
      setState(_game.advance);
      _scheduleShow();
    } else if (_game.phase == MemoryGridPhase.done) {
      _finish();
    }
  }

  void _scheduleShow() {
    _showTimer?.cancel();
    _showTimer = Timer(
      _game.ordered ? const Duration(seconds: 4) : MemoryGridGame.displayDurationFor(_game.level),
      () {
        if (!mounted) return;
        setState(_game.beginInput);
      },
    );
  }

  void _onCellTap(int index) {
    final result = _game.tap(index);
    switch (result) {
      case MemoryGridTapResult.ignored:
        return;
      case MemoryGridTapResult.correct:
        SoundService.correct();
        setState(() {});
      case MemoryGridTapResult.levelComplete:
        SoundService.correct();
        setState(() {});
        _celebrateTimer?.cancel();
        _celebrateTimer = Timer(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          setState(() => _game.advance());
          _scheduleShow();
        });
      case MemoryGridTapResult.wrong:
        SoundService.wrong();
        setState(() => _wrongIndex = index);
        _celebrateTimer?.cancel();
        _celebrateTimer = Timer(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          setState(() => _wrongIndex = -1);
          _finish();
        });
    }
  }

  Future<void> _finish() async {
    if (_saved) return;
    _saved = true;
    final isNewLevelBest = (_bestLevel ?? 0) < _game.level;
    final isNewScoreBest = await LocalStorage.instance.updateBestScore(
      MemoryGridScreen.gameId,
      _game.score,
      lowerIsBetter: false,
    );
    if (isNewLevelBest) {
      await LocalStorage.instance.saveStatistic(
        'memory_best_level',
        _game.level,
      );
    }
    await LocalStorage.instance.recordSession(MemoryGridScreen.gameId);
    _bestLevel = LocalStorage.instance.getStatistic('memory_best_level');
    _bestScore =
        LocalStorage.instance.getBestScore(MemoryGridScreen.gameId) ?? 0;
    _newBest = isNewScoreBest;
    if (mounted) setState(() {});
  }

  void _playAgain() {
    setState(() {
      _game = MemoryGridGame();
      _game.startLevel();
      _newBest = false;
      _saved = false;
      _wrongIndex = -1;
    });
    _scheduleShow();
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      title: 'Memory Grid',
      gameId: MemoryGridScreen.gameId,
      bestLabel: _bestLevel != null ? 'Best Lv $_bestLevel' : null,
      child: _game.phase == MemoryGridPhase.done
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best score $_bestScore · Best level $_bestLevel',
                stats: [
                  ('Level reached', '${_game.level}'),
                  ('Pattern', '${_game.pattern.length} cells'),
                ],
              ),
              onPlayAgain: _playAgain,
              onHome: () => Navigator.of(context).maybePop(),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: HudBar(
                    children: [
                      HudChip(label: 'Level', value: '${_game.level}'),
                      HudChip(label: 'Score', value: '${_game.score}'),
                      HudChip(
                        label: 'Cells',
                        value:
                            '${_game.revealed.length}/${_game.pattern.length}',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _game.phase == MemoryGridPhase.showing
                      ? (_game.ordered ? 'Memorize the numbered order' : 'Memorize the highlighted cells')
                      : (_game.ordered ? 'Tap in memorized order' : 'Reproduce the pattern'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = _game.gridSize;
                        return GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: size * size,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: size,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                          itemBuilder: (context, index) =>
                              _buildCell(index, constraints.maxWidth / size),
                        );
                      },
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
    );
  }

  Widget _buildCell(int index, double cellSize) {
    final scheme = Theme.of(context).colorScheme;
    final inPattern = _game.pattern.contains(index);
    final isRevealed = _game.revealed.contains(index);
    final isWrong = index == _wrongIndex;

    Color color = scheme.surfaceContainerHighest;
    if (_game.phase == MemoryGridPhase.showing && inPattern) {
      color = scheme.primary;
    } else if (isRevealed) {
      color = scheme.primaryContainer;
    }
    if (isWrong) color = Theme.of(context).colorScheme.error;

    return TweenAnimationBuilder<double>(
      tween: Tween(
        begin: _game.phase == MemoryGridPhase.showing && inPattern ? 0.3 : 1.0,
        end: 1.0,
      ),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(cellSize * 0.22),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(cellSize * 0.22),
              onTap: () => _onCellTap(index),
              child: _game.ordered && _game.phase == MemoryGridPhase.showing && inPattern
                  ? Center(child: Text('${_game.pattern.indexOf(index) + 1}', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w900)))
                  : isRevealed
                  ? Icon(
                      Icons.check,
                      size: cellSize * 0.4,
                      color: scheme.onPrimaryContainer,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}