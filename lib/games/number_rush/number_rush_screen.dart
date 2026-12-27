import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'number_rush_game.dart';

/// Game 3 — Number Rush: tap 1 → 2 → 3 → … as fast as you can.
class NumberRushScreen extends StatefulWidget {
  const NumberRushScreen({super.key});

  static const gameId = 'number_rush';

  @override
  State<NumberRushScreen> createState() => _NumberRushScreenState();
}

class _NumberRushScreenState extends GameScreenState<NumberRushScreen> {
  final NumberRushGame _game = NumberRushGame();
  Timer? _tick;
  int _remainingMs = 0;
  int _totalMs = 0;
  int _bestScore = 0;
  bool _newBest = false;
  bool _saved = false;
  bool _saving = false;
  int? _wrongValue;
  int _roundsDone = 0;

  @override
  void initState() {
    super.initState();
    _bestScore =
        LocalStorage.instance.getBestScore(NumberRushScreen.gameId) ?? 0;
    _game.start();
    _beginRound();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _tick?.cancel();
    if (!_game.finished) {
      // Freeze the remaining time; resume on return.
    }
  }

  @override
  void handleAppResumed() {
    if (!_game.finished) _startTick();
  }

  void _beginRound() {
    _totalMs = NumberRushGame.timeLimitFor(_game.round) * 1000;
    _remainingMs = _totalMs;
    _startTick();
  }

  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() {
        _remainingMs = (_remainingMs - 100).clamp(0, _totalMs).toInt();
        if (_remainingMs == 0) {
          _tick?.cancel();
          _game.fail();
          _finish();
        }
      });
    });
  }

  void _onTileTap(int value, int index) {
    final result = _game.tap(value);
    switch (result) {
      case NumberRushTapResult.ignored:
        return;
      case NumberRushTapResult.correct:
        SoundService.correct();
        if (_game.roundComplete) {
          setState(() {
            _game.completeRound(_remainingMs);
            _roundsDone++;
          });
          _beginRound();
        } else {
          setState(() {});
        }
      case NumberRushTapResult.wrong:
        SoundService.wrong();
        setState(() {
          _wrongValue = value;
          _remainingMs = (_remainingMs - 2000).clamp(0, _totalMs).toInt();
        });
        Timer(const Duration(milliseconds: 250), () {
          if (mounted) setState(() => _wrongValue = null);
        });
    }
  }

  Future<void> _finish() async {
    if (!_saved) {
      _saved = true;
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        NumberRushScreen.gameId,
        _game.score,
        lowerIsBetter: false,
      );
      await LocalStorage.instance.recordSession(NumberRushScreen.gameId, score: _game.score, newBest: isNewBest, mode: 'classic');
      _bestScore =
          LocalStorage.instance.getBestScore(NumberRushScreen.gameId) ?? 0;
      _newBest = isNewBest;
      _saving = false;
      if (mounted) setState(() {});
    }
  }

  void _playAgain() {
    if (_saving) return;
    setState(() {
      _saved = false;
      _newBest = false;
      _roundsDone = 0;
      _game
        ..score = 0
        ..totalMistakes = 0
        ..round = 1
        ..finished = false;
      _game.start();
    });
    _beginRound();
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.finished) ? toggleManualPause : null,
      title: 'Number Rush',
      gameId: NumberRushScreen.gameId,
      bestLabel: _bestScore > 0 ? 'Best $_bestScore' : null,
      child: _game.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best $_bestScore',
                stats: [
                  ('Rounds', '$_roundsDone'),
                  ('Mistakes', '${_game.totalMistakes}'),
                ],
              ),
              onPlayAgain: _playAgain,
              onHome: () => Navigator.of(context).maybePop(),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      HudBar(
                        children: [
                          HudChip(label: 'Round', value: '${_game.round}'),
                          HudChip(label: 'Score', value: '${_game.score}'),
                          HudChip(
                            label: 'Next',
                            value: '${_game.nextNumber}',
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CountdownBar(
                        remainingMs: _remainingMs,
                        totalMs: _totalMs,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_game.reverse ? "REVERSE" : "ASCENDING"}${_game.moving ? " / SHUFFLE" : ""} • Tap ${_game.nextNumber}',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _buildBoard(context),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildBoard(BuildContext context) {
    final count = _game.board.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = count <= 9 ? 3 : count <= 16 ? 4 : 5;
        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          itemCount: count,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: size,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final value = _game.board[index];
            final isNext = value == _game.nextNumber;
            final isWrong = value == _wrongValue;
            return _NumberTile(
              value: value,
              highlighted: isNext && _game.round <= 2,
              cleared: _game.isCleared(value),
              wrong: isWrong,
              onTap: () => _onTileTap(value, index),
            );
          },
        );
      },
    );
  }
}

class _NumberTile extends StatelessWidget {
  const _NumberTile({
    required this.value,
    required this.highlighted,
    required this.cleared,
    required this.wrong,
    required this.onTap,
  });

  final int value;
  final bool highlighted;
  final bool cleared;
  final bool wrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = wrong
        ? Theme.of(context).colorScheme.error
        : highlighted
            ? scheme.primary
            : scheme.surfaceContainer;
    final textColor = wrong || highlighted ? scheme.onPrimary : scheme.onSurface;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.94, end: 1.0),
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      builder: (context, scale, child) => Transform.scale(
        scale: highlighted || wrong ? scale : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
            border: highlighted
                ? Border.all(color: scheme.primary, width: 2)
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: cleared ? null : onTap,
              child: Center(
                child: Text(
                  cleared ? '✓' : '$value',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}