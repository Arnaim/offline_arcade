import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'number_merge_game.dart';

/// Game 9 — Number Merge: swipe to slide and merge matching tiles.
class NumberMergeScreen extends StatefulWidget {
  const NumberMergeScreen({super.key});

  static const gameId = 'number_merge';

  @override
  State<NumberMergeScreen> createState() => _NumberMergeScreenState();
}

class _NumberMergeScreenState extends GameScreenState<NumberMergeScreen> {
  NumberMergeBoard _board = NumberMergeBoard();
  bool _saving = false;
  String get _scoreId => _board.dimension == 4 ? NumberMergeScreen.gameId : 'number_merge_${_board.dimension}';
  int _bestScore = 0;
  bool _newBest = false;
  bool _saved = false;
  bool _gameOver = false;
  bool _wonFlash = false;
  int _lastGain = 0;
  Offset _swipeDelta = Offset.zero;

  @override
  void initState() {
    super.initState();
    _bestScore = LocalStorage.instance.getBestScore(_scoreId) ?? 0;
    final saved = LocalStorage.instance.loadGameState(_scoreId);
    if (saved != null && _board.restore(saved)) {
      _wonFlash = _board.hasWon;
      if (_board.isGameOver) { _board.reset(); _wonFlash = false; }
    }
  }

  void _saveBoard() {
    if (_gameOver) {
      LocalStorage.instance.clearGameState(_scoreId);
    } else {
      LocalStorage.instance.saveGameState(_scoreId, _board.encode());
    }
  }

  void _onSwipe(MergeDirection direction) {
    if (_gameOver) return;
    final result = _board.move(direction);
    if (!result.moved) return;
    SoundService.tap();
    setState(() {
      _lastGain = result.gained;
      if (_board.hasWon && !_wonFlash) _wonFlash = true;
      if (_board.isGameOver) {
        _gameOver = true;
        _finish();
      }
    });
    _saveBoard();
  }

