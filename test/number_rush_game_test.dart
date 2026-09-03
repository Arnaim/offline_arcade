import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/number_rush/number_rush_game.dart';

void main() {
  group('NumberRushGame difficulty', () {
    test('tile count grows 9 → 16 → 25', () {
      expect(NumberRushGame.countFor(1), 9);
      expect(NumberRushGame.countFor(2), 9);
      expect(NumberRushGame.countFor(3), 16);
      expect(NumberRushGame.countFor(4), 16);
      expect(NumberRushGame.countFor(5), 25);
      expect(NumberRushGame.countFor(20), 25); // capped
    });

    test('time limits shrink with rounds but never below 20s', () {
      expect(NumberRushGame.timeLimitFor(1), 60);
      expect(NumberRushGame.timeLimitFor(2), 55);
      expect(
        NumberRushGame.timeLimitFor(10),
        greaterThanOrEqualTo(20),
      );
      expect(NumberRushGame.timeLimitFor(30), 20);
    });

    test('time bonus is proportional to remaining seconds', () {
      expect(NumberRushGame.bonusForRemaining(9000), 45);
      expect(NumberRushGame.bonusForRemaining(1999), 5);
      expect(NumberRushGame.bonusForRemaining(0), 0);
    });
  });

  group('NumberRushGame play', () {
    test('board is a permutation of 1..count', () {
      final game = NumberRushGame(random: Random(1));
      game.start();
      final sorted = [...game.board]..sort();
      expect(sorted, List.generate(game.board.length, (i) => i + 1));
    });

    test('tapping in order advances; wrong taps count as mistakes', () {
      final game = NumberRushGame(random: Random(2));
      game.start();
      final target = game.nextNumber;
      expect(game.tap(target), NumberRushTapResult.correct);
      expect(game.nextNumber, target + 1);

      expect(game.tap(99), NumberRushTapResult.wrong);
      expect(game.mistakes, 1);
    });

    test('finishing a round scores, advances and deals a new board', () {
      final game = NumberRushGame(random: Random(3));
      game.start();
      final round = game.round;
      while (!game.roundComplete) {
        game.tap(game.nextNumber);
      }
      final gained = game.completeRound(5000);
      expect(gained, 100 * round + 25);
      expect(game.round, round + 1);
      expect(game.nextNumber, 1);
      expect(game.board.length, NumberRushGame.countFor(round + 1));
    });

    test('fail marks the session finished and locks input', () {
      final game = NumberRushGame(random: Random(4));
      game.start();
      game.fail();
      expect(game.finished, isTrue);
      expect(game.tap(1), NumberRushTapResult.ignored);
    });
  });
}