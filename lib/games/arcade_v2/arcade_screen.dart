import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;

import '../../core/services/sound_service.dart';
import '../../core/storage/local_storage.dart';
import '../../core/widgets/game_result_panel.dart';
import '../../core/widgets/arcade_direction_pad.dart';
import '../../core/widgets/game_scaffold.dart';
import '../../core/widgets/game_screen_state.dart';
import '../../core/widgets/hud.dart';
import '../../core/widgets/pixel_effects.dart';
import 'arcade_engine.dart';

class ArcadeRunResult {
  const ArcadeRunResult(this.score, this.success);
  final int score;
  final bool success;
}

class ArcadeScreen extends StatefulWidget {
  const ArcadeScreen({super.key, required this.create, this.mode = 'classic',
    this.goal, this.limitSeconds, this.returnResult = false, this.playerLabel});
  final ArcadeEngine Function() create;
  final String mode;
  final int? goal, limitSeconds;
  final bool returnResult;
  final String? playerLabel;

  @override
  State<ArcadeScreen> createState() => _ArcadeScreenState();
}

class _ArcadeScreenState extends GameScreenState<ArcadeScreen> {
  late ArcadeEngine engine;
  double? _remaining;
  bool get _classic => widget.mode == 'classic';
  String get _scoreId => _classic ? engine.id : '${engine.id}_${widget.mode}';
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  int _lastUs = 0;
  int _lastPersistUs = 0;
  int _lastFeedbackUs = -1000000;
  int _lastEffectScore = 0;
  bool _started = false;
  bool _paused = false;
  bool _saved = false;
  bool _newBest = false;
  bool _saving = false;
  int? _best;
  Offset? _dragStart;
  Offset? _dragEnd;
  bool _swipeSent = false;
  int _effectSerial = 0;
  int _scoreGain = 0;
  Offset _effectAnchor = const Offset(0.5,0.4);
  bool get _directional => engine.id == 'snake' || engine.id == 'maze_escape';

