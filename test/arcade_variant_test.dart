import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/memory_grid/memory_grid_game.dart';
import 'package:offline_games/games/number_merge/number_merge_game.dart';

void main() {
  test('expert memory starts with ordered cells and a larger grid', () {
    final g = MemoryGridGame(difficulty: 2)..startLevel();
    expect(g.ordered, isTrue);
    expect(g.gridSize, 5);
    expect(g.pattern.length, 5);
  });
  test('3x3 and 5x5 merge boards move and round trip', () {
    for (final n in [3, 5]) {
      final g = NumberMergeBoard(dimension: n)..autoSpawn = false;
      g.cells = List.filled(n*n, null);
      g.cells[0] = const MergeCell(id: 100, value: 2);
      g.cells[1] = const MergeCell(id: 101, value: 2);
      expect(g.move(MergeDirection.right).gained, 4);
      expect(g.valueAt(0, n-1), 4);
      final restored = NumberMergeBoard(dimension: n);
      expect(restored.restore(g.encode()), isTrue);
      expect(restored.encode(), g.encode());
    }
  });
}
