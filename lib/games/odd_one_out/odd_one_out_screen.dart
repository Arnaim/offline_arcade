import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/shape_glyph.dart';
import 'odd_one_out_game.dart';

/// Game 5 — Odd One Out: spot the one different item in the grid.
class OddOneOutScreen extends StatefulWidget {
  const OddOneOutScreen({super.key});

  static const gameId = 'odd_one_out';

  @override
  State<OddOneOutScreen> createState() => _OddOneOutScreenState();
}

class _OddOneOutScreenState extends GameScreenState<OddOneOutScreen> {
  late OddOneOutGame _game;
  int? _bestLevel;
  int _bestScore = 0;
  bool _newBest = false;
  int? _wrongIndex;
  bool _revealCorrect = false;
  bool _saved = false;
  bool _saving = false;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    _game = OddOneOutGame();
    _game.generate();
    _bestLevel = LocalStorage.instance.getStatistic('odd_best_level');
    _bestScore = LocalStorage.instance.getBestScore(OddOneOutScreen.gameId) ?? 0;
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _feedbackTimer?.cancel();
    _wrongIndex = null;
    _revealCorrect = false;
    if (_game.finished) _finish();
  }

  void _onTap(int index) {
    if (_revealCorrect || _wrongIndex != null) return;
    final result = _game.tap(index);
    switch (result) {
      case OddTapResult.ignored:
        return;
      case OddTapResult.correct:
        SoundService.correct();
        setState(() => _revealCorrect = true);
        _feedbackTimer?.cancel();
        _feedbackTimer = Timer(const Duration(milliseconds: 550), () {
          if (mounted) setState(() => _revealCorrect = false);
        });
      case OddTapResult.wrong:
        SoundService.wrong();
        setState(() => _wrongIndex = index);
        _feedbackTimer?.cancel();
        _feedbackTimer = Timer(const Duration(milliseconds: 450), () {
          if (!mounted) return;
          setState(() => _wrongIndex = null);
          if (_game.finished) _finish();
        });
        if (_game.finished) _finish();
    }
  }

  Future<void> _finish() async {
    if (_saved) return;
    _saved = true;
      _saving = true;
    final isNewLevelBest = (_bestLevel ?? 0) < _game.level;
    final isNewScoreBest = await LocalStorage.instance.updateBestScore(
      OddOneOutScreen.gameId,
      _game.score,
      lowerIsBetter: false,
    );
    if (isNewLevelBest) {
      await LocalStorage.instance.saveStatistic('odd_best_level', _game.level);
    }
    await LocalStorage.instance.recordSession(OddOneOutScreen.gameId, score: _game.score, newBest: isNewScoreBest, mode: 'classic');
    _bestLevel = LocalStorage.instance.getStatistic('odd_best_level');
    _bestScore = LocalStorage.instance.getBestScore(OddOneOutScreen.gameId) ?? 0;
    _newBest = isNewScoreBest;
      _saving = false;
    if (mounted) setState(() {});
  }

  void _playAgain() {
    if (_saving) return;
    setState(() {
      _game = OddOneOutGame();
      _game.generate();
      _newBest = false;
      _saved = false;
      _wrongIndex = null;
      _revealCorrect = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.finished) ? toggleManualPause : null,
      title: 'Odd One Out',
      gameId: OddOneOutScreen.gameId,
      bestLabel: _bestLevel != null ? 'Best Lv $_bestLevel' : null,
      child: _game.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best score $_bestScore · Best level $_bestLevel',
                stats: [
                  ('Level reached', '${_game.level}'),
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
                        label: 'Lives',
                        value: List.generate(
                          3,
                          (i) => i < _game.lives ? '●' : '○',
                        ).join(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Find the odd one out',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final size = OddOneOutGame.gridSizeFor(_game.level);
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
                              _buildItem(context, index, size),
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

  Widget _buildItem(BuildContext context, int index, int gridSize) {
    final spec = _game.items[index];
    final isWrong = index == _wrongIndex;
    final scheme = Theme.of(context).colorScheme;

    final borderColor = isWrong
        ? Theme.of(context).colorScheme.error
        : _revealCorrect
            ? scheme.primary
            : Colors.transparent;

    Widget content = Center(
      child: SizedBox(
        width: gridSize <= 3 ? 46 : 34,
        height: gridSize <= 3 ? 46 : 34,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: ShapeGlyph(
                shape: spec.shape,
                color: scheme.primary,
                rotationDeg: spec.rotationDeg,
                scale: spec.scale,
                opacity: spec.opacity,
                split: spec.split,
              ),
            ),
            if (spec.digit > 0)
              Text(
                '${spec.digit}',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimary,
                ),
              ),
          ],
        ),
      ),
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _onTap(index),
          child: content,
        ),
      ),
    );
  }
}