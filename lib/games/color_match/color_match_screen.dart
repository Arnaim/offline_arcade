import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'color_match_game.dart';

/// Game 4 — Color Match: a Stroop-style challenge.
class ColorMatchScreen extends StatefulWidget {
  const ColorMatchScreen({super.key});

  static const gameId = 'color_match';

  @override
  State<ColorMatchScreen> createState() => _ColorMatchScreenState();
}

class _ColorMatchScreenState extends GameScreenState<ColorMatchScreen> {
  final ColorMatchGame _game = ColorMatchGame();
  Timer? _tick;
  int _bestScore = 0;
  bool _newBest = false;
  bool _saved = false;
  bool _saving = false;
  int _flashPoints = 0;
  bool _symbolAssist = false;
  static const _symbols = ['▲', '●', '■', '◆'];
  bool _flashWrong = false;

  @override
  void initState() {
    super.initState();
    _bestScore = LocalStorage.instance.getBestScore(ColorMatchScreen.gameId) ?? 0;
    _game.nextQuestion();
    _startTick();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _tick?.cancel();
  }

  @override
  void handleAppResumed() {
    if (!_game.finished) _startTick();
  }

  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() {
        _game.tick(100);
        if (_game.finished) {
          _tick?.cancel();
          _finish();
        }
      });
    });
  }

  void _onAnswer(ColorName picked) {
    if (_game.finished) return;
    final points = _game.answer(picked);
    if (points > 0) {
      SoundService.correct();
      setState(() {
        _flashPoints = points;
        _flashWrong = false;
      });
    } else {
      SoundService.wrong();
      setState(() {
        _flashPoints = 0;
        _flashWrong = true;
      });
    }
    if (_game.finished) {
      _tick?.cancel();
      _finish();
    }
  }

  Future<void> _finish() async {
    if (!_saved) {
      _saved = true;
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        ColorMatchScreen.gameId,
        _game.score,
        lowerIsBetter: false,
      );
      await LocalStorage.instance.recordSession(ColorMatchScreen.gameId, score: _game.score, newBest: isNewBest, mode: 'classic');
      _bestScore = LocalStorage.instance.getBestScore(ColorMatchScreen.gameId) ?? 0;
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
      _flashPoints = 0;
      _flashWrong = false;
      _game
        ..remainingMs = _game.sessionMs
        ..score = 0
        ..combo = 0
        ..bestCombo = 0
        ..answered = 0
        ..correct = 0
        ..finished = false;
      _game.nextQuestion();
    });
    _startTick();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.finished) ? toggleManualPause : null,
      title: 'Color Match',
      gameId: ColorMatchScreen.gameId,
      bestLabel: _bestScore > 0 ? 'Best $_bestScore' : null,
      child: _game.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best $_bestScore',
                stats: [
                  ('Accuracy', '${(_game.accuracy * 100).round()}%'),
                  ('Max combo', '${_game.bestCombo}'),
                  ('Questions', '${_game.answered}'),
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
                          HudChip(label: 'Score', value: '${_game.score}'),
                          HudChip(
                            label: 'Combo',
                            value: _game.combo > 1 ? '×${_game.combo}' : '—',
                            color: scheme.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CountdownBar(
                        remainingMs: _game.remainingMs,
                        totalMs: _game.sessionMs,
                      ),
                    ],
                  ),
                ),
                SwitchListTile(dense: true, title: const Text('Symbol assist'), value: _symbolAssist, onChanged: (v) => setState(() => _symbolAssist = v)),
                const Spacer(),
                Text(
                  _game.current!.rule == ColorMatchRule.ink
                      ? 'TAP THE TEXT COLOR'
                      : 'TAP THE WORD',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 12),child: FittedBox(fit: BoxFit.scaleDown,child: AnimatedSwitcher(
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: ScaleTransition(scale: anim, child: child),
                  ),
                  child: Text(
                    _game.current!.word.label,
                    key: ValueKey('${_game.answered}_${_game.current!.word}'),
                    style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w900,
                      color: _game.current!.ink.color,
                    ),
                  ),
                ))),
                if (_symbolAssist) Text(_symbols[_game.current!.ink.index], style: const TextStyle(fontSize: 26)),
                const SizedBox(height: 12),
                AnimatedOpacity(
                  opacity: _flashPoints > 0 ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Text(
                    '+$_flashPoints',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ),
                AnimatedOpacity(
                  opacity: _flashWrong ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: Text(
                    'Wrong! −2s',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Row(
                        children: ColorName.values
                            .take(2)
                            .map((c) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5),
                                    child: _AnswerChip(
                                      color: c,
                                      symbol: _symbolAssist ? _symbols[c.index] : null,
                                      onTap: () => _onAnswer(c),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: ColorName.values
                            .skip(2)
                            .map((c) => Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5),
                                    child: _AnswerChip(
                                      color: c,
                                      symbol: _symbolAssist ? _symbols[c.index] : null,
                                      onTap: () => _onAnswer(c),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _AnswerChip extends StatelessWidget {
  const _AnswerChip({required this.color, required this.onTap, this.symbol});

  final String? symbol;

  final ColorName color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                symbol == null ? color.label : '$symbol ${color.label}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}