  Future<void> _finish() async {
    if (!_saved) {
      _saved = true;
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        _scoreId,
        _board.score,
        lowerIsBetter: false,
      );
      await LocalStorage.instance.recordSession(NumberMergeScreen.gameId, score: _board.score, newBest: isNewBest, mode: _board.dimension == 4 ? 'classic' : '${_board.dimension}x${_board.dimension}');
      _bestScore =
          LocalStorage.instance.getBestScore(_scoreId) ?? 0;
      _newBest = isNewBest;
      _saving = false;
      if (mounted) setState(() {});
    }
  }

  void _playAgain() {
    if (_saving) return;
    setState(() {
      _board.reset();
      _saved = false;
      _newBest = false;
      _gameOver = false;
      _wonFlash = false;
      _lastGain = 0;
    });
    _saveBoard();
  }

  void _changeSize(int dimension) {
    if (_saving || dimension == _board.dimension) return;
    _saveBoard();
    setState(() {
      _board = NumberMergeBoard(dimension: dimension);
      final saved = LocalStorage.instance.loadGameState(_scoreId);
      if (saved != null) _board.restore(saved);
      if (_board.isGameOver) _board.reset();
      _bestScore = LocalStorage.instance.getBestScore(_scoreId) ?? 0;
      _lastGain = 0; _newBest = false; _saved = false; _gameOver = false; _wonFlash = _board.hasWon;
    });
  }

  void _undo() {
    if (_gameOver) return;
    if (_board.undo()) {
      SoundService.tap();
      setState(() { _lastGain = 0; _wonFlash = _board.hasWon; });
      _saveBoard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_gameOver) ? toggleManualPause : null,
      title: 'Number Merge',
      gameId: NumberMergeScreen.gameId,
      bestLabel: _bestScore > 0 ? 'Best $_bestScore' : null,
      child: _gameOver ? GameResultPanel(
        data: GameResultData(score: _board.score, isNewBest: _newBest, bestLabel: 'Best $_bestScore', stats: [('Merged to', '${_board.cells.map((c) => c?.value ?? 0).reduce(math.max)}')]),
        onPlayAgain: _playAgain, onHome: () => Navigator.of(context).maybePop(),
      ) : Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: HudBar(
              children: [
                HudChip(
                  label: 'Score',
                  value: '${_board.score}',
                  color: scheme.primary,
                ),
                if (_lastGain > 0)
                  AnimatedScore(value: _lastGain)
                else
                  HudChip(label: 'Best', value: '$_bestScore'),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Swipe to slide · merge equal tiles',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          Wrap(spacing: 8, children: [for (final size in [3,4,5]) ChoiceChip(label: Text('$size×$size'), selected: _board.dimension == size, onSelected: (selected) { if (selected) _changeSize(size); })]),
          const SizedBox(height: 6),
          if (_wonFlash)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '2048! Keep going',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => _swipeDelta = Offset.zero,
                        onPanUpdate: (details) => _swipeDelta += details.delta,
                        onPanCancel: () => _swipeDelta = Offset.zero,
                        onPanEnd: (_) {
                          final delta = _swipeDelta;
                          _swipeDelta = Offset.zero;
                          if (delta.distance < 16) return;
                          if (delta.dx.abs() > delta.dy.abs()) {
                            _onSwipe(delta.dx < 0 ? MergeDirection.left : MergeDirection.right);
                          } else {
                            _onSwipe(delta.dy < 0 ? MergeDirection.up : MergeDirection.down);
                          }
                        },
                        child: _Board(
                          board: _board,
                          width: constraints.maxWidth,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Undo',
                    onPressed: _undo,
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Restart',
                    onPressed: () {
                      SoundService.tap();
                      _playAgain();
                    },
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Move left',
                    onPressed: () => _onSwipe(MergeDirection.left),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Move up',
                    onPressed: () => _onSwipe(MergeDirection.up),
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Move down',
                    onPressed: () => _onSwipe(MergeDirection.down),
                    icon: const Icon(Icons.arrow_downward),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Move right',
                    onPressed: () => _onSwipe(MergeDirection.right),
                    icon: const Icon(Icons.arrow_forward),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.board, required this.width});

  final NumberMergeBoard board;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Current position of every tile (by stable id), derived from the grid.
    final tileMap = <int, (int, int)>{};
    for (var i = 0; i < board.cells.length; i++) {
      final cell = board.cells[i];
      if (cell != null) tileMap[cell.id] = (i ~/ board.dimension, i % board.dimension);
    }

    return Stack(
      children: [
        // Grid background
        Positioned.fill(
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            itemCount: board.dimension * board.dimension,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: board.dimension,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, index) => Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        // Tiles, animated by stable ids.
        for (final entry in tileMap.entries)
          AnimatedPositioned(
            key: ValueKey(entry.key),
            duration: const Duration(milliseconds: 130),
            curve: Curves.easeOut,
            left: entry.value.$2 * (width / board.dimension) + 4,
            top: entry.value.$1 * (width / board.dimension) + 4,
            width: _tileSize(width),
            height: _tileSize(width),
            child: _Tile(value: board.cellAt(entry.value.$1, entry.value.$2)!.value),
          ),
      ],
    );
  }

  double _tileSize(double boardWidth) => boardWidth / board.dimension - 8;
}

class _Tile extends StatelessWidget {
  const _Tile({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final log2 = value == 0 ? 0 : (value.bitLength - 1);
    final t = (log2 / 11).clamp(0.0, 1.0).toDouble();
    final color = Color.lerp(scheme.primaryContainer, scheme.primary, t)!;
    final textColor = t > 0.55 ? scheme.onPrimary : scheme.onPrimaryContainer;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.2, end: 1),
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(
          '$value',
          style: TextStyle(
            fontSize: value >= 100 ? 18 : 24,
            fontWeight: FontWeight.w800,
            color: textColor,
          ),
        )),
      ),
    );
  }
}