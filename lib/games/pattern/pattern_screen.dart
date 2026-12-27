import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/shape_glyph.dart';
import 'pattern_game.dart';

/// Game 8 — Pattern: what comes next in the sequence?
class PatternScreen extends StatefulWidget {
  const PatternScreen({super.key});

  static const gameId = 'pattern';

  @override
  State<PatternScreen> createState() => _PatternScreenState();
}

class _PatternScreenState extends GameScreenState<PatternScreen> {
  late PatternGame _game;
  int? _bestLevel;
  int _bestScore = 0;
  bool _newBest = false;
  bool _flashCorrect = false;
  bool _flashWrong = false;
  bool _lockInput = false;
  bool _saved = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _game = PatternGame();
    _game.generate();
    _bestLevel = LocalStorage.instance.getStatistic('pattern_best_level');
    _bestScore = LocalStorage.instance.getBestScore(PatternScreen.gameId) ?? 0;
  }

  @override
  void handleAppPaused() {
    _lockInput = false;
  }

  void _onOption(int index) {
    if (_lockInput || _game.finished) return;
    final result = _game.answer(index);
    switch (result) {
      case PatternAnswerResult.ignored:
        return;
      case PatternAnswerResult.correct:
        SoundService.correct();
        setState(() {
          _flashCorrect = true;
          _flashWrong = false;
          _lockInput = true;
        });
        Future.delayed(const Duration(milliseconds: 450), () {
          if (mounted) {
            setState(() {
              _flashCorrect = false;
              _lockInput = false;
            });
          }
        });
      case PatternAnswerResult.wrong:
        SoundService.wrong();
        setState(() {
          _flashWrong = true;
          _flashCorrect = false;
          _lockInput = true;
        });
        Future.delayed(const Duration(milliseconds: 450), () {
          if (!mounted) return;
          setState(() {
            _flashWrong = false;
            _lockInput = false;
          });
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
      PatternScreen.gameId,
      _game.score,
      lowerIsBetter: false,
    );
    if (isNewLevelBest) {
      await LocalStorage.instance.saveStatistic('pattern_best_level', _game.level);
    }
    await LocalStorage.instance.recordSession(PatternScreen.gameId, score: _game.score, newBest: isNewScoreBest, mode: 'classic');
    _bestLevel = LocalStorage.instance.getStatistic('pattern_best_level');
    _bestScore = LocalStorage.instance.getBestScore(PatternScreen.gameId) ?? 0;
    _newBest = isNewScoreBest;
      _saving = false;
    if (mounted) setState(() {});
  }

  void _playAgain() {
    if (_saving) return;
    setState(() {
      _game = PatternGame();
      _game.generate();
      _newBest = false;
      _saved = false;
      _flashCorrect = false;
      _flashWrong = false;
      _lockInput = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final question = _game.current!;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.finished) ? toggleManualPause : null,
      title: 'Pattern',
      gameId: PatternScreen.gameId,
      bestLabel: _bestLevel != null ? 'Best Lv $_bestLevel' : null,
      child: _game.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best score $_bestScore · Best level $_bestLevel',
                stats: [
                  ('Level reached', '${_game.level}'),
                  ('Best streak', '${_game.bestStreak}'),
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
                  'What comes next?',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Spacer(),
                _SequenceRow(question: question),
                const Spacer(),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Column(
                    children: [
                      if (_flashCorrect)
                        Text(
                          'Correct!',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                      if (_flashWrong)
                        Text(
                          'Wrong',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      const SizedBox(height: 10),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 4,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        children: [
                          for (var i = 0; i < question.options.length; i++)
                            _OptionGlyph(
                              item: question.options[i],
                              onTap: () => _onOption(i),
                            ),
                        ],
                      ),
                    ],
                  ),
                )),
              ],
            ),
    );
  }
}

class _SequenceRow extends StatelessWidget {
  const _SequenceRow({required this.question});

  final PatternQuestion question;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in question.sequence) _ItemGlyph(item: item),
          Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                '?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemGlyph extends StatelessWidget {
  const _ItemGlyph({required this.item});

  final PatternItem item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: ShapeGlyph(
                shape: item.shape,
                color: PatternGame.colorFor(item.colorIndex),
                rotationDeg: item.rotationDeg,
                scale: item.size * 0.7,
              ),
            ),
            if (item.number != null)
              Text(
                '${item.number}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OptionGlyph extends StatelessWidget {
  const _OptionGlyph({required this.item, required this.onTap});

  final PatternItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: ShapeGlyph(
                  shape: item.shape,
                  color: PatternGame.colorFor(item.colorIndex),
                  rotationDeg: item.rotationDeg,
                  scale: item.size * 0.55,
                ),
              ),
              if (item.number != null)
                Text(
                  '${item.number}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}