  @override
  void initState() {
    super.initState();
    engine = widget.create();
    engine.reset();
    if (engine.id == 'rhythm_tap') { SoundService.beginRhythm(); }
    _remaining = widget.limitSeconds?.toDouble();
    final store = LocalStorage.instance;
    _best = widget.returnResult ? null : store.getBestScore(_scoreId);
    final snapshot = _classic ? store.loadGameState(engine.id) : null;
    if (snapshot != null && engine.restore(snapshot) && !engine.finished) {
      _started = true;
      _paused = true;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if ((!engine.realtime && _remaining == null) || !_started || _paused || engine.finished) return;
    _clock.reset();
    _clock.start();
    _lastUs = 0;
    _lastPersistUs = 0;
    _lastFeedbackUs = -1000000;
    _lastEffectScore = engine.score;
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      if (!mounted || _paused || engine.finished) return;
      final now = _clock.elapsedMicroseconds;
      final elapsed = (now - _lastUs) / 1000000;
      final dt = elapsed.clamp(0.0, 0.1).toDouble();
      _lastUs = now;
      _act(() {
        if (engine.realtime) engine.tick(dt);
        if (_remaining != null) {
          _remaining = (_remaining! - elapsed).clamp(0.0, double.infinity).toDouble();
          if (_remaining == 0 && !engine.finished) { engine.finished = true; engine.won = false; }
        }
      }, feedback: false);
    });
  }

  void _persist() {
    if (!_classic) return;
    final store = LocalStorage.instance;
    if (engine.finished) {
      unawaited(store.clearGameState(engine.id));
    } else if (_started) {
      final snapshot = engine.save();
      if (snapshot != null) unawaited(store.saveGameState(engine.id, snapshot));
    }
  }

  void _act(VoidCallback action, {bool feedback = true, Offset? point}) {
    if (!_started || _paused || engine.finished) return;
    final before = engine.score;
    final now = _clock.elapsedMicroseconds;
    var rewardFeedback = false;
    setState(() {
      action();
      final goal = widget.goal;
      if (goal != null && engine.score >= goal) {
        engine.finished = true; engine.won = true;
      } else if (goal != null && engine.finished) {
        engine.won = false;
      }
      // Continuous distance/time scores must not queue audio, animation or
      // preference writes at 30 Hz. Keep explicit turn-based actions immediate.
      rewardFeedback = engine.score > before && (!engine.realtime || feedback ||
          now - _lastFeedbackUs >= 350000);
      if (rewardFeedback) {
        _lastFeedbackUs = now;
        _scoreGain = engine.score - _lastEffectScore;
        _lastEffectScore = engine.score;
      }
      if (rewardFeedback && !MediaQuery.disableAnimationsOf(context)) {
        _effectSerial++;
        if (point != null) {
          _effectAnchor = Offset((point.dx / 100).clamp(0.12,0.88).toDouble(),(point.dy / 100).clamp(0.12,0.8).toDouble());
        } else {
          _effectAnchor = const Offset(0.5,0.4);
        }
      }
    });
    final tone = engine.takeTone();
    if (tone != null) SoundService.pad(tone);
    if (rewardFeedback && tone == null) {
      SoundService.correct();
    } else if (feedback && !engine.finished && tone == null) {
      SoundService.tap();
    }
    if (!engine.realtime || engine.finished || (feedback && now - _lastPersistUs >= 250000) ||
        now - _lastPersistUs >= 1000000) {
      _lastPersistUs = now;
      _persist();
    }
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
    final best = !widget.returnResult && await store.updateBestScore(_scoreId, engine.score, lowerIsBetter: false);
    const finiteGames = ['minesweeper','color_sort','brick_breaker','bubble_shooter','maze_escape','simon_says','sudoku','nonogram','solitaire','connect_four','reversi','ludo','snakes_ladders','chess','checkers','tic_tac_toe','color_clash','hearts','crazy_eights','memory_cards','pong','air_hockey','platformer','tower_defense','space_shooter','rhythm_tap','bowling','mini_golf','darts','penalty_shootout','circuit_racing','retro_3d_racing','target_range','retro_maze_fps','alien_survival','dungeon_crawler'];
    final bool? won = _classic && finiteGames.contains(engine.id) ? engine.recordedWin : null;
    await store.recordSession(engine.id, score: engine.score, newBest: best, won: won, mode: widget.mode);
    if (!mounted) return;
    setState(() {
      _best = widget.returnResult ? null : store.getBestScore(_scoreId);
      _newBest = best;
      _saving = false;
    });
  }

  void _start() {
    _lastEffectScore = engine.score;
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
      engine = widget.create()..reset();
      _remaining = widget.limitSeconds?.toDouble();
      _saved = false;
      _newBest = false;
      _started = false;
      _paused = false;
      _scoreGain = 0;
      _lastEffectScore = 0;
    });
    if (_classic) unawaited(LocalStorage.instance.clearGameState(engine.id));
  }

  @override
  void handleAppPaused() => _pause();

  @override
  void dispose() {
    _timer?.cancel();
    _clock.stop();
    _persist();
    if (engine.id == 'rhythm_tap') { SoundService.endRhythm(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GameScaffold(
      title: widget.playerLabel ?? engine.title, gameId: engine.id,
      trackPaused: _paused,
      bestLabel: _best == null ? null : 'Best $_best',
      child: engine.finished ? GameResultPanel(
        data: GameResultData(title: widget.goal != null ? (engine.won ? 'GOAL REACHED' : 'TRY AGAIN') : (widget.returnResult ? 'RUN COMPLETE' : (engine.resultTitle ?? (engine.won ? 'VICTORY' : 'GAME OVER'))),
            score: engine.score, bestLabel: widget.returnResult ? null : 'Best ${_best ?? engine.score}',
            isNewBest: _newBest, stats: [('Stage', '${engine.stage}'), ...engine.resultStats, if (widget.goal != null) ('Goal', '${widget.goal}')]),
        playAgainLabel: widget.returnResult ? 'Continue' : 'Play Again',
        showHome: !widget.returnResult,
        onPlayAgain: () {
          if (_saving) return;
          if (widget.returnResult) {
            Navigator.of(context).pop(ArcadeRunResult(engine.score,engine.won));
          } else { unawaited(_restart()); }
        },
        onHome: () => Navigator.of(context).maybePop(),
      ) : Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
        child: LayoutBuilder(builder: (context, available) {
          final header = <Widget>[
          HudBar(children: [HudChip(label: 'Score', value: '${engine.score}'),
            HudChip(label: 'Stage', value: '${engine.stage}'),
            if (_remaining != null) HudChip(label: 'Time', value: '${_remaining!.ceil()}s'),
            if (widget.goal != null) HudChip(label: 'Goal', value: '${widget.goal}')]),
          const SizedBox(height: 6),
          Text(engine.status, textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ];
          final board = Center(child: AspectRatio(aspectRatio: 1, child: LayoutBuilder(
            builder: (context, box) {
              Offset logical(Offset p) => Offset(p.dx / box.maxWidth * 100, p.dy / box.maxHeight * 100);
              return ClipRRect(borderRadius: BorderRadius.circular(8), child: Stack(
                fit: StackFit.expand, children: [
                  GestureDetector(
                    key: const Key('arcade_playfield'),
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    dragStartBehavior: DragStartBehavior.down,
                    onTapUp: (d) => _act(() => engine.tap(logical(d.localPosition)), point: logical(d.localPosition)),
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
                        _act(() => engine.drag(from, to), point: to);
                      } else if (!_directional) {
                        _act(() => engine.pointer(to), feedback: false);
                      }
                    },
                    onPanCancel: () { _dragStart = null; _dragEnd = null; _act(engine.cancelDrag, feedback: false); },
                    onPanEnd: (_) {
                      final from = _dragStart; final to = _dragEnd;
                      if (!_swipeSent && from != null && to != null) _act(() => engine.drag(from, to), point: to);
                      _dragStart = null; _dragEnd = null;
                    },
                    child: ExcludeSemantics(excluding: !_started || _paused, child: Semantics(container: true, explicitChildNodes: true, label: '${engine.title} playfield. ${engine.instruction}', child: CustomPaint(painter: _BoardPainter(engine,
                      onTap: (p) => _act(() => engine.tap(p), point:p),
                      onLongPress: (p) => _act(() => engine.longPress(p)),
                    )))),
                  ),
                  if (_scoreGain > 0 && !_paused && _started && !MediaQuery.disableAnimationsOf(context))
                    Positioned(left: box.maxWidth*_effectAnchor.dx-36,top: box.maxHeight*_effectAnchor.dy-36,width:72,height:72,
                      child: IgnorePointer(child: Stack(alignment:Alignment.center,children:[
                        Positioned.fill(child: PixelBurst(key:ValueKey('burst$_effectSerial'),color:engine.accent,count:12,spread:34,duration:const Duration(milliseconds:400))),
                        TweenAnimationBuilder<double>(key:ValueKey('gain$_effectSerial'),tween:Tween(begin:0,end:1),duration:const Duration(milliseconds:500),
                          builder:(context,t,child)=>Opacity(opacity:1-t,child:Transform.translate(offset:Offset(0,-t*26),child:child)),
                          child:Text('+$_scoreGain',style:const TextStyle(color:Colors.white,fontSize:18,fontWeight:FontWeight.w900,shadows:[Shadow(color:Colors.black,blurRadius:3)]))),
                      ]))),
                  if (!_started || _paused) ColoredBox(
                    color: const Color(0xDD10101C),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(children: [
                        Expanded(child: Center(child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal:8,vertical:4),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            if (box.maxHeight >= 300)
                              Icon(_paused ? Icons.pause_circle : Icons.sports_esports, color: engine.accent, size: 36),
                            Text(_paused ? 'PAUSED' : engine.title.toUpperCase(),
                              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 6),
                            if (widget.goal != null) Text('Reach ${widget.goal} points in ${widget.limitSeconds ?? 90}s',
                              textAlign: TextAlign.center, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w800)),
                            Text(engine.instruction, textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFFD6D4E7),fontSize:13)),
                          ]),
                        ))),
                        const SizedBox(height: 4),
                        SizedBox(width: double.infinity,child: FilledButton(
                          onPressed: _start, child: Text(_paused ? 'Resume' : 'Start'),
                        )),
                      ]),
                    ),
                  ),
                ],
              ));
            },
          )));
          final controls = <Widget>[
          if (_directional && _started && !_paused)
            ArcadeDirectionPad(onDirection: (direction) => _act(() => engine.command(direction))),
          if (!_directional && engine.controls.isNotEmpty && _started && !_paused)
            Wrap(spacing: 6, runSpacing: 4, alignment: WrapAlignment.center, children: [
              for (final control in engine.controls)
                if (engine.holdControls.contains(control))
                  _HoldControl(label: control,
                    onDown: () => _act(() => engine.commandDown(control)),
                    onUp: () => _act(() => engine.commandUp(control), feedback: false),
                    onActivate: () => _act(() => engine.command(control)))
                else if (const ['↑','←','↓','→'].contains(control))
                  IconButton.filledTonal(
                    tooltip: const {'↑':'Move up','←':'Move left','↓':'Move down','→':'Move right'}[control],
                    style: IconButton.styleFrom(minimumSize: const Size(56,56)),
                    onPressed: () => _act(() => engine.command(control)),
                    icon: Icon(const {'↑':Icons.keyboard_arrow_up,'←':Icons.keyboard_arrow_left,'↓':Icons.keyboard_arrow_down,'→':Icons.keyboard_arrow_right}[control], size: 30),
                  )
                else OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: engine.id == 'sudoku' && int.tryParse(control) != null ? const Size(48,48) : const Size(64,48), padding: engine.id == 'sudoku' && int.tryParse(control) != null ? const EdgeInsets.symmetric(horizontal: 8) : null),
                  onPressed: () => _act(() => engine.command(control)), child: Text(control)),
            ]),
          if (engine.id == 'brick_breaker' && _started && !_paused)
            LayoutBuilder(builder: (context, box) {
              void steer(Offset p) => _act(() => engine.pointer(Offset(p.dx / box.maxWidth * 100, 90)), feedback: false);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => steer(d.localPosition),
                onHorizontalDragStart: (d) => steer(d.localPosition),
                onHorizontalDragUpdate: (d) => steer(d.localPosition),
                child: Container(height: 48, width: double.infinity, alignment: Alignment.center,
                  decoration: BoxDecoration(color: scheme.surfaceContainer, borderRadius: BorderRadius.circular(6)),
                  child: const Text('←   DRAG TO STEER   →', style: TextStyle(fontWeight: FontWeight.w800))),
              );
            }),
          const SizedBox(height: 4),
          Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            if (_started && !_paused) TextButton.icon(onPressed: _pause, icon: const Icon(Icons.pause), label: const Text('Pause')),
            TextButton.icon(onPressed: () => unawaited(_restart()), icon: const Icon(Icons.refresh), label: const Text('Restart')),
          ]),
          ];
          if (available.maxWidth > available.maxHeight && available.maxWidth >= 520) {
            return Row(children: [
              Expanded(flex: 3, child: board),
              const SizedBox(width: 12),
              Expanded(flex: 2, child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [...header,...controls]))),
            ]);
          }
          if (available.maxHeight < 390 || MediaQuery.textScalerOf(context).scale(14) > 18) {
            return SingleChildScrollView(child: Column(children: [
              ...header,
              SizedBox(height: available.maxWidth.clamp(200.0, 420.0).toDouble(), child: board),
              ...controls,
            ]));
          }
          return Column(children: [...header,Expanded(child: board),...controls]);
        }),
      ),
    );
  }
}

