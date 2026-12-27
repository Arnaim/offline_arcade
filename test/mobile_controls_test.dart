import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:offline_games/core/storage/local_storage.dart';
import 'package:offline_games/games/arcade_v2/arcade_screen.dart';
import 'package:offline_games/games/arcade_v2/snake.dart';
import 'package:offline_games/games/arcade_v2/tower_stack.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocalStorage.resetInstance();
  });
  testWidgets('snake has reachable direction and pause controls on a small phone', (tester) async {
    await LocalStorage.init();
    tester.view.physicalSize=const Size(320,640);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home:ArcadeScreen(create:SnakeEngine.new)));
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds:50));
    expect(find.byTooltip('Move up').hitTestable(),findsOneWidget);
    expect(tester.getSize(find.byTooltip('Move up')).height,greaterThanOrEqualTo(48));
    await tester.tap(find.byTooltip('Move up'));
    await tester.pump(const Duration(milliseconds:50));
    await tester.tap(find.text('Pause'));
    await tester.pump();
    expect(find.text('Resume'),findsOneWidget);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
  testWidgets('challenge goal returns a result and records mode history', (tester) async {
    final store=await LocalStorage.init();
    final engine=TowerStackEngine();
    ArcadeRunResult? result;
    await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(
      body:FilledButton(onPressed:() async {
        result=await Navigator.push<ArcadeRunResult>(context,MaterialPageRoute(builder:(_)=>
          ArcadeScreen(create:()=>engine,mode:'daily',goal:25,limitSeconds:90,returnResult:true)));
      },child:const Text('Open challenge')),
    ))));
    await tester.tap(find.text('Open challenge'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pump();
    engine.movingX=engine.floors.last.$1;
    await tester.tap(find.text('Drop'));
    await tester.pumpAndSettle();
    expect(find.text('GOAL REACHED'),findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(result?.success,isTrue);
    expect(store.sessionHistory.first.mode,'daily');
    expect(store.getBestScore('tower_stack'),isNull);
  });
}
