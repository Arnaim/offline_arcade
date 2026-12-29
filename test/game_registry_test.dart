import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/models/game_definition.dart';
import 'package:offline_games/games/game_registry.dart';

void main() {
  group('gameRegistry', () {
    test('contains all fifty playable games with unique ids', () {
      expect(gameRegistry.length, 50);
      final ids = gameRegistry.map((g) => g.id).toSet();
      expect(ids.length, gameRegistry.length);
      expect(legacyGames.map((g)=>g.id), [
        'reaction','memory_grid','number_rush','color_match','odd_one_out',
        'connect','quick_math','pattern','number_merge','ten_second','snake',
        'block_puzzle','brick_breaker','minesweeper','color_sort','bubble_shooter',
        'simon_says','maze_escape','tower_stack']);
      expect(ids, containsAll(['sudoku','nonogram','solitaire','connect_four','reversi','ludo','snakes_ladders','chess','checkers','tic_tac_toe','color_clash','hearts','memory_cards','pong','air_hockey','endless_runner','platformer','tower_defense','space_shooter','rhythm_tap','bowling','mini_golf','darts','penalty_shootout','circuit_racing','highway_dodge','retro_3d_racing','target_range','retro_maze_fps','alien_survival','dungeon_crawler']));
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

    test('only populated genres are offered in the current collection', () {
      final categories = gameRegistry.map((g) => g.category).toSet();
      expect(categories, playableCategories.toSet());
      expect(playableCategories, hasLength(13));
      expect(playableCategories, contains(GameCategory.racing));
    });

    test('search handles spaces, case, category and empty results', () {
      expect(browseGames(query: '  SNAKE ').map((g) => g.id), unorderedEquals(['snake', 'snakes_ladders']));
      expect(browseGames(category: GameCategory.board, query: 'snake').single.id, 'snakes_ladders');
      expect(browseGames(query: 'memory grid').map((g) => g.id), contains('memory_grid'));
      expect(browseGames(category: GameCategory.reflex, query: 'snake').single.id, 'snake');
      expect(browseGames(category: GameCategory.logic, query: 'snake'), isEmpty);
      expect(browseGames(query: 'unknown title'), isEmpty);
      expect(browseGames().length, 50);
    });

    test('retire overlapping standalone Crazy Eights without breaking historical IDs or art order', () {
      expect(gameRegistry.map((g)=>g.id), isNot(contains('crazy_eights')));
      expect(browseGames(query: 'crazy eights'), isEmpty);
      expect(gameById('crazy_eights')?.title, 'Crazy Eights');
      expect(gameArtIndex('crazy_eights'), 31);
      expect(gameArtIndex('memory_cards'), 32);
      expect(gameArtIndex('retro_3d_racing'), 46);
    });

    test('gameById finds entries and misses unknown ids', () {
      expect(gameById('reaction')?.title, 'Reaction');
      expect(gameById('does_not_exist'), isNull);
    });
  });
}