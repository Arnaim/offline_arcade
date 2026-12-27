import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/reaction/reaction_game.dart';
import 'package:offline_games/games/memory_grid/memory_grid_game.dart';
import 'package:offline_games/games/number_rush/number_rush_game.dart';
import 'package:offline_games/games/color_match/color_match_game.dart';
import 'package:offline_games/games/odd_one_out/odd_one_out_game.dart';
import 'package:offline_games/games/connect/connect_game.dart';
import 'package:offline_games/games/quick_math/quick_math_game.dart';
import 'package:offline_games/games/pattern/pattern_game.dart';
import 'package:offline_games/games/number_merge/number_merge_game.dart';
import 'package:offline_games/games/ten_second/ten_second_game.dart';
import 'package:offline_games/core/widgets/shape_glyph.dart';

void main() {
  test('reaction measures from actual go tick and counts false starts', () {
    final g = ReactionGame();
    g.beginWait(1000, 0);
    expect(g.tap(1001), ReactionTapResult.tooEarly);
    expect(g.falseStarts, 1);
    g.beginWait(1000, 2000);
    g.tick(3020);
    g.tap(3220);
    expect(g.lastMs, 200);
  });
  test('advanced memory requires order and ignores duplicate completion', () {
    final g = MemoryGridGame(random: Random(4))..level = 6;
    g.startLevel();
    g.beginInput();
    expect(g.tap(g.pattern[1]), MemoryGridTapResult.wrong);
    g.startLevel();
    g.beginInput();
    for (final cell in g.pattern) { g.tap(cell); }
    final score = g.score;
    expect(g.tap(g.pattern.first), MemoryGridTapResult.ignored);
    expect(g.score, score);
    g.level = 10;
    expect(g.gridSize, 6);
  });
  test('number rush reverses and shuffles later rounds', () {
    final g = NumberRushGame(random: Random(8))..round = 5;
    g.start();
    expect(g.reverse, isTrue);
    expect(g.nextNumber, g.board.length);
    for (var i = g.board.length; i >= 1; i--) {
      expect(g.tap(i), NumberRushTapResult.correct);
    }
    expect(g.roundComplete, isTrue);
    expect(g.tap(1), NumberRushTapResult.ignored);
  });
  test('color match ends instantly on final time penalty', () {
    final g = ColorMatchGame(sessionMs: 1000);
    final q = g.nextQuestion();
    g.answer(ColorName.values.firstWhere((c) => c != q.answer));
    expect(g.finished, isTrue);
    final answered = g.answered;
    g.answer(q.answer);
    expect(g.answered, answered);
  });
  test('odd rotation is visible on asymmetric glyphs', () {
    final g = OddOneOutGame(random: Random(3));
    for (var i = 0; i < 200; i++) {
      g.generate();
      if (g.type == OddType.rotation) {
        expect(g.items[g.oddIndex].shape, GlyphShape.triangle);
      }
    }
  });
  test('connect ignores previously completed nodes', () {
    final g = ConnectGame()..generate();
    g.tap(1);
    expect(g.tap(1), ConnectTapResult.ignored);
    expect(g.mistakes, 0);
  });
  test('math survival ends on first wrong answer', () {
    final g = QuickMathGame(survival: true)..generate(0);
    g.answer(g.current!.answer);
    expect(g.finished, isFalse);
    g.answer(-1);
    expect(g.finished, isTrue);
  });
  test('pattern retains peak streak after a mistake', () {
    final g = PatternGame()..generate();
    g.answer(g.current!.answerIndex);
    g.answer(g.current!.answerIndex);
    g.answer((g.current!.answerIndex + 1) % 4);
    expect(g.streak, 0);
    expect(g.bestStreak, 2);
  });
  test('merge undo restores score and persisted board round-trips', () {
    final g = NumberMergeBoard()..autoSpawn = false;
    g.cells = List<MergeCell?>.filled(16, null);
    g.cells[0] = const MergeCell(id: 100, value: 2);
    g.cells[1] = const MergeCell(id: 101, value: 2);
    g.move(MergeDirection.left);
    expect(g.score, 4);
    g.move(MergeDirection.left);
    expect(g.undo(), isTrue);
    expect(g.score, 0);
    final other = NumberMergeBoard();
    expect(other.restore(g.encode()), isTrue);
    expect(other.encode(), g.encode());
    expect(other.restore('broken'), isFalse);
  });
  test('microgames avoid repeats and retain peak combo', () {
    final g = TenSecondGame(random: Random(3));
    var last = g.generateChallenge().type;
    for (var i = 0; i < 50; i++) {
      final next = g.generateChallenge().type;
      expect(next, isNot(last));
      last = next;
    }
    g.completeRound(1000);
    g.completeRound(1000);
    g.failRound();
    expect(g.combo, 0);
    expect(g.bestCombo, 2);
  });
}
