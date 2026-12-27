import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/models/game_definition.dart';
import 'package:offline_games/games/game_registry.dart';

void main() {
  group('gameRegistry', () {
    test('contains all nineteen games with unique ids', () {
      expect(gameRegistry.length, 19);
      final ids = gameRegistry.map((g) => g.id).toSet();
      expect(ids.length, gameRegistry.length);
    });

    test('every entry is complete', () {
      for (final game in gameRegistry) {
        expect(game.title, isNotEmpty);
        expect(game.description, isNotEmpty);
        expect(game.instruction, isNotEmpty);
        expect(game.category, isA<GameCategory>());
        expect(game.difficulty, isA<GameDifficulty>());
        expect(game.builder, isNotNull);
      }
    });

    test('only reaction stores a lower-is-better score', () {
      for (final game in gameRegistry) {
        if (game.id == 'reaction') {
          expect(game.bestIsLower, isTrue);
        } else {
          expect(game.bestIsLower, isFalse);
        }
      }
    });

    test('every category is represented', () {
      final categories = gameRegistry.map((g) => g.category).toSet();
      expect(categories, GameCategory.values.toSet());
    });

    test('gameById finds entries and misses unknown ids', () {
      expect(gameById('reaction')?.title, 'Reaction');
      expect(gameById('does_not_exist'), isNull);
    });
  });
}