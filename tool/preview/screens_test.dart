// 주요 화면을 휴대폰 크기로 찍어 눈으로 확인한다.
// 실행: flutter test tool/preview/screens_test.dart --update-goldens  → tool/preview/out/
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    final f = FontLoader('Pretendard');
    for (final w in ['Regular', 'Bold', 'ExtraBold']) {
      f.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await f.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });

  Future<void> shot(
      WidgetTester t, String name, void Function(GameController) setup,
      {int ms = 900}) async {
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final c = GameController(await Progress.load());
    setup(c);
    await t.pumpWidget(MokMokApp(controller: c));
    for (var i = 0; i < ms ~/ 50; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
    // 연출 중간을 찍었으면 남은 타이머를 흘려보낸다.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  testWidgets('tutorial', (t) => shot(t, 'tutorial', (c) => c.openTutorial()));
  testWidgets(
      'intro_daily', (t) => shot(t, 'intro_daily', (c) => c.startDaily()));
  testWidgets(
      'game',
      (t) => shot(t, 'game', (c) {
            c.startStage(1);
            c.beginStage();
            final s = c.stage!, b = s.board;
            void me(int x, int y, StoneKind k) =>
                b.takeAsMine(b.index(x, y), k, 1);
            me(1, 2, StoneKind.basic);
            me(2, 2, StoneKind.mult);
            me(3, 2, StoneKind.three);
            me(3, 3, StoneKind.bomb);
            for (final (x, y) in [(4, 2), (4, 4), (2, 4), (3, 4)]) {
              b.cells[b.index(x, y)] = Cell.rival;
            }
            s.shop = [StoneKind.heart, StoneKind.crown, StoneKind.wallClimb];
            s.guarded = {b.index(4, 3)};
            c.selectSlot(0);
          }));
  for (final (n, ms) in [
    ('settle_a', 1300),
    ('settle_b', 5200),
    ('settle_end', 16000)
  ]) {
    testWidgets(
        n, (t) => shot(t, n, (c) => c.demoSettlement(fail: false), ms: ms));
  }
  testWidgets(
      'settle_fail',
      (t) => shot(t, 'settle_fail', (c) => c.demoSettlement(fail: true),
          ms: 14000));
  testWidgets('home', (t) => shot(t, 'home', (_) {}));
  testWidgets(
      'home_mid',
      (t) => shot(t, 'home_mid', (c) {
            c.progress.maxCleared = 4;
            c.progress.stars = {1: 3, 2: 2, 3: 3, 4: 1};
            c.progress.rank = 14;
            c.mapSeen = 4;
          }));
}
