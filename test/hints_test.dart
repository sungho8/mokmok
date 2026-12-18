import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/services/storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 돌을 고르면 판 위에 '어디 두면 효과가 나는지'가 뜨는지,
/// 판 위 특수 돌에 지금 효과 점수가 붙는지.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<GameController> fresh() async {
    SharedPreferences.setMockInitialValues({});
    final c = GameController(await Progress.load());
    c.startStage(0);
    c.beginStage();
    return c;
  }

  test('구석돌: 구석 칸에 초록 ×4, 가운데는 표시 없음', () async {
    final c = await fresh();
    final s = c.stage!;
    s.shop = [StoneKind.corner, StoneKind.corner, StoneKind.corner];
    final h = c.placementHints;
    final b = s.board;
    final corner = h[b.index(0, 0)];
    expect(corner, isNotNull);
    expect(corner!.fires, isFalse);
    expect(corner.label, '×4');
    expect(h[b.index(2, 2)], isNull);
  });

  test('삼목돌: 3목이 되는 칸에 금색 +3', () async {
    final c = await fresh();
    final s = c.stage!;
    final b = s.board;
    b.cells[b.index(0, 0)] = Cell.mine;
    b.cells[b.index(1, 0)] = Cell.mine;
    s.shop = [StoneKind.three, StoneKind.three, StoneKind.three];
    final hint = c.placementHints[b.index(2, 0)];
    expect(hint, isNotNull);
    expect(hint!.fires, isTrue);
    expect(hint.label, '+3');
  });

  test('기본돌을 고르면 힌트 없음', () async {
    final c = await fresh();
    c.stage!.shop = [StoneKind.basic, StoneKind.basic, StoneKind.basic];
    expect(c.placementHints, isEmpty);
  });

  test('판 위 돌 효과 점수: 줄 밖 탐욕돌은 −15, 3목 안 배율돌은 +', () async {
    final c = await fresh();
    final b = c.stage!.board;
    final greed = b.index(5, 5);
    b.cells[greed] = Cell.mine;
    b.kinds[greed] = StoneKind.greed;
    for (var x = 0; x < 3; x++) {
      b.cells[b.index(x, 0)] = Cell.mine;
    }
    b.kinds[b.index(1, 0)] = StoneKind.mult;
    final g = c.effectGains;
    expect(g[greed], -15);
    expect(g[b.index(1, 0)], 3);
  });
}
