// 주요 화면을 휴대폰 크기로 찍어 눈으로 확인한다.
// 실행: flutter test tool/preview/screens_test.dart --update-goldens  → tool/preview/out/
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/play_log.dart';
import 'package:mokmok/services/rank_service.dart';
import 'package:mokmok/services/storage.dart';
import 'package:mokmok/ui/theme.dart';
import 'package:mokmok/ui/widgets/relic_view.dart';
import 'package:mokmok/ui/widgets/stone_view.dart';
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
      {int ms = 900, Future<void> Function()? act}) async {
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
    if (act != null) {
      await act();
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
    // 연출 중간을 찍었으면 남은 타이머를 흘려보낸다.
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  }

  void done(GameController c) {
    c.progress.finishDaily(
        day: c.today,
        score: 1284,
        stars: 3,
        bestLine: 240,
        board: 'mmrmmrmrmMMMMMrmmrmrmrmmmrmrrmmxmrmmrmrmmmrmrrmmr',
        boardWidth: 7);
    c.progress.dailyStreak = 4;
    c.progress.dailyMaxStreak = 6;
    RankService.I = _FakeRank();
  }

  Future<void> daily(WidgetTester t, String name, {bool share = false}) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
    final c = GameController(await Progress.load());
    done(c);
    await t.pumpWidget(MokMokApp(controller: c));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const ValueKey('daily')));
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    if (share) {
      await t.tap(find.text('결과 공유하기'));
      for (var i = 0; i < 12; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('out/$name.png'));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 31));
  }

  for (final n in [3, 8, 13, 18, 23, 28, 33, 38, 43, 48]) {
    testWidgets(
        'map_$n',
        (t) => shot(t, 'map_$n', (c) {
              c.mapSeen = c.progress.maxCleared = n;
            }));
  }
  for (final n in [31, 40, 45, 50]) {
    testWidgets(
        'stage_$n',
        (t) => shot(t, 'stage_$n', (c) {
              c.startStage(n - 1);
              c.beginStage();
              final s = c.stage!, b = s.board;
              final free = b.empties;
              const kinds = StoneKind.values;
              for (var k = 0; k < 14; k++) {
                final i = free[(k * 7 + 3) % free.length];
                if (b.cells[i] != Cell.empty) continue;
                k % 3 == 2
                    ? b.cells[i] = Cell.rival
                    : b.takeAsMine(i, kinds[50 + k], k ~/ 2 + 1);
              }
              s.turn = 12;
              s.shop = [StoneKind.dragon, StoneKind.meteor, StoneKind.polish];
              s.event = {
                31: null,
                40: StageRule.tide,
                45: StageRule.melt,
                50: StageRule.raid
              }[n];
            }, ms: 600));
  }
  void collect(GameController c, {required bool relics}) {
    c.progress.runsFinished = 5;
    c.progress.newItems = relics ? {} : {'curse', 'ghost', 'triple'};
    for (final r in Relic.values) {
      if (r.index % 3 != 0) c.progress.useRelic(r);
    }
    if (!relics) c.progress.newItems = {'curse', 'ghost', 'triple', 'crown'};
  }

  testWidgets(
      'home_new', (t) => shot(t, 'home_new', (c) => collect(c, relics: true)));
  testWidgets(
      'col_stones',
      (t) => shot(t, 'col_stones', (c) {
            collect(c, relics: false);
            c.openCollection();
          }));
  testWidgets(
      'col_relics',
      (t) => shot(t, 'col_relics', (c) {
            collect(c, relics: true);
            c.progress.newItems = {'encore', 'volume'};
            c.openCollection();
          }));
  testWidgets('relic_card', (t) async {
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
    final c = GameController(await Progress.load());
    collect(c, relics: true);
    c.openCollection();
    await t.pumpWidget(MokMokApp(controller: c));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const ValueKey('relic-edge')));
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('out/relic_card.png'));
  });
  testWidgets('intro_50', (t) => shot(t, 'intro_50', (c) => c.startStage(49)));
  testWidgets('플레이 기록', (t) async {
    final log = PlayLog(server: RankService(apiKey: 'k'))..consent = true;
    PlayRecord rec(int minAgo, int stage, int sec, PlayEnd end) => PlayRecord(
        at: log.now - minAgo * 60000, mode: 'stage', stage: stage, target: 150)
      ..seen = log.now - minAgo * 60000 + sec * 1000
      ..doneAt = end == PlayEnd.done ? log.now - minAgo * 60000 + sec * 1000 : 0
      ..end = end
      ..turns = sec ~/ 9
      ..playMs = sec * 1000
      ..rivalMs = sec * 90
      ..settleMs = end == PlayEnd.done ? 11000 : 0
      ..settle = end != PlayEnd.done
          ? ''
          : stage.isOdd
              ? 'seen'
              : 'skip'
      ..next = end == PlayEnd.done ? 'next' : ''
      ..score = 180
      ..stars = 1;
    log.records.addAll([
      rec(90, 1, 182, PlayEnd.done),
      rec(86, 2, 215, PlayEnd.done),
      rec(81, 3, 71, PlayEnd.quit),
      rec(79, 3, 254, PlayEnd.done),
      rec(30, 4, 130, PlayEnd.open),
    ]);
    PlayLog.I = log;
    addTearDown(() => PlayLog.I = PlayLog());
    await shot(t, 'plays', (c) => c.openPlays());
    log.consent = null;
    await shot(t, 'plays_ask', (_) {});
  });
  testWidgets('sheet', (t) async {
    t.view.physicalSize = const Size(1760, 3000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    Widget cell(Widget icon, String name, String text) => SizedBox(
        width: 118,
        height: 104,
        child: Column(children: [
          icon,
          const SizedBox(height: 4),
          Text(name, style: ts(13)),
          Text(text,
              textAlign: TextAlign.center,
              style: ts(10, w: FontWeight.w400, c: C.muted))
        ]));
    await t.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: Scaffold(
            body: Padding(
                padding: const EdgeInsets.all(20),
                child: Wrap(children: [
                  for (final k in ([...StoneKind.values]..sort((a, b) =>
                      stoneDefs[a]!.tier.compareTo(stoneDefs[b]!.tier))))
                    cell(
                        StoneView(kind: k, size: 44, cut: Colors.white),
                        '${stoneDefs[k]!.name} ${stoneDefs[k]!.tier}',
                        stoneDefs[k]!.effect),
                  for (final r in ([...Relic.values]..sort((a, b) =>
                      relicDefs[a]!
                          .grade
                          .index
                          .compareTo(relicDefs[b]!.grade.index))))
                    cell(RelicIcon(r, size: 44), relicDefs[r]!.name,
                        relicDefs[r]!.effect),
                ])))));
    await t.pump();
    await expectLater(
        find.byType(MaterialApp), matchesGoldenFile('out/sheet.png'));
  });
  testWidgets(
      'home_settings',
      (t) => shot(t, 'home_settings', (_) {}, act: () async {
            await t.tap(find.byIcon(Icons.settings_rounded));
          }));
  testWidgets('daily_result', (t) => daily(t, 'daily_result'));
  testWidgets('daily_share', (t) => daily(t, 'daily_share', share: true));
  testWidgets(
      'daily_end',
      (t) => shot(t, 'daily_end', (c) {
            c.demoSettlement(fail: false);
            c.puzzle = c.todayPuzzle;
            c.mode = PlayMode.daily;
            done(c);
          }, ms: 17000));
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

class _FakeRank extends RankService {
  _FakeRank() : super(apiKey: 'x');
  @override
  int get submittedDay => name == null ? 0 : 99999;
  @override
  Future<RankBoard> board(int day, {int? myScore, int limit = 20}) async =>
      const RankBoard([
        RankEntry('돌부처', 2410, 3),
        RankEntry('오목왕', 1890, 3),
        RankEntry('나무늘보', 1284, 3, me: true),
        RankEntry('Mika', 960, 2),
        RankEntry('초코', 410, 1),
      ], mine: 3, total: 27);
}
