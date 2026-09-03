import 'dart:math';

/// Phases of a reaction session.
enum ReactionPhase { ready, waiting, go, tooEarly, roundDone, done }

enum ReactionTapResult { ignored, tooEarly, recorded }

/// Pure, clock-injected reaction game logic (no timers, fully unit-testable).
///
/// The screen drives it with wall-clock milliseconds via [tap] and [tick].
class ReactionGame {
  ReactionGame({this.rounds = 5, Random? random}) : _random = random ?? Random();

  final int rounds;
  final Random _random;
  final List<int> _timesMs = [];

  ReactionPhase phase = ReactionPhase.ready;

  int _goAtMs = 0;

  int get attempts => _timesMs.length;
  bool get isComplete => attempts >= rounds;
  int get lastMs => _timesMs.isEmpty ? 0 : _timesMs.last;
  int get bestMs => _timesMs.isEmpty ? 0 : _timesMs.reduce(min);
  double get averageMs =>
      _timesMs.isEmpty ? 0 : _timesMs.reduce((a, b) => a + b) / _timesMs.length;

  /// Random wait in the 1.2s–4s range — long enough to prevent anticipation,
  /// short enough to stay snappy.
  int nextWaitMs() => 1200 + _random.nextInt(2800);

  /// Starts the wait phase; the screen turns "go" at [waitMs] from [nowMs].
  void beginWait(int waitMs, int nowMs) {
    _goAtMs = nowMs + waitMs;
    phase = ReactionPhase.waiting;
  }

  /// Polled by the screen while waiting; flips to `go` once the wait elapses.
  void tick(int nowMs) {
    if (phase == ReactionPhase.waiting && nowMs >= _goAtMs) {
      phase = ReactionPhase.go;
    }
  }

  ReactionTapResult tap(int nowMs) {
    switch (phase) {
      case ReactionPhase.ready:
      case ReactionPhase.roundDone:
      case ReactionPhase.tooEarly:
      case ReactionPhase.done:
        return ReactionTapResult.ignored;
      case ReactionPhase.waiting:
        if (nowMs < _goAtMs) {
          phase = ReactionPhase.tooEarly;
          return ReactionTapResult.tooEarly;
        }
        // Tapped right as it turned green (before the poll tick ran).
        _record(nowMs - _goAtMs);
        return ReactionTapResult.recorded;
      case ReactionPhase.go:
        _record(nowMs - _goAtMs);
        return ReactionTapResult.recorded;
    }
  }

  void _record(int ms) {
    _timesMs.add(ms);
    phase = isComplete ? ReactionPhase.done : ReactionPhase.roundDone;
  }

  /// Resets to the ready phase (used when the app is backgrounded mid-session).
  void reset() {
    _timesMs.clear();
    phase = ReactionPhase.ready;
  }
}