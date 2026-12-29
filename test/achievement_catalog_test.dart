import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/services/achievement_catalog.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:offline_games/games/game_registry.dart';

void main() {
  test('achievement catalog matches persisted progress and reset', () async {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
    final s=await LocalStorage.init();
    expect(achievementsFor(s).where((a)=>a.earned),isEmpty);
    await s.updateBestScore('reaction',190,lowerIsBetter:true);
    await s.recordSession('reaction',score:190,newBest:true);
    expect(achievementsFor(s).where((a)=>a.earned).map((a)=>a.title),containsAll(['First Steps','Lightning Reflexes']));
    await s.resetStatistics();
    expect(achievementsFor(s).where((a)=>a.earned),isEmpty);
  });
  test('original collection achievement survives catalog expansion', () async {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
    final s=await LocalStorage.init();
    for(final g in legacyGames) { await s.recordSession(g.id,score:100); }
    expect(achievementsFor(s).firstWhere((a)=>a.title=='Arcade Explorer').earned,isTrue);
    expect(achievementsFor(s).firstWhere((a)=>a.title=='Classic Explorer').earned,isFalse);
    for(final g in gameRegistry.skip(19).take(5)) { await s.recordSession(g.id,score:100); }
    expect(achievementsFor(s).firstWhere((a)=>a.title=='Classic Explorer').earned,isTrue);
  });
}
