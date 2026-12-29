import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/card_games/standard_deck.dart';
import 'package:offline_games/games/card_games/hearts.dart';
import 'package:offline_games/games/card_games/crazy_eights.dart';
import 'package:offline_games/games/card_games/memory_cards.dart';
import 'package:offline_games/games/sports/pong.dart';
import 'package:offline_games/games/sports/air_hockey.dart';

void main() {
  test('Hearts deals 52 unique cards and enforces first trick, following suit and hearts lead', () {
    final g = HeartsEngine(random: math.Random(4))..reset();
    expect(StandardDeck.completeDeck(g.hands.expand((v) => v)), isTrue);
    expect(g.hands.map((v) => v.length), [13, 13, 13, 13]);
    expect(g.passOffset, 1);
    final copy = HeartsEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.hands, g.hands);
    for (final card in g.hands[0].take(3)) {
      g.togglePass(card);
    }
    expect(g.passCards(), isTrue);
    expect(g.phase, 'play');
    expect(g.turn, 0);
    expect(
      StandardDeck.completeDeck([
        ...g.hands.expand((v) => v),
        ...g.trick.map((v) => v.$2),
      ]),
      isTrue,
    );
    // Explicit fixture: first trick void in clubs may not discard points if a safe card exists.
    g.trick = [(1, StandardDeck.twoClubs)];
    g.tricks = 0;
    g.hands[0] = [StandardDeck.queenSpades, 26, 14];
    expect(g.legalCards(0), [14]);
    g.tricks = 1;
    g.trick = [];
    g.broken = false;
    expect(g.legalCards(0), [StandardDeck.queenSpades, 14]);
    g.broken = true;
    expect(g.legalCards(0), [StandardDeck.queenSpades, 26, 14]);
    g.trick = [(1, 14)];
    expect(g.legalCards(0), [14]);
    expect(
      HeartsEngine.trickWinner([
        (0, 1),
        (1, 8),
        (2, StandardDeck.queenSpades),
        (3, 2),
      ]),
      1,
    );
  });
  test('Hearts shoot-the-moon and full match can complete with correct deck accounting', () {
    final moon = [for (var i = 26; i < 39; i++) i, StandardDeck.queenSpades];
    expect(HeartsEngine.handPoints([moon, [], [], []]), [0, 26, 26, 26]);
    final g = HeartsEngine(random: math.Random(3))..reset();
    var guard = 0;
    while (!g.finished && guard++ < 1500) {
      if (g.phase == 'pass') {
        for (final card in g.hands[0].take(3)) {
          g.togglePass(card);
        }
        expect(g.passCards(), isTrue);
      } else if (g.phase == 'play') {
        final legal = g.legalCards(0);
        expect(legal, isNotEmpty);
        expect(g.playCard(legal.first), isTrue);
      } else if (g.phase == 'between') {
        g.command('Next trick');
      } else if (g.phase == 'handOver') {
        g.command('Next hand');
      }
      expect(
        StandardDeck.completeDeck([
          ...g.hands.expand((v) => v),
          ...g.captured.expand((v) => v),
          ...g.trick.map((v) => v.$2),
        ]),
        isTrue,
      );
    }
    expect(g.finished, isTrue);
    expect(g.totals.any((v) => v >= 100), isTrue);
  });
  test(
    'Crazy Eights matches rank/suit, wild choice, CPU turns, and snapshot',
    () {
      final g = CrazyEightsEngine(random: math.Random(3))..reset();
      expect(
        StandardDeck.completeDeck([
          ...g.stock,
          ...g.discard,
          ...g.hands.expand((v) => v),
        ]),
        isTrue,
      );
      expect(g.hands.map((h) => h.length), [5, 5, 5, 5]);
      g.hands = [
        [7, 27],
        [1],
        [2],
        [3],
      ];
      g.discard = [0];
      g.activeSuit = 0;
      final used = {0, ...g.hands.expand((v) => v)};
      g.stock = [
        for (var i = 0; i < 52; i++)
          if (!used.contains(i)) i,
      ];
      expect(g.legalCard(0, 27), isFalse);
      expect(g.legalCard(0, 7), isTrue);
      expect(g.playCard(7), isTrue);
      expect(g.pendingEight, 7);
      g.command('Hearts');
      expect(g.pendingEight, isNull);
      expect(g.activeSuit, 2);
      expect(g.turn, 0);
      final copy = CrazyEightsEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.hands, g.hands);
      expect(g.playCard(27), isTrue);
      expect(g.finished, isTrue);
      expect(g.won, isTrue);
    },
  );
  test('Memory Cards lock mismatch, rehide after delay and finish pairs', () {
    final g = MemoryCardsEngine(random: math.Random(3))..reset();
    for (var d = 0; d < 3; d++) {
      g.difficulty = d;
      g.reset();
      expect(g.cards.length, [12, 16, 24][d]);
      expect(g.cards.toSet().length, g.cards.length ~/ 2);
      final diff = g.cards.indexWhere((c) => c != g.cards[0]);
      expect(g.flip(0), isTrue);
      expect(g.flip(diff), isTrue);
      expect(g.flip(1), isFalse);
      final copy = MemoryCardsEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.second, diff);
      g.tick(.5);
      expect(g.second, diff);
      g.tick(.31);
      expect(g.first, -1);
      expect(g.second, -1);
      for (final card in g.cards.toSet()) {
        final inds = [
          for (var i = 0; i < g.cards.length; i++)
            if (g.cards[i] == card) i,
        ];
        expect(g.flip(inds[0]), isTrue);
        expect(g.flip(inds[1]), isTrue);
      }
      expect(g.finished, isTrue);
      expect(g.matched.length, g.cards.length);
      expect(g.score, greaterThan(0));
    }
  });
  test(
    'Pong supports serve, bounded steering, paddle bounce, goals and win',
    () {
      final g = PongEngine(random: math.Random(1))..reset();
      g.tick(.1);
      expect(g.ball, const Offset(50, 50));
      g.serve();
      expect(g.velocity.distance, greaterThan(0));
      g.pointer(const Offset(-10, 80));
      expect(g.playerX, PongEngine.paddleHalf);
      g.playerX = 50;
      g.ball = const Offset(50, 86);
      g.velocity = const Offset(0, 40);
      g.tick(.1);
      expect(g.velocity.dy, lessThan(0));
      expect(g.rallies, 1);
      final copy = PongEngine()..reset();
      expect(copy.restore(g.save()), isTrue);
      expect(copy.ball, g.ball);
      g.playerPoints = 6;
      g.ball = const Offset(50, 1);
      g.velocity = const Offset(0, -70);
      g.tick(.1);
      expect(g.finished, isTrue);
      expect(g.playerPoints, 7);
      expect(g.won, isTrue);
    },
  );
  test('Air Hockey mallet limits, strikes puck, reflects walls and scores exact goal', () {
    final g = AirHockeyEngine(random: math.Random(1))..reset();
    g.pointer(const Offset(-20, -10));
    expect(g.target, const Offset(6, 56));
    g.player = const Offset(50, 87);
    g.target = const Offset(50, 60);
    g.puck = const Offset(50, 67);
    g.velocity = Offset.zero;
    g.tick(.16);
    expect(g.hits, greaterThan(0));
    expect(g.velocity.dy, lessThan(0));
    g.puck = const Offset(2.6, 50);
    g.velocity = const Offset(-50, 0);
    g.tick(.04);
    expect(g.velocity.dx, greaterThan(0));
    expect(g.puck.dx, greaterThanOrEqualTo(AirHockeyEngine.puckRadius));
    final copy = AirHockeyEngine()..reset();
    expect(copy.restore(g.save()), isTrue);
    expect(copy.puck, g.puck);
    g.playerPoints = 4;
    g.puck = const Offset(50, 1);
    g.velocity = const Offset(0, -80);
    g.tick(.1);
    expect(g.playerPoints, 5);
    expect(g.finished, isTrue);
    expect(g.won, isTrue);
  });
  test('M3 malformed snapshots fail without replacing the current state', () {
    for (final g in [
      HeartsEngine(),
      CrazyEightsEngine(),
      MemoryCardsEngine(),
      PongEngine(),
      AirHockeyEngine(),
    ]) {
      g.reset();
      final original = g.save();
      expect(g.restore('{"v":1}'), isFalse);
      expect(g.save(), original);
    }
  });
}
