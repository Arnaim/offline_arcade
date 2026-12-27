import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/games/arcade_v2/challenge_plan.dart';

void main() {
  test('daily game and seed are stable for a local calendar day', () {
    final a=dailyTrial(DateTime(2026,12,27,1));
    final b=dailyTrial(DateTime(2026,12,27,23));
    expect(a.id,b.id);expect(a.seed,b.seed);expect(a.goal,b.goal);
    expect(a.create().id,a.id);
    expect(dailyTrial(DateTime(2026,12,28)).seed,isNot(a.seed));
  });
  test('marathon generates three distinct games', () {
    final t=marathonTrials(12345);
    expect(t.length,3);
    expect(t.map((x)=>x.id).toSet().length,3);
    expect(t.every((x)=>x.goal>0),isTrue);
    expect(t.map((x)=>x.id),marathonTrials(12345).map((x)=>x.id));
  });
}