/// Pointer-driven controls allow move + jump with separate fingers. Semantics
/// activation still provides a short directional pulse for non-touch users.
class _HoldControl extends StatefulWidget {
  const _HoldControl({required this.label,required this.onDown,required this.onUp,required this.onActivate});
  final String label;
  final VoidCallback onDown,onUp,onActivate;
  @override State<_HoldControl> createState()=>_HoldControlState();
}
class _HoldControlState extends State<_HoldControl> {
  int? pointer;
  void release(int id) {
    if(!mounted||pointer!=id) { return; }
    setState(()=>pointer=null);
    widget.onUp();
  }
  @override Widget build(BuildContext context)=>Semantics(
    button:true,label:const ['Left','Right'].contains(widget.label)?'Move ${widget.label.toLowerCase()}':widget.label,onTap:widget.onActivate,
    child:Listener(behavior:HitTestBehavior.opaque,
      onPointerDown:(event){if(pointer==null){setState(()=>pointer=event.pointer);widget.onDown();}},
      onPointerUp:(event)=>release(event.pointer),
      onPointerCancel:(event)=>release(event.pointer),
      child:Container(width:64,height:56,alignment:Alignment.center,
        decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),
          color:pointer==null?Theme.of(context).colorScheme.surfaceContainerHighest:Theme.of(context).colorScheme.primaryContainer),
        child:const ['Left','Right'].contains(widget.label)?Icon(widget.label=='Left'?Icons.keyboard_arrow_left:Icons.keyboard_arrow_right,size:32):Text(widget.label,style:const TextStyle(fontWeight:FontWeight.w800)))));
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.engine,{required this.onTap,required this.onLongPress});
  final ArcadeEngine engine;
  final ValueChanged<Offset> onTap,onLongPress;

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) => [
    for (final target in engine.semanticTargets)
      CustomPainterSemantics(rect:Rect.fromLTRB(target.rect.left*size.width/100,target.rect.top*size.height/100,target.rect.right*size.width/100,target.rect.bottom*size.height/100),
        properties:SemanticsProperties(label:target.label,textDirection:TextDirection.ltr,button:true,selected:target.selected,
          onTap:()=>onTap(target.rect.center),onLongPress:target.longPress?()=>onLongPress(target.rect.center):null)),
  ];

  @override
  bool shouldRebuildSemantics(covariant _BoardPainter oldDelegate) => engine.semanticTargets.isNotEmpty;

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
