import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/shape_glyph.dart';
import 'ten_second_game.dart';

enum _RoundPhase { intro, playing, feedback, finished }

/// Game 10 — Ten Second Challenge: a new random micro-game every 10 seconds.
class TenSecondScreen extends StatefulWidget {
  const TenSecondScreen({super.key, this.createGame});

  final TenSecondGame Function()? createGame;

  static const gameId = 'ten_second';

  @override
  State<TenSecondScreen> createState() => _TenSecondScreenState();
}

class _TenSecondScreenState extends GameScreenState<TenSecondScreen>
    with SingleTickerProviderStateMixin {
  late final TenSecondGame _game = widget.createGame?.call() ?? TenSecondGame();
  final math.Random _random = math.Random();

  _RoundPhase _phase = _RoundPhase.intro;
  ChallengeSpec? _spec;
  int _remainingMs = 0;
  Timer? _tick;
  Timer? _phaseTimer;

  // Per-round progress.
  final Set<int> _tapped = {};
  int _nextNumber = 1;
  final Set<int> _revealed = {};
  bool _memoryInput = false;
  int _memoryPreviewGeneration = 0;
  static const _memoryPreviewDuration = Duration(milliseconds: 1800);
  int _pairIndex = 0;
  int _dotTaps = 0;
  Offset _dotPos = const Offset(0.3, 0.4);
  Offset _dotTarget = const Offset(0.7, 0.6);
  AnimationController? _dotCtrl;
  int? _flashWrongIndex;

  int _bestScore = 0;
  bool _newBest = false;
  bool _saved = false;
  bool _saving = false;
  int _roundsDone = 0;
  String? _feedbackText;
  bool _feedbackOk = false;

  @override
  void initState() {
    super.initState();
    _bestScore = LocalStorage.instance.getBestScore(TenSecondScreen.gameId) ?? 0;
    _nextRound();
  }

  @override
  void dispose() {
    _tick?.cancel();
    _phaseTimer?.cancel();
    _dotCtrl?.dispose();
    super.dispose();
  }

  @override
  void handleAppPaused() {
    _tick?.cancel();
    _phaseTimer?.cancel();
    _memoryPreviewGeneration++;
    _dotCtrl?.stop();
  }

  @override
  void handleAppResumed() {
    if (_phase == _RoundPhase.intro) {
      _phaseTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted && _phase == _RoundPhase.intro) _beginRound();
      });
    } else if (_phase == _RoundPhase.feedback) {
      if (_game.finished) {
        _finish();
      } else {
        _nextRound();
      }
    } else if (_phase == _RoundPhase.playing) {
      if (_spec?.type == ChallengeType.memoryGrid && !_memoryInput) {
        // Repaint the pattern after returning to the app; don't spend recall
        // time while the preview is covered by the pause overlay.
        setState(() {});
        _startMemoryPreview();
      } else {
        _startTick();
      }
    }
    if (_phase == _RoundPhase.playing &&
        _spec?.type == ChallengeType.movingTarget) {
      _dotCtrl?.repeat(reverse: true);
    }
  }

  // ---------------------------------------------------------------------------
  // Round flow
  // ---------------------------------------------------------------------------

  void _nextRound() {
    _phaseTimer?.cancel();
    _tick?.cancel();
    _memoryPreviewGeneration++;
    _dotCtrl?.stop();
    setState(() {
      _spec = _game.generateChallenge();
      _phase = _RoundPhase.intro;
      _tapped.clear();
      _revealed.clear();
      _memoryInput = false;
      _nextNumber = _spec!.type == ChallengeType.reverseOrder ? _spec!.targetCount! : 1;
      _pairIndex = 0;
      _dotTaps = 0;
      _flashWrongIndex = null;
      _feedbackText = null;
    });
    _phaseTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) _beginRound();
    });
  }

  void _beginRound() {
    setState(() {
      _phase = _RoundPhase.playing;
      _remainingMs = TenSecondGame.roundSeconds * 1000;
      _memoryInput = false;
    });
    if (_spec?.type == ChallengeType.memoryGrid) {
      _startMemoryPreview();
      return;
    }
    if (_spec?.type == ChallengeType.movingTarget) {
      _dotPos = _randomDot();
      _dotTarget = _randomDot();
      _dotCtrl ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..addListener(() {
        if (mounted && _phase == _RoundPhase.playing) {
          setState(() {
            _dotPos = Offset.lerp(_dotPos, _dotTarget, 0.05) ?? _dotPos;
          });
        }
      });
      _dotCtrl!.repeat(reverse: true);
    }
    _startTick();
  }

  /// Start the reveal clock only after the lit grid has been painted. The
  /// ten-second input timer begins after the preview, not during it.
  void _startMemoryPreview() {
    _phaseTimer?.cancel();
    _tick?.cancel();
    final generation = ++_memoryPreviewGeneration;
    bool current() => mounted &&
        generation == _memoryPreviewGeneration &&
        _phase == _RoundPhase.playing &&
        _spec?.type == ChallengeType.memoryGrid &&
        !_memoryInput && !manualPaused;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!current()) return;
      _phaseTimer = Timer(_memoryPreviewDuration, () {
        if (!current()) return;
        setState(() => _memoryInput = true);
        _startTick();
      });
    });
  }

  void _startTick() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (_phase != _RoundPhase.playing) return;
      setState(() {
        _remainingMs = math.max(0, _remainingMs - 100);
        if (_remainingMs == 0) _failRound();
      });
    });
  }

  void _completeRound() {
    if (_phase != _RoundPhase.playing) return;
    _tick?.cancel();
    _phaseTimer?.cancel();
    _dotCtrl?.stop();
    final bonus = TenSecondGame.bonusForRemaining(_remainingMs);
    _game.completeRound(_remainingMs);
    _roundsDone++;
    SoundService.correct();
    setState(() {
      _phase = _RoundPhase.feedback;
      _feedbackOk = true;
      _feedbackText = '+${TenSecondGame.basePoints() + bonus}';
    });
    _phaseTimer = Timer(const Duration(milliseconds: 850), () {
      if (mounted) _nextRound();
    });
  }

  void _failRound() {
    if (_phase != _RoundPhase.playing) return;
    _tick?.cancel();
    _phaseTimer?.cancel();
    _dotCtrl?.stop();
    _game.failRound();
    SoundService.wrong();
    setState(() {
      _phase = _RoundPhase.feedback;
      _feedbackOk = false;
      _feedbackText = _game.finished ? 'Game over' : '−1 life';
    });
    _phaseTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      if (_game.finished) {
        _finish();
      } else {
        _nextRound();
      }
    });
  }

  Future<void> _finish() async {
    setState(() => _phase = _RoundPhase.finished);
    if (!_saved) {
      _saved = true;
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        TenSecondScreen.gameId,
        _game.score,
        lowerIsBetter: false,
      );
      await LocalStorage.instance.recordSession(TenSecondScreen.gameId, score: _game.score, newBest: isNewBest, mode: 'classic');
      _bestScore =
          LocalStorage.instance.getBestScore(TenSecondScreen.gameId) ?? 0;
      _newBest = isNewBest;
      _saving = false;
      if (mounted) setState(() {});
    }
  }

  void _playAgain() {
    if (_saving) return;
    setState(() {
      _game
        ..round = 1
        ..score = 0
        ..lives = TenSecondGame.maxLives
        ..finished = false;
      _game.resetCombo();
      _saved = false;
      _newBest = false;
      _roundsDone = 0;
    });
    _nextRound();
  }

  Offset _randomDot() => Offset(
        0.15 + _random.nextDouble() * 0.7,
        0.2 + _random.nextDouble() * 0.6,
      );

  // ---------------------------------------------------------------------------
  // Challenge interactions
  // ---------------------------------------------------------------------------

  void _onTapCircle(int index) {
    if (_tapped.contains(index)) return;
    _tapped.add(index);
    SoundService.tap();
    setState(() {});
    if (_tapped.length == _spec!.targetCount) _completeRound();
  }

  void _onNumberOrder(int value) {
    if (value == _nextNumber) {
      SoundService.correct();
      final reverse = _spec!.type == ChallengeType.reverseOrder;
      _nextNumber += reverse ? -1 : 1;
      setState(() {});
      if (reverse ? _nextNumber < 1 : _nextNumber > _spec!.targetCount!) _completeRound();
    } else {
      _failRound();
    }
  }

  void _onMemoryTap(int index) {
    if (!_memoryInput) return;
    if (_spec!.pattern!.contains(index)) {
      if (_revealed.contains(index)) return;
      _revealed.add(index);
      SoundService.correct();
      setState(() {});
      if (_revealed.length == _spec!.targetCount!) _completeRound();
    } else {
      _failRound();
    }
  }

  void _onOddTap(int index) {
    if (index == _spec!.oddIndex) {
      SoundService.correct();
      _completeRound();
    } else {
      setState(() => _flashWrongIndex = index);
      _failRound();
    }
  }

  void _onTapShape(int index) {
    if (_spec!.shapes![index] == GlyphShape.circle) {
      if (_tapped.contains(index)) return;
      _tapped.add(index);
      SoundService.tap();
      setState(() {});
      if (_tapped.length == _spec!.targetCount!) _completeRound();
    } else {
      setState(() => _flashWrongIndex = index);
      _failRound();
    }
  }

  void _onCountAnswer(int answer) {
    if (answer == _spec!.answer) {
      SoundService.correct();
      _completeRound();
    } else {
      _failRound();
    }
  }

  void _onLargerTap(int picked) {
    final pair = _spec!.pairs![_pairIndex];
    final target = _spec!.type == ChallengeType.smallerNumber ? math.min(pair.$1, pair.$2) : math.max(pair.$1, pair.$2);
    if (picked == target) {
      SoundService.correct();
      _pairIndex++;
      setState(() {});
      if (_pairIndex >= _spec!.pairs!.length) _completeRound();
    } else {
      _failRound();
    }
  }

  void _onDotTap() {
    _dotTaps++;
    SoundService.correct();
    setState(() {
      _dotPos = _randomDot();
      _dotTarget = _randomDot();
    });
    if (_dotTaps >= _spec!.targetCount!) _completeRound();
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final spec = _spec!;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (_phase != _RoundPhase.finished) ? toggleManualPause : null,
      title: '10 Second Challenge',
      gameId: TenSecondScreen.gameId,
      bestLabel: _bestScore > 0 ? 'Best $_bestScore' : null,
      child: _phase == _RoundPhase.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best $_bestScore',
                stats: [
                  ('Rounds', '$_roundsDone'),
                  ('Lives left', '${_game.lives}'),
                  ('Best combo', '${_game.bestCombo}'),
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
                      HudChip(label: 'Round', value: '${_game.round}'),
                      HudChip(label: 'Score', value: '${_game.score}'),
                      HudChip(label: 'Combo', value: '${_game.combo}'),
                      HudChip(
                        label: 'Lives',
                        value: List.generate(
                          TenSecondGame.maxLives,
                          (i) => i < _game.lives ? '●' : '○',
                        ).join(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_phase == _RoundPhase.playing)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: CountdownBar(
                      remainingMs: _remainingMs,
                      totalMs: TenSecondGame.roundSeconds * 1000,
                    ),
                  )
                else
                  const SizedBox(height: 8),
                Expanded(child: _buildBody(context, spec)),
              ],
            ),
    );
  }

  Widget _buildBody(BuildContext context, ChallengeSpec spec) {
    switch (_phase) {
      case _RoundPhase.intro:
        return _IntroCard(
          round: _game.round,
          instruction: spec.instruction,
        );
      case _RoundPhase.feedback:
        return Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: Text(
              _feedbackText ?? '',
              key: ValueKey(_feedbackText),
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: _feedbackOk
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
            ),
          ),
        );
      case _RoundPhase.playing:
        switch (spec.type) {
          case ChallengeType.tapCircles:
            return _buildTapCircles(context, spec);
          case ChallengeType.reverseOrder:
          case ChallengeType.numberOrder:
            return _buildNumberOrder(context, spec);
          case ChallengeType.memoryGrid:
            return _buildMemoryGrid(context, spec);
          case ChallengeType.oddOneOut:
            return _buildOddOneOut(context, spec);
          case ChallengeType.tapShape:
            return _buildTapShape(context, spec);
          case ChallengeType.countTriangles:
          case ChallengeType.countObjects:
            return _buildCountObjects(context, spec);
          case ChallengeType.smallerNumber:
          case ChallengeType.largerNumber:
            return _buildLargerNumber(context, spec);
          case ChallengeType.movingTarget:
            return _buildMovingTarget(context, spec);
        }
      case _RoundPhase.finished:
        return const SizedBox.shrink();
    }
  }

  Widget _buildTapCircles(BuildContext context, ChallengeSpec spec) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < spec.positions!.length; i++)
              _PositionedCircle(
                key: ValueKey('circle_$i'),
                position: spec.positions![i],
                size: size,
                done: _tapped.contains(i),
                onTap: () => _onTapCircle(i),
              ),
          ],
        );
      },
    );
  }

  Widget _buildNumberOrder(BuildContext context, ChallengeSpec spec) {
    final count = spec.order!.length;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: _FittedChallengeGrid(
        count: count,
        columns: 3,
        spacing: 10,
        tile: (index) {
          final value = spec.order![index];
          final isNext = value == _nextNumber && spec.type != ChallengeType.reverseOrder;
          return _ChallengeTile(
            value: '$value',
            highlighted: isNext,
            onTap: () => _onNumberOrder(value),
          );
        },
      ),
    );
  }

  Widget _buildMemoryGrid(BuildContext context, ChallengeSpec spec) {
    final gridSize = spec.gridSize!;
    final scheme = Theme.of(context).colorScheme;
    final showing = !_memoryInput;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          Text(
            showing ? 'MEMORIZE THE LIT CELLS' : 'TAP THE CELLS YOU REMEMBER',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w800, color: scheme.onSurface),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _FittedChallengeGrid(
              columns: gridSize,
              count: gridSize * gridSize,
              spacing: 6,
              tile: (index) {
                final lit = showing && spec.pattern!.contains(index);
                final revealed = _revealed.contains(index);
                final color = lit ? scheme.primary : revealed
                    ? scheme.primaryContainer : scheme.surfaceContainerHighest;
                final label = lit ? 'Highlighted cell ${index + 1}' : revealed
                    ? 'Correct cell ${index + 1}' : 'Cell ${index + 1}';
                return Semantics(
                  label: label,
                  button: !showing,
                  child: Material(
                    key: ValueKey('memory_cell_$index'),
                    color: color,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: showing ? null : () => _onMemoryTap(index),
                      child: Center(
                        child: lit ? Icon(Icons.diamond, color: scheme.onPrimary)
                          : revealed ? Icon(Icons.check, color: scheme.onPrimaryContainer)
                          : null,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOddOneOut(BuildContext context, ChallengeSpec spec) {
    final gridSize = spec.gridSize!;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: _FittedChallengeGrid(
          count: gridSize * gridSize,
          columns: gridSize,
          spacing: 8,
          tile: (index) {
            final isOdd = index == spec.oddIndex;
            final isWrong = index == _flashWrongIndex;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: isWrong
                    ? Theme.of(context).colorScheme.error
                    : scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _onOddTap(index),
                  child: Center(
                    child: ShapeGlyph(
                      shape: GlyphShape.circle,
                      color: scheme.primary,
                      opacity: isOdd ? spec.oddShade! : 1,
                      scale: 0.7,
                    ),
                  ),
                ),
              ),
            );
          },
      ),
    );
  }

  Widget _buildTapShape(BuildContext context, ChallengeSpec spec) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: _FittedChallengeGrid(
        count: spec.totalItems!,
        columns: 3,
        spacing: 10,
        tile: (index) {
          final isCircle = spec.shapes![index] == GlyphShape.circle;
          final isDone = _tapped.contains(index);
          final isWrong = index == _flashWrongIndex;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: isWrong
                  ? Theme.of(context).colorScheme.error
                  : isDone
                      ? scheme.primaryContainer
                      : scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _onTapShape(index),
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: ShapeGlyph(
                          shape: spec.shapes![index],
                          color: isCircle ? scheme.primary : scheme.onSurfaceVariant,
                          scale: 0.8,
                        ),
                      ),
                      if (isDone)
                        Icon(
                          Icons.check,
                          size: 20,
                          color: scheme.onPrimaryContainer,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCountObjects(BuildContext context, ChallengeSpec spec) {
    final scheme = Theme.of(context).colorScheme;
    final answers = [
      spec.answer! - 2,
      spec.answer! - 1,
      spec.answer!,
      spec.answer! + 1,
    ].where((a) => a > 0).toSet().toList()..shuffle(math.Random(_game.round * 37 + spec.answer!));
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: _FittedChallengeGrid(
              count: spec.totalItems!,
              columns: 3,
              spacing: 10,
              tile: (index) => Container(
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: ShapeGlyph(
                      shape: spec.shapes![index],
                      color: scheme.primary,
                      scale: 0.8,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
          child: Row(
            children: [
              for (final a in answers)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _AnswerButton(
                      value: '$a',
                      onTap: () => _onCountAnswer(a),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLargerNumber(BuildContext context, ChallengeSpec spec) {
    final pair = spec.pairs![_pairIndex];
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(
            '${spec.type == ChallengeType.smallerNumber ? "SMALLER" : "LARGER"} • ${_pairIndex + 1}/${spec.pairs!.length}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: _BigNumber(
                  value: '${pair.$1}',
                  onTap: () => _onLargerTap(pair.$1),
                ),
              ),
              const SizedBox(width: 16),
              Text(
                'vs',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _BigNumber(
                  value: '${pair.$2}',
                  onTap: () => _onLargerTap(pair.$2),
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildMovingTarget(BuildContext context, ChallengeSpec spec) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            Positioned(
              left: _dotPos.dx * constraints.maxWidth - 26,
              top: _dotPos.dy * constraints.maxHeight - 26,
              child: GestureDetector(
                onTap: _onDotTap,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(alpha: 0.5),
                        blurRadius: 14,
                      ),
                    ],
                  ),
                  child: Icon(Icons.adjust, color: scheme.onPrimary, size: 30),
                ),
              ),
            ),
            Positioned(
              left: 24,
              bottom: 12,
              child: Text(
                '$_dotTaps/${spec.targetCount}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Fit every cell in the available play area, including the last row on
/// short or landscape displays. No scrolling in a timed challenge.
class _FittedChallengeGrid extends StatelessWidget {
  const _FittedChallengeGrid({required this.columns, required this.count,
    required this.spacing, required this.tile});

  final int columns, count;
  final double spacing;
  final Widget Function(int) tile;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final rows = (count + columns - 1) ~/ columns;
    final gap = math.min(spacing, math.min(box.maxWidth / (columns * 2),
      box.maxHeight / (rows * 2)));
    final side = math.max(0.0, math.min(
      (box.maxWidth - gap * (columns - 1)) / columns,
      (box.maxHeight - gap * (rows - 1)) / rows,
    ) - 0.01);
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      for (var r = 0; r < rows; r++) ...[
        if (r > 0) SizedBox(height: gap),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var c = 0; c < columns; c++) ...[
            if (c > 0) SizedBox(width: gap),
            SizedBox.square(dimension: side,
              child: r * columns + c < count ? tile(r * columns + c) : null),
          ],
        ]),
      ],
    ]));
  });
}

class _IntroCard extends StatelessWidget {
  const _IntroCard({required this.round, required this.instruction});

  final int round;
  final String instruction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ROUND $round',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                instruction,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '10 seconds',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PositionedCircle extends StatelessWidget {
  const _PositionedCircle({
    super.key,
    required this.position,
    required this.size,
    required this.done,
    required this.onTap,
  });

  final Offset position;
  final double size;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Positioned(
      left: position.dx * size - 30,
      top: position.dy * size - 30,
      child: AnimatedScale(
        scale: done ? 0 : 1,
        duration: const Duration(milliseconds: 200),
        child: GestureDetector(
          onTap: done ? null : onTap,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.35),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChallengeTile extends StatelessWidget {
  const _ChallengeTile({
    required this.value,
    required this.highlighted,
    required this.onTap,
  });

  final String value;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: highlighted ? scheme.primary : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Center(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: highlighted ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({required this.value, required this.onTap});

  final String value;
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
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BigNumber extends StatelessWidget {
  const _BigNumber({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Center(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );
  }
}