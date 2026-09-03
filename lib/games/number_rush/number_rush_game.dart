import 'dart:math';

enum NumberRushTapResult { ignored, correct, wrong }

/// Pure Number Rush logic: tap tiles 1..N in order against a per-round timer.
/// The screen owns the countdown; this class owns tiles, rounds and scoring.
class NumberRushGame {
  NumberRushGame({Random? random}) : _random = random ?? Random();

  final Random _random;

  int round = 1;
  int nextNumber = 1;
  int mistakes = 0;
  int score = 0;
  bool finished = false;
  List<int> board = [];

  /// Number of tiles for a round: 9 → 16 → 25.
  static int countFor(int round) {
    const counts = [9, 9, 16, 16, 25];
    return counts[min(round - 1, counts.length - 1)];
  }

  /// Per-round time limit in seconds (shrinks with difficulty).
  static int timeLimitFor(int round) => max(20, 60 - (round - 1) * 5);

  /// Bonus for finishing with time to spare.
  static int bonusForRemaining(int remainingMs) =>
      (remainingMs / 1000).floor() * 5;

  void start() {
    board = List<int>.generate(countFor(round), (i) => i + 1)
      ..shuffle(_random);
    nextNumber = 1;
    mistakes = 0;
  }

  NumberRushTapResult tap(int value) {
    if (finished) return NumberRushTapResult.ignored;
    if (value == nextNumber) {
      nextNumber++;
      return NumberRushTapResult.correct;
    }
    mistakes++;
    return NumberRushTapResult.wrong;
  }

  bool get roundComplete => nextNumber > board.length;

  /// Awards points for finishing the round and sets up the next one.
  int completeRound(int remainingMs) {
    final gained = 100 * round + bonusForRemaining(remainingMs);
    score += gained;
    round++;
    start();
    return gained;
  }

  void fail() {
    finished = true;
  }
}