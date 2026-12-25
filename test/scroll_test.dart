import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/storage.dart';
import 'package:mokmok/ui/widgets/board_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 작은 화면에서도 넘치지 않고, 스크롤해서 주요 버튼을 누를 수 있는지.
void main() {
  // 폭 × 높이 (논리 픽셀, 안전 영역 뺀 값). 키 작은 안드로이드 · SE · 보통 폰.
  const sizes = [
    Size(360, 560),
    Size(375, 667),
    Size(390, 700),
    Size(402, 874)
  ];

  late GameController c;

  // 실제 글꼴로 재야 줄바꿈·높이가 기기와 같다.
  setUpAll(() async {
    final loader = FontLoader('Pretendard');
    for (final w in ['Regular', 'Bold', 'ExtraBold']) {
      loader.addFont(rootBundle.load('assets/fonts/Pretendard-$w.otf'));
    }
    await loader.load();
  });

  Future<void> pumpApp(
      WidgetTester t, Size size, void Function(GameController) setup) async {
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    c = GameController(await Progress.load());
    setup(c);
    await t.pumpWidget(MokMokApp(controller: c));
    await t.pump(const Duration(milliseconds: 500));
  }

  /// 버튼까지 스크롤한 뒤 실제로 눌리는 위치에 있는지.
  Future<void> reach(WidgetTester t, Finder f) async {
    await t.ensureVisible(f.first);
    await t.pump(const Duration(milliseconds: 300));
    expect(f.first.hitTestable(), findsOneWidget);
  }

  for (final size in sizes) {
    final tag = '${size.width.toInt()}×${size.height.toInt()}';

    testWidgets('홈 $tag', (t) async {
      await pumpApp(t, size, (_) {});
      // 도전 버튼과 지금 스테이지가 스크롤 없이 바로 눌려야 한다.
      expect(find.byKey(const ValueKey('play')).hitTestable(), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('stage-1')));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.screen, Screen.intro);
      expect(c.run!.stageIndex, 0);
    });

    testWidgets('홈 지도: 잠긴 스테이지·게임 방법·내 위치 $tag', (t) async {
      await pumpApp(t, size, (c) => c.mapSeen = c.progress.maxCleared = 7);
      // 다음 스테이지(9)는 잠김.
      await t.tap(find.byKey(const ValueKey('stage-9')));
      await t.pump(const Duration(milliseconds: 300));
      expect(c.screen, Screen.home);
      expect(find.text('스테이지 8을 깨면 열려요'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));

      await t.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -3000));
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 1));
      expect(
          find.byKey(const ValueKey('stage-8')).hitTestable(), findsOneWidget);

      await t.tap(find.byIcon(Icons.settings_rounded));
      await t.pump(const Duration(milliseconds: 400));
      await reach(t, find.text('게임 방법'));
      await t.tap(find.text('게임 방법'));
      await t.pump(const Duration(milliseconds: 400));
      await reach(t, find.text('건너뛰기'));
      await t.tap(find.text('건너뛰기'));
      await t.pump(const Duration(milliseconds: 400));
      expect(c.screen, Screen.home);
    });

    testWidgets('홈 지도: 깨고 돌아오면 다음 스테이지로 걸어감 $tag', (t) async {
      await pumpApp(t, size, (c) => c.startStage(4));
      c.progress.maxCleared = 5;
      c.mapSeen = 4;
      c.goHome();
      await t.pump(const Duration(milliseconds: 300));
      // 도착 전에는 다음 돌이 아직 잠긴 모습, 도착하면 열린다.
      final lock = find.descendant(
          of: find.byKey(const ValueKey('stage-6')),
          matching: find.byIcon(Icons.lock_rounded));
      expect(lock, findsOneWidget);
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(lock, findsNothing);
      expect(c.mapSeen, 5);
      await t.tap(find.byKey(const ValueKey('stage-6')));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.run!.stageIndex, 5);
    });

    testWidgets('홈 지도: 다 깼을 때 $tag', (t) async {
      await pumpApp(t, size, (c) => c.mapSeen = c.progress.maxCleared = 50);
      expect(find.text('다시 도전'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('play')));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.run!.stageIndex, 49);
    });

    testWidgets('스테이지 소개 $tag', (t) async {
      await pumpApp(t, size, (c) => c.startStage(0));
      await reach(t, find.textContaining('시작'));
    });

    testWidgets('컬렉션 $tag', (t) async {
      late GameController g;
      await pumpApp(t, size, (c) {
        g = c;
        c.progress.runsFinished = 5;
        c.progress.useRelic(Relic.encore);
      });
      await t.tap(find.bySemanticsLabel('컬렉션'));
      await t.pump(const Duration(milliseconds: 400));
      expect(g.screen, Screen.collection);
      // 새로 모은 게 유물뿐이라 유물 탭이 먼저 열린다.
      expect(find.text('1 / 50'), findsOneWidget);
      expect(g.progress.newItems, isEmpty);
      final cell = find.byKey(const ValueKey('relic-encore'));
      await t.scrollUntilVisible(cell, 200,
          scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(cell);
      await t.pump();
      await t.tap(cell);
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('1번 사용'), findsOneWidget);
      await t.tapAt(const Offset(5, 5));
      await t.pump(const Duration(milliseconds: 500));

      await t.tap(find.text('돌'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('37 / 65'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('stone-basic')));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('아직 안 써 봤어요'), findsOneWidget);
      await t.tapAt(const Offset(5, 5));
      await t.pump(const Duration(milliseconds: 500));
      final locked = find.byKey(const ValueKey('stone-dragon'));
      await t.scrollUntilVisible(locked, 200,
          scrollable: find.byType(Scrollable).first);
      await t.ensureVisible(locked);
      await t.pump();
      await t.tap(locked);
      await t.pump(const Duration(milliseconds: 500));
      // 48번째 해금(4개씩) = 12판, 이미 5판.
      expect(find.text('7판을 더 끝내면 열려요'), findsOneWidget);
      await t.tap(find.byIcon(Icons.arrow_back_rounded));
      await t.pump(const Duration(milliseconds: 400));
      expect(g.screen, Screen.home);
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('새 지역 판: 소개부터 첫 수까지 $tag', (t) async {
      GameController.pace = 0;
      addTearDown(() => GameController.pace = 1);
      for (final n in [35, 45, 49, 50]) {
        late GameController g;
        await pumpApp(t, size, (c) {
          g = c;
          c.startStage(n - 1);
        });
        await t.pump(const Duration(seconds: 1));
        g.beginStage();
        await t.pump(const Duration(milliseconds: 300));
        for (var k = 0; k < 6; k++) {
          final i = [
            for (var i = 0; i < g.stage!.board.cells.length; i++)
              if (g.run!.canPlace(g.stage!, i)) i
          ].first;
          await g.tapCell(i);
          await t.pump(const Duration(milliseconds: 300));
          if (g.relicOffer != null) g.pickRelic(g.relicOffer!.first);
        }
        await t.pump(const Duration(milliseconds: 300));
        expect(g.stage!.turn, greaterThan(3));
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 3));
      }
    });

    testWidgets('스테이지 소개: 규칙이 많은 30스테이지 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.progress.stars[30] = 2;
        c.progress.bestScores[30] = 380;
        c.startStage(29);
      });
      await t.pump(const Duration(seconds: 1));
      // 시작 버튼은 스크롤 없이 보이고, 규칙은 모두 볼 수 있어야 한다.
      expect(find.text('시작').hitTestable(), findsOneWidget);
      for (final n in stageNotes(stageDefs[29])) {
        await reach(t, find.text(n.title));
      }
    });

    testWidgets('홈: 별이 있는 타일 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.progress.maxCleared = 10;
        c.progress.stars = {1: 3, 2: 2};
      });
      expect(find.text('13 / 150'), findsOneWidget);
    });

    testWidgets('첫 판 안내: 처음이면 안내 → 고른 스테이지 $tag', (t) async {
      await pumpApp(t, size, (c) => c.progress.tutorialDone = false);
      await t.tap(find.byKey(const ValueKey('play')));
      await t.pump(const Duration(milliseconds: 400));
      expect(c.screen, Screen.tutorial);
      // 시키는 대로 끝까지 둔다.
      for (final (x, y) in [(1, 1), (2, 1), (3, 1), (0, 1), (0, 3)]) {
        final board = find.byType(BoardView);
        final view = t.widget<BoardView>(board);
        final (p, _) = BoardView.cellGeom(view.board, view.width, y * 5 + x);
        await t.ensureVisible(board);
        await t.pump();
        await t.tapAt(t.getTopLeft(board) + p);
        for (var i = 0; i < 50; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
      }
      await reach(t, find.text('시작하기'));
      await t.tap(find.text('시작하기'));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.screen, Screen.intro);
      expect(c.progress.tutorialDone, isTrue);
    });

    testWidgets('오늘의 판: 시작 화면·결과 창·공유 그림 $tag', (t) async {
      await pumpApp(t, size, (_) {});
      await t.tap(find.byKey(const ValueKey('daily')));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.mode, PlayMode.daily);
      await reach(t, find.text('모두 같은 판'));
      c.progress.finishDaily(
          day: c.today,
          score: 12340,
          stars: 3,
          bestLine: 900,
          board: 'mmMrx-mm' * 9 + 'rrrrrrrrr',
          boardWidth: 9);
      c.goHome();
      await t.pump(const Duration(milliseconds: 500));
      await t.tap(find.byKey(const ValueKey('daily')));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(milliseconds: 600));
      await reach(t, find.text('연습으로 다시 두기'));
      await t.ensureVisible(find.text('결과 공유하기'));
      await t.pump();
      await t.tap(find.text('결과 공유하기'));
      await t.pump(const Duration(milliseconds: 400));
      await reach(t, find.text('글로 복사하기'));
    });

    for (final mode in [PlayMode.daily, PlayMode.practice]) {
      testWidgets('오늘의 판 끝 화면 ${mode.name} $tag', (t) async {
        await pumpApp(t, size, (c) {
          c.demoSettlement(fail: false);
          c.puzzle = c.todayPuzzle;
          c.mode = mode;
          c.progress.finishDaily(
              day: c.today,
              score: 322,
              stars: 3,
              bestLine: 78,
              board: 'm' * 36,
              boardWidth: 6);
        });
        await t.tapAt(Offset(size.width / 2, size.height / 3));
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        expect(find.text('결과 공유하기').evaluate().length,
            mode == PlayMode.daily ? 1 : 0);
        await reach(t, find.text('정산 다시 보기'));
        await reach(t, find.text('홈으로'));
      });
    }

    testWidgets('게임 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.startStage(0);
        c.beginStage();
      });
      await reach(t, find.text('상점 잠금'));
      await reach(t, find.textContaining('리롤'));
    });

    testWidgets('유물 고르기 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.startStage(0);
        c.beginStage();
        c.relicOfferGrade = RelicGrade.common;
        c.relicOffer = c.run!.offerRelics(RelicGrade.common);
      });
      await reach(t, find.text('선택').last);
    });

    // 끝 패널의 큰 버튼: 통과면 다음 스테이지, 실패면 다시 하기.
    String mainButton(bool fail) => fail ? '바로 다시 하기' : '스테이지 2 도전';

    for (final fail in [false, true]) {
      testWidgets('정산 ${fail ? '실패' : '통과'} $tag', (t) async {
        await pumpApp(t, size, (c) => c.demoSettlement(fail: fail));
        // 탭해서 건너뛰고 패널이 다 올라올 때까지.
        await t.tapAt(Offset(size.width / 2, size.height / 3));
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        if (!fail) await reach(t, find.textContaining('해금'));
        await reach(t, find.text(mainButton(fail)));
        await reach(t, find.text('홈으로'));
        await reach(t, find.text('정산 다시 보기'));
        // 데모 판은 진행도를 바꾸지 않는다.
        expect(c.progress.runsFinished, 0);
        expect(c.progress.maxCleared, 0);

        // 큰 버튼 → 다음(또는 같은) 스테이지 소개로 바로 간다.
        await t.tap(find.text(mainButton(fail)).first);
        await t.pump(const Duration(milliseconds: 500));
        expect(c.screen, Screen.intro);
        expect(c.run!.stageIndex, fail ? 0 : 1);
      });
    }

    testWidgets('정산 통과, 별 3개 미만이면 다시 하기 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.demoSettlement(fail: false);
        c.lastStars = 1;
      });
      await t.tapAt(Offset(size.width / 2, size.height / 3));
      for (var i = 0; i < 40; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await reach(t, find.text('다시 하고 별 더 모으기'));
      await t.tap(find.text('다시 하고 별 더 모으기'));
      await t.pump(const Duration(milliseconds: 500));
      expect(c.screen, Screen.intro);
      expect(c.run!.stageIndex, 0);
    });

    // 건너뛰지 않고 끝까지 재생: 어느 순간에도 넘치지 않고, 장 순서가 맞는지.
    for (final fail in [false, true]) {
      testWidgets('정산 전체 재생 ${fail ? '실패' : '통과'} $tag', (t) async {
        await pumpApp(t, size, (c) => c.demoSettlement(fail: fail));
        final seen = <String>[];
        void mark(String s) {
          if (!seen.contains(s) && find.text(s).evaluate().isNotEmpty) {
            seen.add(s);
          }
        }

        var negative = false;
        var ticks = 0;
        for (; ticks < 2000 && find.text('홈으로').evaluate().isEmpty; ticks++) {
          await t.pump(const Duration(milliseconds: 50));
          for (final s in [
            '라이벌 감점',
            '내 줄',
            '보너스',
            'GOAL CLEAR!',
          ]) {
            mark(s);
          }
          if (find.textContaining('−', findRichText: true).evaluate().any((e) =>
              (e.widget is RichText) &&
              (e.widget as RichText).text.toPlainText().startsWith('합계  −'))) {
            negative = true;
          }
        }
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        // 줄이 20개인 판도 15초 안에 끝난다 (예전 27.6초).
        expect(ticks * 50, lessThan(15000));
        expect(find.text(mainButton(fail)), findsWidgets);
        expect(seen.indexOf('라이벌 감점'), 0);
        expect(seen.indexOf('라이벌 감점'), lessThan(seen.indexOf('내 줄')));
        expect(negative, isTrue, reason: '감점이 먼저라 합계가 0 아래로 내려가야 함');
        expect(seen.contains('GOAL CLEAR!'), !fail);
        await reach(t, find.text('정산 다시 보기'));
      });
    }
  }
}
