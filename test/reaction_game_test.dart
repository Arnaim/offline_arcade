import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/reaction/reaction_game.dart';

void main() {
  group('ReactionGame', () {
    test('nextWaitMs stays within the randomized window', () {
      final game = ReactionGame(random: Random(1));
      for (var i = 0; i < 200; i++) {
        final wait = game.nextWaitMs();
        expect(wait, inInclusiveRange(1200, 4000));
      }
    });

    test('wait transitions to go only after the wait elapses', () {
      final game = ReactionGame(random: Random(2));
      final wait = game.nextWaitMs();
      game.beginWait(wait, 0);
      expect(game.phase, ReactionPhase.waiting);

      game.tick(wait - 1);
      expect(game.phase, ReactionPhase.waiting);

      game.tick(wait);
      expect(game.phase, ReactionPhase.go);
    });

    test('tapping too early is detected and ignored for scoring', () {
      final game = ReactionGame(random: Random(3));
      game.beginWait(game.nextWaitMs(), 1000);
      final result = game.tap(1000 + 50);
      expect(result, ReactionTapResult.tooEarly);
      expect(game.phase, ReactionPhase.tooEarly);
      expect(game.attempts, 0);
    });

    test('records a reaction time when tapping on go', () {
      final game = ReactionGame(random: Random(4));
      game.beginWait(2000, 0);
      game.tick(2000);
      final result = game.tap(2000 + 218);
      expect(result, ReactionTapResult.recorded);
      expect(game.lastMs, 218);
      expect(game.attempts, 1);
      expect(game.phase, ReactionPhase.roundDone);
    });

    test('completes after the configured number of rounds', () {
      final game = ReactionGame(rounds: 3, random: Random(5));
      for (var i = 0; i < 3; i++) {
        game.beginWait(1500 + i, 0);
        game.tick(1500 + i);
        game.tap(1500 + i + 100 * (i + 1));
      }
      expect(game.isComplete, isTrue);
      expect(game.phase, ReactionPhase.done);
      expect(game.bestMs, 100);
      expect(game.averageMs, closeTo(200, 0.001));
    });

    test('reset returns to ready and clears results', () {
      final game = ReactionGame(rounds: 1, random: Random(6));
      game.beginWait(1500, 0);
      game.tick(1500);
      game.tap(1600);
      expect(game.isComplete, isTrue);
      game.reset();
      expect(game.phase, ReactionPhase.ready);
      expect(game.attempts, 0);
      expect(game.isComplete, isFalse);
    });
  });
}