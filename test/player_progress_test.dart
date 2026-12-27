import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/core/models/player_progress.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'stat_sessions_reaction':3,'best_reaction':212});
    LocalStorage.resetInstance();
  });
  test('migration retains legacy scores and new sessions award real XP and coins', () async {
    final s = await LocalStorage.init();
    expect(s.getBestScore('reaction'),212);
    expect(s.totalSessions,3);
    expect(s.sessionHistory,isEmpty);
    final day=DateTime(2026,12,27);
    await Future.wait([
      s.recordSession('snake',score:30,newBest:true,at:day),
      s.recordSession('maze_escape',score:200,won:true,at:day),
    ]);
    expect(s.totalSessions,5);
    expect(s.playerXp,60);
    expect(s.coins,15);
    expect(s.sessionsOn(arcadeDay(day)),2);
    expect(s.wins('maze_escape'),1);
    expect(s.sessionHistory.first.score,200);
    expect(masteryFor(s.getSessions('reaction')),'Bronze');
  });
  test('daily reward cannot be claimed twice and cosmetics persist', () async {
    var s=await LocalStorage.init();
    expect(await s.completeDaily('2026-12-27'),isTrue);
    expect(await s.completeDaily('2026-12-27'),isFalse);
    await s.completeMarathon();
    await s.recordSession('snake',score:10);
    expect(s.coins,60);
    expect(await s.selectSkin(CabinetSkin.cyan),isTrue);
    expect(s.coins,0);
    expect(await s.selectSkin(CabinetSkin.violet),isFalse);
    LocalStorage.resetInstance();
    s=await LocalStorage.init();
    expect(s.equippedSkin,CabinetSkin.cyan);
    expect(s.dailyCompleted,1);
    await s.resetStatistics();
    expect(s.playerXp,0);
    expect(s.equippedSkin,CabinetSkin.classic);
    expect(s.sessionHistory,isEmpty);
  });
}
