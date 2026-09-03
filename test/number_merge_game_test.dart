import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/number_merge/number_merge_game.dart';

/// Builds a board with a known layout. Spawns are disabled so merge results
/// are fully deterministic.
NumberMergeBoard boardWith(List<int?> cells) {
  final board = NumberMergeBoard(random: Random(1));
  board.cells = List<MergeCell?>.generate(
    cells.length,
    (i) => cells[i] == null
        ? null
        : MergeCell(id: i + 1, value: cells[i]!),
  );
  board.score = 0;
  board.autoSpawn = false;
  return board;
}

List<int?> row(NumberMergeBoard b, int r) =>
    [for (var c = 0; c < 4; c++) b.valueAt(r, c)];

void main() {
  group('NumberMergeBoard merging', () {
    test('left merge: 2 2 2 2 → 4 4', () {
      final b = boardWith([2, 2, 2, 2, null, null, null, null, null, null, null, null, null, null, null, null]);
      final result = b.move(MergeDirection.left);
      expect(result.moved, isTrue);
      expect(row(b, 0), [4, 4, null, null]);
      expect(b.score, 8);
    });

    test('left merge: 4 4 8 → 8 8 (pairs merge once)', () {
      final b = boardWith([4, 4, 8, null, null, null, null, null, null, null, null, null, null, null, null, null]);
      b.move(MergeDirection.left);
      expect(row(b, 0), [8, 8, null, null]);
    });

    test('left merge: 2 _ 2 2 → 4 2 (compaction then merge)', () {
      final b = boardWith([2, null, 2, 2, null, null, null, null, null, null, null, null, null, null, null, null]);
      b.move(MergeDirection.left);
      expect(row(b, 0), [4, 2, null, null]);
    });

    test('no merge when nothing can move', () {
      final b = boardWith([2, 4, 8, 16, null, null, null, null, null, null, null, null, null, null, null, null]);
      final result = b.move(MergeDirection.left);
      expect(result.moved, isFalse);
      expect(b.score, 0);
    });

    test('moves in all four directions', () {
      final b = boardWith([2, null, null, null, 2, null, null, null, null, null, null, null, null, null, null, null]);
      b.move(MergeDirection.up);
      expect(b.valueAt(0, 0), 4);

      final b2 = boardWith([2, null, null, null, 2, null, null, null, null, null, null, null, null, null, null, null]);
      b2.move(MergeDirection.down);
      expect(b2.valueAt(3, 0), 4);

      final b3 = boardWith([2, 2, null, null, null, null, null, null, null, null, null, null, null, null, null, null]);
      b3.move(MergeDirection.right);
      expect(row(b3, 0), [null, null, null, 4]);
    });
  });

  group('NumberMergeBoard lifecycle', () {
    test('reset starts with two tiles and zero score', () {
      final b = NumberMergeBoard(random: Random(2));
      expect(b.cells.whereType<MergeCell>().length, 2);
      expect(b.score, 0);
      expect(b.canMove, isTrue);
    });

    test('a full board with no merges is game over', () {
      final b = boardWith([
        2, 4, 2, 4,
        4, 2, 4, 2,
        2, 4, 2, 4,
        4, 2, 4, 2,
      ]);
      expect(b.canMove, isFalse);
      expect(b.isGameOver, isTrue);
    });

    test('win is detected at 2048', () {
      final b = boardWith([
        1024, 1024, null, null,
        null, null, null, null,
        null, null, null, null,
        null, null, null, null,
      ]);
      expect(b.hasWon, isFalse);
      b.move(MergeDirection.left);
      expect(b.hasWon, isTrue);
    });

    test('undo restores the previous state once', () {
      final b = boardWith([2, 2, null, null, null, null, null, null, null, null, null, null, null, null, null, null]);
      final before = [for (final c in b.cells) c?.value];
      b.move(MergeDirection.left);
      expect(row(b, 0), [4, null, null, null]);
      expect(b.undo(), isTrue);
      expect([for (final c in b.cells) c?.value], before);
      expect(b.undo(), isFalse); // single-step undo only
    });

    test('undo does nothing without a prior move', () {
      final b = NumberMergeBoard(random: Random(3));
      expect(b.undo(), isFalse);
    });
  });
}