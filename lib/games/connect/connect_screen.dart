import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'connect_game.dart';

/// Game 6 — Connect: tap nodes in order and watch the path draw itself.
class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});

  static const gameId = 'connect';

  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends GameScreenState<ConnectScreen> {
  final ConnectGame _game = ConnectGame();
  Timer? _tick;
  int _elapsedMs = 0;
  int _bestScore = 0;
  bool _newBest = false;
  bool _saved = false;
  bool _saving = false;
  int? _wrongNumber;
  bool _roundFlash = false;
  int _roundsDone = 0;

  @override
  void initState() {
    super.initState();
    _bestScore = LocalStorage.instance.getBestScore(ConnectScreen.gameId) ?? 0;
    _game.generate();
    _startClock();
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
    if (!_game.finished) _startClock();
  }

  void _startClock() {
    _tick?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsedMs += 1000);
    });
  }

  void _onNodeTap(int number, {bool alternate = false}) {
    if (_roundFlash) return;
    final result = _game.tap(number, useAlternate: alternate);
    switch (result) {
      case ConnectTapResult.ignored:
        return;
      case ConnectTapResult.correct:
        SoundService.correct();
        setState(() {});
      case ConnectTapResult.roundComplete:
        SoundService.correct();
        setState(() {
          _roundsDone++;
          _roundFlash = true;
        });
        Timer(const Duration(milliseconds: 500), () {
          if (mounted) setState(() => _roundFlash = false);
        });
      case ConnectTapResult.wrong:
        SoundService.wrong();
        setState(() => _wrongNumber = number);
        Timer(const Duration(milliseconds: 250), () {
          if (mounted) setState(() => _wrongNumber = null);
        });
      case ConnectTapResult.lost:
        _tick?.cancel();
        SoundService.wrong();
        setState(() {});
        _finish();
    }
  }

  Future<void> _finish() async {
    if (!_saved) {
      _saved = true;
      _saving = true;
      final isNewBest = await LocalStorage.instance.updateBestScore(
        ConnectScreen.gameId,
        _game.score,
        lowerIsBetter: false,
      );
      await LocalStorage.instance.recordSession(ConnectScreen.gameId, score: _game.score, newBest: isNewBest, mode: 'classic');
      _bestScore = LocalStorage.instance.getBestScore(ConnectScreen.gameId) ?? 0;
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
      _elapsedMs = 0;
      _game
        ..score = 0
        ..round = 1
        ..finished = false;
      _game.generate();
    });
    _startClock();
  }

  @override
  Widget build(BuildContext context) {
    return GameScaffold(
      paused: manualPaused,
      onPauseToggle: (!_game.finished) ? toggleManualPause : null,
      title: 'Connect',
      gameId: ConnectScreen.gameId,
      bestLabel: _bestScore > 0 ? 'Best $_bestScore' : null,
      child: _game.finished
          ? GameResultPanel(
              data: GameResultData(
                score: _game.score,
                isNewBest: _newBest,
                bestLabel: 'Best $_bestScore',
                stats: [
                  ('Rounds', '$_roundsDone'),
                  ('Time', _formatTime(_elapsedMs)),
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
                      HudChip(
                        label: 'Next',
                        value: '${_game.nextTarget}',
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      HudChip(label: 'Score', value: '${_game.score}'),
                      HudChip(label: 'Time', value: _formatTime(_elapsedMs)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap or drag in order • avoid × • choose either branch',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onPanUpdate: (details) {
                            if (_game.finished || _roundFlash) return;
                            final branch = _game.alternate;
                            if (branch != null && branch.number == _game.nextTarget && (details.localPosition - Offset(branch.x * constraints.maxWidth, branch.y * constraints.maxHeight)).distance <= 24) {
                              _onNodeTap(branch.number, alternate: true);
                              return;
                            }
                            if (_wrongNumber != 0 && _game.obstacles.any((n) => (details.localPosition - Offset(n.x * constraints.maxWidth, n.y * constraints.maxHeight)).distance <= 20)) {
                              _onNodeTap(0);
                              return;
                            }
                            final node = _game.nodes[_game.nextTarget - 1];
                            final center = Offset(node.x * constraints.maxWidth, node.y * constraints.maxHeight);
                            if ((details.localPosition - center).distance <= 24) _onNodeTap(node.number);
                          },
                          child: AnimatedOpacity(
                          opacity: _roundFlash ? 0.35 : 1,
                          duration: const Duration(milliseconds: 300),
                          child: CustomPaint(
                            painter: _PathPainter(
                              nodes: _game.nodes,
                              progress: _game.nextTarget - 1,
                              lineColor:
                                  Theme.of(context).colorScheme.primary,
                            ),
                            child: Stack(
                              children: [
                                for (final obstacle in _game.obstacles)
                                  Positioned(left: obstacle.x * constraints.maxWidth - 20, top: obstacle.y * constraints.maxHeight - 20,
                                    child: Material(color: Theme.of(context).colorScheme.errorContainer, shape: const CircleBorder(), child: InkWell(
                                      customBorder: const CircleBorder(), onTap: () => _onNodeTap(0), child: const SizedBox(width: 40, height: 40, child: Icon(Icons.close))))),
                                if (_game.alternate case final branch?)
                                  Positioned(left: branch.x * constraints.maxWidth - 24, top: branch.y * constraints.maxHeight - 24,
                                    child: _NodeDot(number: branch.number, isNext: branch.number == _game.nextTarget, isWrong: false, onTap: () => _onNodeTap(branch.number, alternate: true))),
                                for (final node in _game.nodes)
                                  Positioned(
                                    left: node.x * constraints.maxWidth - 24,
                                    top: node.y * constraints.maxHeight - 24,
                                    child: _NodeDot(
                                      number: node.number,
                                      isNext:
                                          node.number == _game.nextTarget,
                                      isWrong: node.number == _wrongNumber,
                                      onTap: () => _onNodeTap(node.number),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ));
                      },
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  static String _formatTime(int ms) {
    final s = ms ~/ 1000;
    final m = s ~/ 60;
    final sec = s % 60;
    return '${m > 0 ? '$m:' : ''}${sec.toString().padLeft(2, '0')}s';
  }
}

class _NodeDot extends StatelessWidget {
  const _NodeDot({
    required this.number,
    required this.isNext,
    required this.isWrong,
    required this.onTap,
  });

  final int number;
  final bool isNext;
  final bool isWrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isWrong
        ? Theme.of(context).colorScheme.error
        : isNext
            ? scheme.primary
            : scheme.surfaceContainer;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: isNext ? 1.15 : 1),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      builder: (context, scale, child) => Transform.scale(
        scale: scale,
        child: Material(
          color: color,
          shape: const CircleBorder(),
          elevation: 2,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: isNext || isWrong
                        ? scheme.onPrimary
                        : scheme.onSurface,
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

/// Draws the completed portion of the path between tapped nodes.
class _PathPainter extends CustomPainter {
  _PathPainter({
    required this.nodes,
    required this.progress,
    required this.lineColor,
  });

  final List<ConnectNode> nodes;
  final int progress;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress < 1) return;
    final paint = Paint()
      ..color = lineColor.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    for (var i = 0; i < progress && i < nodes.length; i++) {
      final node = nodes[i];
      final offset = Offset(node.x * size.width, node.y * size.height);
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PathPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.nodes != nodes ||
      oldDelegate.lineColor != lineColor;
}