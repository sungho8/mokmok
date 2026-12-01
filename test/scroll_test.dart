import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/storage.dart';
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
    SharedPreferences.setMockInitialValues({});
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
      await reach(t, find.textContaining('목표'));
    });

    testWidgets('스테이지 소개 $tag', (t) async {
      await pumpApp(t, size, (c) => c.startStage(0));
      await reach(t, find.textContaining('시작'));
    });

    testWidgets('게임 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.startStage(0);
        c.beginStage();
      });
      await reach(t, find.text('돌 고르기'));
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

    for (final fail in [false, true]) {
      testWidgets('정산 ${fail ? '실패' : '통과'} $tag', (t) async {
        await pumpApp(t, size, (c) => c.demoSettlement(fail: fail));
        // 탭해서 건너뛰고 패널이 다 올라올 때까지.
        await t.tapAt(Offset(size.width / 2, size.height / 3));
        for (var i = 0; i < 40; i++) {
          await t.pump(const Duration(milliseconds: 100));
        }
        await reach(t, find.text('다음'));
        await reach(t, find.text('정산 다시 보기'));
      });
    }

    testWidgets('결과 $tag', (t) async {
      await pumpApp(t, size, (c) {
        c.demoSettlement(fail: false);
        c.afterSettlement();
      });
      await reach(t, find.text('홈으로'));
    });
  }
}
