import 'dart:math';

enum MathOp { add, sub, mul, div }

extension MathOpX on MathOp {
  String get symbol => switch (this) {
        MathOp.add => '+',
        MathOp.sub => '−',
        MathOp.mul => '×',
        MathOp.div => '÷',
      };
}

class QuickMathQuestion {
  const QuickMathQuestion({
    required this.a,
    required this.b,
    required this.op,
    required this.answer,
    required this.options,
  });

  final int a;
  final int b;
  final MathOp op;
  final int answer;
  final List<int> options;

  String get prompt => '$a ${op.symbol} $b';
}

enum AnswerResult { ignored, correct, wrong }

/// Pure Quick Math logic: ten mental-arithmetic questions with increasing
/// difficulty, streak scoring and accuracy tracking.
class QuickMathGame {
  QuickMathGame({Random? random, this.difficulty = 0, this.survival = false}) : _random = random ?? Random();

  static const totalQuestions = 10;
  final int difficulty;
  final bool survival;
  int get timeLimit => max(4, timeLimitFor(questionIndex) - difficulty * 2);
  final Random _random;

  int questionIndex = 0;
  int streak = 0;
  int bestStreak = 0;
  int correct = 0;
  int answered = 0;
  int score = 0;
  bool finished = false;
  QuickMathQuestion? current;

  static int timeLimitFor(int questionIndex) =>
      questionIndex < 3 ? 12 : questionIndex < 6 ? 9 : 7;

  static int pointsFor(int streak) => 10 + streak * 2;

  /// Difficulty bands for each question slot.
  static MathOp opFor(int index, Random random) {
    if (index < 3) {
      return random.nextBool() ? MathOp.add : MathOp.sub;
    }
    if (index < 6) {
      return MathOp.values[random.nextInt(3)]; // add, sub, mul
    }
    if (index < 8) {
      return random.nextBool() ? MathOp.mul : MathOp.add;
    }
    return MathOp.div;
  }

  QuickMathQuestion generate(int index) {
    index += difficulty * 3;
    final op = opFor(index, _random);
    late int a;
    late int b;
    late int answer;

    switch (op) {
      case MathOp.add:
        final maxA = index < 3 ? 10 : index < 6 ? 20 : 50;
        a = 2 + _random.nextInt(maxA - 1);
        b = 2 + _random.nextInt(maxA - 1);
        answer = a + b;
      case MathOp.sub:
        final maxA = index < 3 ? 10 : index < 6 ? 20 : 50;
        a = 3 + _random.nextInt(maxA - 2);
        b = 1 + _random.nextInt(a - 1);
        answer = a - b;
      case MathOp.mul:
        final aMax = index < 6 ? 5 : 9;
        a = 2 + _random.nextInt(aMax - 1);
        b = 2 + _random.nextInt(8);
        answer = a * b;
      case MathOp.div:
        b = 2 + _random.nextInt(8);
        answer = 2 + _random.nextInt(8);
        a = b * answer;
    }

    current = QuickMathQuestion(
      a: a,
      b: b,
      op: op,
      answer: answer,
      options: _options(answer),
    );
    return current!;
  }

  List<int> _options(int answer) {
    final options = <int>{answer};
    final candidates = <int>{
      answer + 1,
      answer - 1,
      answer + 2,
      answer - 2,
      answer + 10,
      answer - 10,
      answer + _random.nextInt(5) + 1,
    };
    for (final c in candidates) {
      if (options.length >= 4) break;
      if (c > 0) options.add(c);
    }
    var guard = 0;
    while (options.length < 4 && guard < 50) {
      guard++;
      options.add(max(1, answer + _random.nextInt(20) - 10));
    }
    final list = options.toList()..shuffle(_random);
    return list.take(4).toList();
  }

  AnswerResult answer(int option) {
    if (finished || current == null) return AnswerResult.ignored;
    answered++;
    if (option == current!.answer) {
      correct++;
      streak++;
      bestStreak = max(bestStreak, streak);
      score += pointsFor(streak);
      _advance();
      return AnswerResult.correct;
    }
    streak = 0;
    if (survival) {
      finished = true;
    } else {
      _advance();
    }
    return AnswerResult.wrong;
  }

  void _advance() {
    questionIndex++;
    if (!survival && questionIndex >= totalQuestions) {
      finished = true;
    } else {
      generate(questionIndex);
    }
  }

  double get accuracy => answered == 0 ? 0 : correct / answered;
}