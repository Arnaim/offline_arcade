import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import 'arcade_engine.dart';

class ArcadeScreen extends StatefulWidget {
  const ArcadeScreen({super.key, required this.create});
  final ArcadeEngine Function() create;

  @override
  State<ArcadeScreen> createState() => _ArcadeScreenState();
}

class _ArcadeScreenState extends GameScreenState<ArcadeScreen> {
  late final ArcadeEngine engine;
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  int _lastUs = 0;
  bool _started = false;
  bool _paused = false;
  bool _saved = false;
  bool _newBest = false;
  bool _saving = false;
  int? _best;
  Offset? _dragStart;
  Offset? _dragEnd;
  bool _swipeSent = false;
  bool get _directional => engine.id == 'snake' || engine.id == 'maze_escape';

  @override
  void initState() {
    super.initState();
    engine = widget.create();
    engine.reset();
    final store = LocalStorage.instance;
    _best = store.getBestScore(engine.id);
    final snapshot = store.loadGameState(engine.id);
    if (snapshot != null && engine.restore(snapshot) && !engine.finished) {
      _started = true;
      _paused = true;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (!engine.realtime || !_started || _paused || engine.finished) return;
    _clock.reset();
    _clock.start();
    _lastUs = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted || _paused || engine.finished) return;
      final now = _clock.elapsedMicroseconds;
      final dt = ((now - _lastUs) / 1000000).clamp(0.0, 0.1).toDouble();
      _lastUs = now;
      _act(() => engine.tick(dt), feedback: false);
    });
  }

  void _persist() {
    final store = LocalStorage.instance;
    if (engine.finished) {
      unawaited(store.clearGameState(engine.id));
    } else if (_started) {
      final snapshot = engine.save();
      if (snapshot != null) unawaited(store.saveGameState(engine.id, snapshot));
    }
  }

  void _act(VoidCallback action, {bool feedback = true}) {
    if (!_started || _paused || engine.finished) return;
    final before = engine.score;
    setState(action);
    if (engine.score > before) {
      SoundService.correct();
    } else if (feedback && !engine.finished) {
      SoundService.tap();
    }
    if (feedback || engine.finished || engine.score != before) _persist();
    if (engine.finished) {
      _timer?.cancel();
      unawaited(_finish());
    }
  }

  Future<void> _finish() async {
    if (_saved) return;
    _saved = true;
    _saving = true;
    SoundService.finished();
    final store = LocalStorage.instance;
    final best = await store.updateBestScore(engine.id, engine.score, lowerIsBetter: false);
    await store.recordSession(engine.id);
    if (!mounted) return;
    setState(() {
      _best = store.getBestScore(engine.id);
      _newBest = best;
      _saving = false;
    });
  }

  void _start() {
    setState(() { _started = true; _paused = false; });
    _startTimer();
  }

  void _pause() {
    if (!_started || engine.finished || _paused) return;
    _timer?.cancel();
    _clock.stop();
    engine.cancelDrag();
    _dragStart = null; _dragEnd = null; _swipeSent = false;
    setState(() => _paused = true);
    _persist();
  }

  Future<void> _restart() async {
    if (_saving) return;
    final wasPaused = _paused;
    if (!engine.finished && _started) {
      _pause();
      final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: const Text('Restart this game?'),
        content: const Text('The current run will be replaced.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Restart')),
        ],
      ));
      if (!mounted) return;
      if (yes != true) {
        if (!wasPaused) _start();
        return;
      }
    }
    _timer?.cancel();
    setState(() {
      engine.reset();
      _saved = false;
      _newBest = false;
      _started = false;
      _paused = false;
    });
    unawaited(LocalStorage.instance.clearGameState(engine.id));
  }

  @override
  void handleAppPaused() => _pause();

  @override
  void dispose() {
    _timer?.cancel();
    _clock.stop();
    _persist();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GameScaffold(
      title: engine.title, gameId: engine.id,
      bestLabel: _best == null ? null : 'Best $_best',
      child: engine.finished ? GameResultPanel(
        data: GameResultData(title: engine.won ? 'VICTORY' : 'GAME OVER',
            score: engine.score, bestLabel: 'Best ${_best ?? engine.score}',
            isNewBest: _newBest, stats: [('Stage', '${engine.stage}')]),
        onPlayAgain: () { if (!_saving) unawaited(_restart()); },
        onHome: () => Navigator.of(context).maybePop(),
      ) : Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: Column(children: [
          HudBar(children: [HudChip(label: 'Score', value: '${engine.score}'),
            HudChip(label: 'Stage', value: '${engine.stage}')]),
          const SizedBox(height: 6),
          Text(engine.status, textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Expanded(child: Center(child: AspectRatio(aspectRatio: 1, child: LayoutBuilder(
            builder: (context, box) {
              Offset logical(Offset p) => Offset(p.dx / box.maxWidth * 100, p.dy / box.maxHeight * 100);
              return ClipRRect(borderRadius: BorderRadius.circular(8), child: Stack(
                fit: StackFit.expand, children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    dragStartBehavior: DragStartBehavior.down,
                    onTapUp: (d) => _act(() => engine.tap(logical(d.localPosition))),
                    onLongPressStart: engine.id == 'minesweeper' ? (d) => _act(() => engine.longPress(logical(d.localPosition))) : null,
                    onPanStart: (d) {
                      _dragStart = logical(d.localPosition); _dragEnd = _dragStart; _swipeSent = false;
                      _act(() => engine.beginDrag(_dragStart!), feedback: false);
                    },
                    onPanUpdate: (d) {
                      _dragEnd = logical(d.localPosition);
                      final from = _dragStart;
                      final to = _dragEnd!;
                      if (_directional && !_swipeSent && from != null && (to - from).distance >= 5) {
                        _swipeSent = true;
                        _act(() => engine.drag(from, to));
                      } else if (!_directional) {
                        _act(() => engine.pointer(to), feedback: false);
                      }
                    },
                    onPanCancel: () { _dragStart = null; _dragEnd = null; _act(engine.cancelDrag, feedback: false); },
                    onPanEnd: (_) {
                      final from = _dragStart; final to = _dragEnd;
                      if (!_swipeSent && from != null && to != null) _act(() => engine.drag(from, to));
                      _dragStart = null; _dragEnd = null;
                    },
                    child: Semantics(label: '${engine.title} playfield. ${engine.instruction}', child: CustomPaint(painter: _BoardPainter(engine))),
                  ),
                  if (!_started || _paused) ColoredBox(
                    color: const Color(0xDD10101C),
                    child: Center(child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_paused ? Icons.pause_circle : Icons.sports_esports, color: engine.accent, size: 40),
                        Text(_paused ? 'PAUSED' : engine.title.toUpperCase(),
                            textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 8),
                        Text(engine.instruction, textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFFD6D4E7))),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _start, child: Text(_paused ? 'Resume' : 'Start')),
                      ]),
                    )),
                  ),
                ],
              ));
            },
          )))),
          if (engine.controls.isNotEmpty && _started && !_paused)
            Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.center, children: [
              for (final control in engine.controls)
                if (const ['↑','←','↓','→'].contains(control))
                  IconButton.filledTonal(
                    tooltip: const {'↑':'Move up','←':'Move left','↓':'Move down','→':'Move right'}[control],
                    style: IconButton.styleFrom(minimumSize: const Size(56,56)),
                    onPressed: () => _act(() => engine.command(control)),
                    icon: Icon(const {'↑':Icons.keyboard_arrow_up,'←':Icons.keyboard_arrow_left,'↓':Icons.keyboard_arrow_down,'→':Icons.keyboard_arrow_right}[control], size: 30),
                  )
                else
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(64,48)),
                    onPressed: () => _act(() => engine.command(control)), child: Text(control)),
            ]),
          if (engine.id == 'brick_breaker' && _started && !_paused)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) => _act(() => engine.pointer(Offset(d.localPosition.dx / (context.size?.width ?? 300) * 100, 90)), feedback: false),
              onHorizontalDragUpdate: (d) {
                final width = context.size?.width ?? 300;
                _act(() => engine.pointer(Offset(d.localPosition.dx / width * 100, 90)), feedback: false);
              },
              child: Container(height: 48, width: double.infinity, alignment: Alignment.center,
                decoration: BoxDecoration(color: scheme.surfaceContainer, borderRadius: BorderRadius.circular(6)),
                child: const Text('←   DRAG TO STEER   →', style: TextStyle(fontWeight: FontWeight.w800))),
            ),
          const SizedBox(height: 4),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            if (_started && !_paused) TextButton.icon(onPressed: _pause, icon: const Icon(Icons.pause), label: const Text('Pause')),
            TextButton.icon(onPressed: () => unawaited(_restart()), icon: const Icon(Icons.refresh), label: const Text('Restart')),
          ]),
        ]),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.engine);
  final ArcadeEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    canvas.clipRect(const Rect.fromLTWH(0, 0, 100, 100));
    PixelArt.backdrop(canvas, engine.environment);
    engine.paint(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _BoardPainter oldDelegate) => true;
}
