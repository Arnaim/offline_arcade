import 'dart:math' as math;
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
    final snake = SnakeEngine(random: math.Random(1));
    await tester.pumpWidget(MaterialApp(home:ArcadeScreen(create:()=>snake)));
    await tester.tap(find.text('Start'));
    await tester.pump(const Duration(milliseconds:50));
    expect(find.byTooltip('Move up').hitTestable(),findsOneWidget);
    final up = tester.getCenter(find.byTooltip('Move up'));
    final left = tester.getCenter(find.byTooltip('Move left'));
    final down = tester.getCenter(find.byTooltip('Move down'));
    final right = tester.getCenter(find.byTooltip('Move right'));
    expect(up.dx, closeTo(down.dx, 1));
    expect(up.dy, lessThan(down.dy));
    expect(left.dy, closeTo(down.dy, 1));
    expect(right.dy, closeTo(down.dy, 1));
    expect(left.dx, lessThan(down.dx));
    expect(right.dx, greaterThan(down.dx));
    for (final label in ['Move up', 'Move down', 'Move left', 'Move right']) {
      final target = find.byTooltip(label);
      expect(target.hitTestable(), findsOneWidget);
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
    }
    await tester.tap(find.byTooltip('Move up'));
    expect(snake.pending, const math.Point(0, -1));
    await tester.pump(const Duration(milliseconds:50));
    await tester.drag(find.byKey(const Key('arcade_playfield')), const Offset(60,0));
    expect(snake.pending, const math.Point(1, 0));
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
