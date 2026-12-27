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
  int totalMistakes = 0;
  bool get reverse => round >= 3 && round.isOdd;
  bool get moving => round >= 5;
  bool isCleared(int value) => reverse ? value > nextNumber : value < nextNumber;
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
      max(0, remainingMs ~/ 1000) * 5;

  void start() {
    board = List<int>.generate(countFor(round), (i) => i + 1)
      ..shuffle(_random);
    nextNumber = reverse ? board.length : 1;
    mistakes = 0;
  }

  NumberRushTapResult tap(int value) {
    if (finished || roundComplete || (board.contains(value) && isCleared(value))) return NumberRushTapResult.ignored;
    if (value == nextNumber) {
      nextNumber += reverse ? -1 : 1;
      if (moving && !roundComplete) board.shuffle(_random);
      return NumberRushTapResult.correct;
    }
    mistakes++;
    totalMistakes++;
    return NumberRushTapResult.wrong;
  }

  bool get roundComplete => reverse ? nextNumber < 1 : nextNumber > board.length;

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