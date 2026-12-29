import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../arcade_v2/arcade_engine.dart';
import 'art/playing_card_pixels.dart';

abstract final class StandardDeck {
  static const suits = ['Clubs', 'Diamonds', 'Hearts', 'Spades'];
  static const symbols = ['♣', '♦', '♥', '♠'];
  static int suit(int card) => card ~/ 13;
  static int rank(int card) => card % 13 + 1;
  static int highRank(int card) => rank(card) == 1 ? 14 : rank(card);
  static String rankName(int card) => switch (rank(card)) {
    1 => 'A',
    11 => 'J',
    12 => 'Q',
    13 => 'K',
    final n => '$n',
  };
  static String name(int card) => '${rankName(card)} of ${suits[suit(card)]}';
  static List<int> shuffled(math.Random random) =>
      List.generate(52, (i) => i)..shuffle(random);
  static void sort(List<int> hand) => hand.sort((a, b) {
    final s = suit(a).compareTo(suit(b));
    return s == 0 ? highRank(a).compareTo(highRank(b)) : s;
  });
  static const int twoClubs = 1;
  static const int queenSpades = 50;
  static int points(int card) => card == queenSpades
      ? 13
      : suit(card) == 2
      ? 1
      : 0;
  static Rect handRect(int i) =>
      Rect.fromLTWH(2 + (i % 5) * 19.5, 54 + (i ~/ 5) * 22, 17.8, 20);
  static void draw(
    Canvas c,
    Rect r,
    int? card, {
    bool selected = false,
    bool enabled = true,
  }) {
    paintPlayingCard(c, r, card);
    if (!enabled) {
      PixelArt.rect(c, r, const Color(0x99000000));
    }
    if (selected) {
      c.drawRect(
        r.deflate(.3),
        Paint()
          ..color = const Color(0xFF67E8F9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .9,
      );
    }
  }

  static bool completeDeck(Iterable<int> cards) {
    final all = cards.toList();
    return all.length == 52 &&
        all.toSet().length == 52 &&
        all.every((n) => n >= 0 && n < 52);
  }
}
