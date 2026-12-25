import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/move_fx.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/stones.dart';
import 'package:mokmok/game_controller.dart';
import 'package:mokmok/main.dart';
import 'package:mokmok/services/storage.dart';
import 'package:mokmok/ui/widgets/board_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 둔 수의 결과를 연출이 알맞게 읽는지, 결과가 라이벌 차례보다 먼저 나오는지.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<GameController> fresh(List<String> rows, StoneKind kind,
      [List<Relic> relics = const []]) async {
    SharedPreferences.setMockInitialValues({'tutorialDone': true});
    final c = GameController(await Progress.load());
    c.startStage(0);
    c.beginStage();
    final b = c.stage!.board;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final i = b.index(x, y);
        if (rows[y][x] == 'R') b.cells[i] = Cell.rival;
        if (rows[y][x] == 'M') b.takeAsMine(i, StoneKind.basic, 1);
      }
    }
    c.run!.relics.addAll(relics);
    c.stage!.shop = [kind, StoneKind.basic, StoneKind.basic];
    return c;
  }

  Future<MoveFx> play(List<String> rows, (int, int) at, StoneKind kind,
      [List<Relic> relics = const []]) async {
    GameController.pace = 0;
    addTearDown(() => GameController.pace = 1);
    final c = await fresh(rows, kind, relics);
    await c.tapCell(c.stage!.board.index(at.$1, at.$2));
    return c.moveFx!;
  }

  test('유물 단계: 4 → 8 → 24, 합계는 17 오름', () async {
    final fx = await play(['MMM.'], (3, 0), StoneKind.basic,
        [Relic.fourMaster, Relic.horizontal]);
    expect(fx.baseTotal, 4);
    expect(fx.stoneTotal, 4);
    expect([for (final s in fx.steps) (s.relic, s.text, s.total)],
        [(Relic.horizontal, '+4', 8), (Relic.fourMaster, '×3', 24)]);
    expect(fx.gain, 17);
  });

  test('마지막 단계는 늘 줄 점수와 같다', () async {
    final fx = await play(['MMMM.'], (4, 0), StoneKind.five, Relic.values);
    expect(
        fx.steps.lastWhere((s) => s.total != null).total, fx.lines.first.total);
    expect(fx.endAt, lessThanOrEqualTo(1500));
  });

  test('폭탄: 부서진 돌과 되찾은 점수', () async {
    final fx = await play(['', '.RRRR.'], (2, 2), StoneKind.bomb);
    expect(fx.struck.values, [false]);
    expect(fx.gain, greaterThan(0));
    expect(fx.flipped, isEmpty);
  });

  test('뒤집기: 부서지지 않고 내 돌이 된다', () async {
    final fx = await play(['', '.RRR.'], (2, 2), StoneKind.flip);
    expect(fx.flipped, hasLength(3));
    expect(fx.struck, isEmpty);
  });

  test('라이벌이 이을 자리를 막음', () async {
    final fx = await play(['.RR.R.'], (3, 0), StoneKind.basic);
    expect(fx.blocked, [1, 2, 3, 4]);
    expect(fx.setup, isEmpty);
  });

  test('다음에 이을 칸은 비어 있는 곳만', () async {
    final fx = await play(['..M..'], (3, 0), StoneKind.basic);
    expect(fx.setup, [1, 4]);
    expect((await play([], (0, 0), StoneKind.basic)).setup, isEmpty);
  });

  test('줄 밖 탐욕돌은 깎인 점수를 알린다', () async {
    final fx = await play([], (0, 0), StoneKind.greed);
    expect(fx.gain, -30);
  });

  testWidgets('결과가 먼저, 합계는 숫자가 닿을 때, 그다음 라이벌', (t) async {
    final c = await fresh(['MM.'], StoneKind.three);
    await t.pumpWidget(MokMokApp(controller: c));
    final move = c.tapCell(2);
    await t.pump(const Duration(milliseconds: 100));
    expect(c.resolving, isTrue);
    expect(c.busy, isFalse);
    expect(c.heldTotal, 0);
    await t.pump(const Duration(milliseconds: 80));
    await t.pump(const Duration(milliseconds: 1000));
    expect(c.heldTotal, isNull);
    await t.pump(const Duration(milliseconds: 60));
    expect(c.busy, isTrue);
    expect(c.stage!.lastRival, isEmpty);
    for (var k = 0; k < 20; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await move;
    expect(c.busy, isFalse);
    expect(c.stage!.lastRival, hasLength(1));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('연출이 끝나도 내 돌이 다시 떨어지지 않는다', (t) async {
    final c = await fresh(['MM.'], StoneKind.three);
    await t.pumpWidget(MokMokApp(controller: c));
    final move = c.tapCell(2);
    await t.pump(const Duration(milliseconds: 100));
    final drop = find.byKey(const ValueKey('drop-2-mine'));
    final first = t.element(drop);
    for (var k = 0; k < 30; k++) {
      await t.pump(const Duration(milliseconds: 100));
      expect(identical(t.element(drop), first), isTrue, reason: '${k + 2}00ms');
    }
    await move;
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('화면을 누르면 결과를 건너뛰고 바로 라이벌 차례', (t) async {
    final c = await fresh(['MM.'], StoneKind.three);
    await t.pumpWidget(MokMokApp(controller: c));
    final move = c.tapCell(2);
    await t.pump(const Duration(milliseconds: 100));
    await t.tapAt(t.getCenter(find.byType(BoardView)));
    await t.pump();
    expect(c.busy, isTrue);
    expect(c.heldTotal, isNull);
    for (var k = 0; k < 10; k++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await move;
    expect(c.stage!.turn, 2);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('숫자는 점수 막대를 누르는 동안만', (t) async {
    final c = await fresh(['MMM'], StoneKind.basic);
    await t.pumpWidget(MokMokApp(controller: c));
    await t.pump(const Duration(milliseconds: 500));
    bool shown() => t.widget<BoardView>(find.byType(BoardView)).showNumbers;
    expect(shown(), isFalse);
    final hold = await t
        .startGesture(t.getCenter(find.byIcon(Icons.visibility_rounded)));
    await t.pump(const Duration(milliseconds: 50));
    expect(shown(), isTrue);
    await hold.up();
    await t.pump(const Duration(milliseconds: 50));
    expect(shown(), isFalse);
    await t.pumpWidget(const SizedBox());
  });
}
