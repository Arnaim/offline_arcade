import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'quick_math_game.dart';

/// Game 7 — Quick Math: answer simple arithmetic fast.
class QuickMathScreen extends StatefulWidget {
  const QuickMathScreen({super.key});

  static const gameId = 'quick_math';

  @override
  State<QuickMathScreen> createState() => _QuickMathScreenState();
}

class _QuickMathScreenState extends GameScreenState<QuickMathScreen> {
  QuickMathGame _game = QuickMathGame();
  int _mode = 0;
  String get _scoreId => _mode == 0 ? QuickMathScreen.gameId : 'quick_math_mode_$_mode';
  Timer? _tick;
  int _remainingMs = 0;
  int _totalMs = 0;
  int _bestScore = 0;
  bool _newBest = false;
  bool _saved = false;
  bool _saving = false;
  bool _timeoutPending = false;
  int? _wrongOption;

  @override
  void initState() {
    super.initState();
    _bestScore = LocalStorage.instance.getBestScore(QuickMathScreen.gameId) ?? 0;
    _game.generate(0);
    _beginQuestion();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _tick?.cancel();
    _timeoutPending = false;
  }

  @override
  void handleAppResumed() {
    if (!_game.finished) _startTick();
  }

  void _beginQuestion() {
    _totalMs = _game.timeLimit * 1000;
    _remainingMs = _totalMs;
    _timeoutPending = false;
    _startTick();
  }

  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      setState(() {
        _remainingMs = (_remainingMs - 100).clamp(0, _totalMs).toInt();
        if (_remainingMs == 0 && !_timeoutPending) {
          _timeoutPending = true;
          _tick?.cancel();
          _onTimeout();
        }
      });
    });
  }

  void _onTimeout() {
    SoundService.wrong();
    setState(() => _game.answer(-1)); // counts as a wrong answer
    _afterAnswer();
  }

  void _onAnswer(int option) {
    final result = _game.answer(option);
    switch (result) {
      case AnswerResult.ignored:
        return;
      case AnswerResult.correct:
        SoundService.correct();
        _afterAnswer();
      case AnswerResult.wrong:
        SoundService.wrong();
        setState(() => _wrongOption = option);
        Timer(const Duration(milliseconds: 250), () {
          if (mounted) setState(() => _wrongOption = null);
        });
        _afterAnswer();
    }
  }

  void _afterAnswer() {
    _tick?.cancel();
    if (_game.finished) {
      _finish();
    } else {
      _beginQuestion();
    }
  }

  Future<void> _finish() async {
    if (!_saved) {
      _saved = true;
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        _scoreId,
        _game.score,
        lowerIsBetter: false,
      );
      await LocalStorage.instance.saveStatistic(
        'quick_math_best_streak',
        maxOf(_game.bestStreak,
            LocalStorage.instance.getStatistic('quick_math_best_streak') ?? 0),
      );
      await LocalStorage.instance.recordSession(QuickMathScreen.gameId, score: _game.score, newBest: isNewBest, mode: ['classic','hard','survival'][_mode]);
      _bestScore =
          LocalStorage.instance.getBestScore(_scoreId) ?? 0;
      _newBest = isNewBest;
      _saving = false;
      if (mounted) setState(() {});
    }
  }

  static int maxOf(int a, int b) => a > b ? a : b;

  void _changeMode(int mode) {
    if (_saving) return;
    _tick?.cancel();
    setState(() {
      _mode = mode;
      _game = QuickMathGame(difficulty: mode == 1 ? 1 : 0, survival: mode == 2);
      _bestScore = LocalStorage.instance.getBestScore(_scoreId) ?? 0;
    });
    _playAgain();
  }

  void _playAgain() {
    if (_saving) return;
    setState(() {
      _saved = false;
      _newBest = false;
      _game
        ..questionIndex = 0
        ..streak = 0
        ..bestStreak = 0
        ..correct = 0
        ..answered = 0
        ..score = 0
        ..finished = false;
      _game.generate(0);
    });
    _beginQuestion();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final question = _game.current!;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.finished) ? toggleManualPause : null,
      title: 'Quick Math',
      gameId: QuickMathScreen.gameId,
      bestLabel: _bestScore > 0 ? 'Best $_bestScore' : null,
      child: _game.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best $_bestScore',
                stats: [
                  ('Accuracy', '${(_game.accuracy * 100).round()}%'),
                  ('Best streak', '${_game.bestStreak}'),
                  ('Correct', '${_game.correct}/${_game.answered}'),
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
                          HudChip(
                            label: 'Q',
                            value:
                                _game.survival ? '${_game.questionIndex + 1}' : '${_game.questionIndex + 1}/${QuickMathGame.totalQuestions}',
                          ),
                          HudChip(
                            label: 'Streak',
                            value: '${_game.streak}',
                            color: scheme.primary,
                          ),
                          HudChip(label: 'Score', value: '${_game.score}'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CountdownBar(
                        remainingMs: _remainingMs,
                        totalMs: _totalMs,
                      ),
                    ],
                  ),
                ),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Wrap(spacing: 6, children: [for (var i = 0; i < 3; i++) ChoiceChip(label: Text(['Classic', 'Hard', 'Survival'][i]), selected: _mode == i, onSelected: (selected) { if (selected && i != _mode) _changeMode(i); })])),
                const Spacer(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    question.prompt,
                    key: ValueKey(_game.questionIndex),
                    style: const TextStyle(
                      fontSize: 52,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Text(
                  '= ?',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 64,
                    children: [
                      for (final option in question.options)
                        _OptionButton(
                          value: option,
                          wrong: option == _wrongOption,
                          onTap: () => _onAnswer(option),
                        ),
                    ],
                  ),
                )),
              ],
            ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.value,
    required this.wrong,
    required this.onTap,
  });

  final int value;
  final bool wrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: wrong
          ? Theme.of(context).colorScheme.error
          : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Center(
          child: Text(
            '$value',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: wrong ? scheme.onError : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}