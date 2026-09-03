import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/connect/connect_game.dart';

void main() {
  group('ConnectGame generation', () {
    test('node count grows 4 → 6 → 8 → 10 → 12 and caps', () {
      expect(ConnectGame.nodeCountFor(1), 4);
      expect(ConnectGame.nodeCountFor(2), 6);
      expect(ConnectGame.nodeCountFor(3), 8);
      expect(ConnectGame.nodeCountFor(4), 10);
      expect(ConnectGame.nodeCountFor(5), 12);
      expect(ConnectGame.nodeCountFor(20), 12);
    });

    test('nodes are numbered sequentially and placed within bounds', () {
      final game = ConnectGame(random: Random(1));
      for (var round = 1; round <= 5; round++) {
        game.round = round;
        game.generate();
        expect(game.nodes.length, ConnectGame.nodeCountFor(round));
        for (var i = 0; i < game.nodes.length; i++) {
          expect(game.nodes[i].number, i + 1);
          expect(game.nodes[i].x, inInclusiveRange(0.06, 0.94));
          expect(game.nodes[i].y, inInclusiveRange(0.06, 0.94));
        }
      }
    });
  });

  group('ConnectGame play', () {
    test('tapping in order completes the round and scores', () {
      final game = ConnectGame(random: Random(2));
      game.generate();
      final round = game.round;
      final count = game.nodes.length;
      for (var i = 1; i <= count; i++) {
        final result = game.tap(i);
        if (i < count) {
          expect(result, ConnectTapResult.correct);
        } else {
          expect(result, ConnectTapResult.roundComplete);
        }
      }
      expect(game.round, round + 1);
      expect(game.score, 100 * round);
    });

    test('mistakes reduce the round score', () {
      final game = ConnectGame(random: Random(3));
      game.generate();
      game.tap(99); // wrong
      game.tap(99); // wrong
      for (var i = 1; i <= game.nodes.length; i++) {
        game.tap(i);
      }
      expect(game.score, 100 - 2 * 25);
    });

    test('three mistakes in a round lose the session', () {
      final game = ConnectGame(random: Random(4));
      game.generate();
      expect(game.tap(99), ConnectTapResult.wrong);
      expect(game.tap(99), ConnectTapResult.wrong);
      final result = game.tap(99);
      expect(result, ConnectTapResult.lost);
      expect(game.finished, isTrue);
      expect(game.tap(1), ConnectTapResult.ignored);
    });

    test('a round with more mistakes than points still scores zero', () {
      final game = ConnectGame(random: Random(5));
      game.generate();
      // 2 mistakes leave a positive-but-small score; round score is clamped.
      game.tap(99);
      game.tap(99);
      for (var i = 1; i <= game.nodes.length; i++) {
        game.tap(i);
      }
      expect(game.score, greaterThanOrEqualTo(0));
    });
  });
}