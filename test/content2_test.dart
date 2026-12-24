import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/daily.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/rival_ai.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';

import 'stones_test.dart' show make, mineTotal;

/// 2026-12-24에 추가한 돌 15종·유물 14종·판 규칙 6가지.
(RunState, StageState) game(List<String> rows,
    {int stage = 1, Map<(int, int), StoneKind> kinds = const {}}) {
  final run = RunState(rank: 18, pool: starterPool, seed: 1)
    ..stageIndex = stage - 1;
  final b = make(rows, kinds);
  final s = StageState(
      def: stageDefs[stage - 1],
      board: b,
      target: 100,
      shop: [StoneKind.basic, StoneKind.basic, StoneKind.basic]);
  for (var i = 0; i < b.cells.length; i++) {
    if (b.cells[i] == Cell.mine) {
      b.kinds[i] ??= StoneKind.basic;
      b.placedAt[i] = 1;
    }
  }
  s.turn = 2;
  return (run, s);
}

PlaceOutcome put(RunState run, StageState s, StoneKind k, int x, int y) {
  s.shop[0] = k;
  s.selected = 0;
  return run.place(s, s.board.index(x, y))!;
}

void main() {
  group('줄 점수 돌', () {
    test('씨앗돌: 3턴마다 +1', () {
      final b = make(['MMM'], {(1, 0): StoneKind.seed});
      b.placedAt.addAll({0: 8, 1: 1, 2: 7});
      expect(mineTotal(b), 3 + 2);
    });
    test('단짝돌: 옆 특수 돌만 센다', () {
      final b =
          make(['MMM'], {(1, 0): StoneKind.buddy, (0, 0): StoneKind.shield});
      expect(mineTotal(b), 3 + 2);
    });
    test('울타리돌: 벽에 닿은 끝마다 +3', () {
      expect(mineTotal(make(['MMM'], {(0, 0): StoneKind.fence})), 9);
      expect(mineTotal(make(['MMM.'], {(0, 0): StoneKind.fence})), 6);
    });
    test('대칭돌: 정반대 칸이 내 돌이면 ×3, 가운데 칸은 해당 없음', () {
      expect(mineTotal(make(['MMM'], {(0, 0): StoneKind.mirrorStone})), 9);
      expect(mineTotal(make(['MMM'], {(1, 0): StoneKind.mirrorStone})), 3);
      expect(mineTotal(make(['MMM.'], {(0, 0): StoneKind.mirrorStone})), 3);
    });
    test('유물돌: 유물 1개당 +2', () {
      final b = make(['MMM.'], {(0, 0): StoneKind.relicStone});
      expect(mineTotal(b, {Relic.wall, Relic.piggy}), 3 + 4);
    });
    test('복수돌: 라이벌 줄 4개부터', () {
      final rows = ['MMM', '...', 'RRR', '...', 'RRR', '...', 'RRR', '...'];
      const k = {(0, 0): StoneKind.revenge};
      expect(mineTotal(make([...rows, 'RR.'], k)), 3);
      expect(mineTotal(make([...rows, 'RRR'], k)), 9);
    });
    test('장목돌 6목부터, 용돌은 4목부터 길이만큼', () {
      expect(mineTotal(make(['MMMMM'], {(0, 0): StoneKind.longRow})), 10);
      expect(mineTotal(make(['MMMMMM'], {(0, 0): StoneKind.longRow})), 30);
      expect(mineTotal(make(['MMM'], {(0, 0): StoneKind.dragon})), 3);
      expect(mineTotal(make(['MMMMM'], {(0, 0): StoneKind.dragon})), 50);
    });
    test('톱니돌: 돌과 유물의 + 점수를 세 배로', () {
      final b =
          make(['MMM'], {(0, 0): StoneKind.gear, (1, 0): StoneKind.three});
      expect(mineTotal(b), 3 + 15);
      expect(mineTotal(b, {Relic.aesthete}), 3 + 24);
    });
    test('배수진돌: 리롤이 남아 있으면 효과 없음', () {
      final b = make(['MMM'], {(0, 0): StoneKind.lastStand});
      expect(Scorer.score(b, {}, rerollsLeft: 1).total, 3);
      expect(Scorer.score(b, {}).total, 9);
    });
  });

  group('놓을 때 효과', () {
    test('사슬돌: 앞 턴 돌 옆이면 ×3', () {
      var (run, s) = game(['MM.....']);
      put(run, s, StoneKind.chain, 2, 0);
      expect(mineTotal(s.board), 9);
      (run, s) = game(['MM.....']);
      s.turn = 3; // 바로 앞 턴이 아님
      put(run, s, StoneKind.chain, 2, 0);
      expect(mineTotal(s.board), 3);
    });
    test('선물돌: 리롤 +2', () {
      final (run, s) = game(['...']);
      final before = s.rerollsLeft;
      put(run, s, StoneKind.gift, 0, 0);
      expect(s.rerollsLeft, before + 2);
    });
    test('밀치기돌: 뒤가 빈 라이벌만 밀린다', () {
      final (run, s) = game(['.....', '.R.RR', '.....']);
      put(run, s, StoneKind.push, 2, 1);
      final b = s.board;
      expect(b.cells[b.index(0, 1)], Cell.rival);
      expect(b.cells[b.index(1, 1)], Cell.empty);
      expect(b.cells[b.index(3, 1)], Cell.rival);
      expect(b.captured, 0);
    });
    test('세공돌: 옆 기본돌이 배율돌이 된다', () {
      final (run, s) = game(['MM.']);
      put(run, s, StoneKind.polish, 2, 0);
      expect(s.board.kinds[1], StoneKind.mult);
      expect(mineTotal(s.board), 6);
    });
    test('운석돌: 가로줄 라이벌을 없애고 그 자리를 지킨다', () {
      final (run, s) = game(['R.R.R', 'R....']);
      put(run, s, StoneKind.meteor, 1, 0);
      final b = s.board;
      expect(b.cells.where((c) => c == Cell.rival).length, 1);
      expect(s.guarded, {0, 2, 4});
      expect(b.captured, 3);
      expect(Scorer.score(b, {Relic.bounty}).bonusTotal, 30);
    });
    test('미리보기와 실제로 둔 결과가 같다', () {
      final rng = Random(3);
      for (final k in [
        StoneKind.push,
        StoneKind.polish,
        StoneKind.meteor,
        StoneKind.chain,
        StoneKind.ghost,
        StoneKind.bomb,
      ]) {
        for (var n = 0; n < 40; n++) {
          final rows = [
            for (var y = 0; y < 6; y++)
              [for (var x = 0; x < 6; x++) 'MR...'[rng.nextInt(5)]].join()
          ];
          final (run, s) = game(rows);
          s.shop[0] = k;
          final cell = [
            for (var i = 0; i < 36; i++)
              if (run.canPlace(s, i)) i
          ].first;
          final seen = run.previewPlace(s, cell, k);
          run.place(s, cell);
          expect(s.board.cells, seen.cells, reason: k.name);
          expect(s.board.kinds, seen.kinds, reason: k.name);
          expect(s.board.tags, seen.tags, reason: k.name);
          expect(s.board.captured, seen.captured, reason: k.name);
        }
      }
    });
  });

  group('유물', () {
    int bonus(Board b, Relic r) => Scorer.score(b, {r}).bonusTotal;
    test('네 귀퉁이·나침반·대가족', () {
      final full = make(['MMM', 'MMM', 'MMM']);
      expect(bonus(full, Relic.corners), 4 * 20);
      expect(bonus(full, Relic.compass), 60);
      expect(bonus(full, Relic.bigFamily), 60); // 8줄
      expect(bonus(make(['MMM', '.M.', '.M.']), Relic.bigFamily), 0);
    });
    test('짝수의 법칙·기본기·피날레', () {
      expect(mineTotal(make(['MMMM']), {Relic.evenRows}), 9);
      expect(mineTotal(make(['MMMMM']), {Relic.evenRows}), 10);
      expect(
          mineTotal(make(['MMM'], {(0, 0): StoneKind.shield}), {Relic.basics}),
          3 + 8);
      final b = make(['MMM.MMM']);
      b.placedAt.addAll({0: 1, 1: 2, 2: 3, 4: 4, 5: 5, 6: 10});
      expect(mineTotal(b, {Relic.finale}), 3 + 6);
    });
    test('짝 맞추기·팔방미인', () {
      final b = make([
        'MMM.M'
      ], {
        (0, 0): StoneKind.shield,
        (1, 0): StoneKind.shield,
        (2, 0): StoneKind.shield,
        (4, 0): StoneKind.thief,
      });
      expect(bonus(b, Relic.pairs), 15);
      expect(bonus(b, Relic.diversity), 6);
    });
    test('앙코르: 가장 큰 줄을 한 번 더, 판 배율도 그대로', () {
      final b = make(['MMM.MMMMM'])..pointScale = 4;
      expect(Scorer.score(b, {Relic.encore}).total, (3 + 10 + 10) * 4);
    });
    test('황금 손길·연금술: 빈칸이 황금 칸이 된다', () {
      final (run, s) = game(['MM...', '.....', '.....']);
      run.takeRelic(s, Relic.gilded);
      expect(s.board.gold.length, 2);
      expect(s.board.gold, contains(2));
      run.takeRelic(s, Relic.alchemy);
      expect(s.board.gold.length, 7);
      // 스테이지 정의의 판은 건드리지 않는다.
      expect(stageDefs[0].build().gold, isEmpty);
    });
    test('휴전: 라이벌의 네 수를 쉰다', () {
      final (run, s) = game(['.....']);
      run.takeRelic(s, Relic.truce);
      expect([for (var k = 0; k < 5; k++) run.restRival(s)],
          [true, true, true, true, false]);
    });
    test('올인: 리롤을 다 쓰고 4등급으로 채운다', () {
      final run =
          RunState(rank: 18, pool: [...starterPool, ...unlockOrder], seed: 2);
      final s = run.startStage();
      run.takeRelic(s, Relic.allIn);
      expect(s.rerollsLeft, 0);
      expect(s.shop.map((k) => stoneDefs[k]!.tier).toSet(), {4});
    });
  });

  group('밸런스 조정 (2026-12-24)', () {
    test('장벽돌·바리케이드: 다른 빈칸이 있는 한 라이벌이 못 둔다', () {
      final (run, s) = game(['.....', '.....', '.....']);
      put(run, s, StoneKind.barrier, 2, 1);
      final b = s.board;
      expect(b.reserved.length, 2);
      expect(b.cells.where((c) => c == Cell.lock), isEmpty);
      expect(run.rivalCandidates(s).toSet().intersection(b.reserved), isEmpty);
      run.takeRelic(s, Relic.barricade);
      expect(b.reserved.length, 5);
      // 남은 칸이 전용 칸뿐이면 라이벌도 둘 수 있다 (판이 멈추지 않게).
      for (final i in b.empties) {
        if (!b.reserved.contains(i)) b.cells[i] = Cell.rival;
      }
      expect(run.rivalCandidates(s).toSet(), b.reserved);
    });
    test('배율 증폭: 모든 돌의 배율 +1, 유물 배율은 그대로', () {
      final b = make(['MMM'], {(0, 0): StoneKind.endStone});
      expect(mineTotal(b, {Relic.amplifier}), 9);
      expect(mineTotal(b, {Relic.amplifier, Relic.finale}), 9 * 2);
    });
    test('흡수 결계: 라이벌 줄 점수의 2배', () {
      final b = make(['RRR..', 'RRRRR']);
      final r = Scorer.score(b, {Relic.absorbWard});
      expect(r.total, (3 + 10) * 2);
    });
    test('막차돌: 빈칸 10개 이하일 때', () {
      var (run, s) = game(['MM........']);
      put(run, s, StoneKind.lastCar, 2, 0);
      expect(mineTotal(s.board), 15);
      (run, s) = game(['MM...........']);
      put(run, s, StoneKind.lastCar, 2, 0);
      expect(mineTotal(s.board), 3); // 빈칸 11개일 때
    });
    test('상점을 채우는 유물은 잠가 둔다', () {
      for (final r in [Relic.reinforce, Relic.fortune, Relic.allIn]) {
        final run =
            RunState(rank: 18, pool: [...starterPool, ...unlockOrder], seed: 2);
        final s = run.startStage();
        run.takeRelic(s, r);
        expect(s.locked, isTrue, reason: r.name);
        final rest = s.shop.skip(1).toList();
        run.place(s, 0);
        expect(s.shop.skip(1), rest, reason: r.name);
      }
    });
    test('설명은 짧게', () {
      expect([
        for (final d in stoneDefs.values)
          if (d.effect.length > 24) d.effect,
        for (final d in relicDefs.values)
          if (d.effect.length > 24) d.effect,
      ], isEmpty);
    });
  });

  group('판 규칙', () {
    test('황금 칸: 내 줄도 라이벌 줄도 ×2, 여러 칸을 지나도 한 번', () {
      final b = make(['MMM', '...', 'RRR'])..gold = {0, 1, 6};
      final r = Scorer.score(b, {});
      expect(r.mineTotal, 6);
      expect(r.rivalTotal, 6);
    });
    test('물살: 벽 사이에서만 돌고 돌 정보도 따라간다', () {
      final b = make(['M.R#MM.'], {(0, 0): StoneKind.crown});
      b.tide();
      expect(b.cells.map((c) => c.name[0]).join(), 'rmelemm');
      expect(b.kinds[1], StoneKind.crown);
      expect(b.kinds.containsKey(0), isFalse);
    });
    test('위아래·네 방향 연결에서 줄을 한 번만 센다', () {
      final v = make(['M..', 'M..', '...', 'M..'])..wrapY = true;
      expect(Scorer.findLines(v, Cell.mine).single.length, 3);
      final all = make(['MMMM', 'MMMM', 'MMMM', 'MMMM'])
        ..wrapX = true
        ..wrapY = true;
      // 네 방향마다 4줄씩, 모두 한 바퀴(4칸).
      final lines = Scorer.findLines(all, Cell.mine);
      expect(lines.length, 16);
      expect(lines.every((l) => l.cells.toSet().length == 4), isTrue);
    });
    test('따라쟁이: 정반대 칸, 막혔으면 다른 칸', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1)
        ..stageIndex = 32;
      final s = run.startStage();
      put(run, s, StoneKind.basic, 0, 0);
      expect(run.rivalMove(s, RivalAI(Random(1))), 48);
      put(run, s, StoneKind.basic, 3, 3); // 한가운데는 자기 자신이 정반대
      expect(run.rivalMove(s, RivalAI(Random(1))), isNot(24));
    });
    test('녹는 얼음: 잠긴 칸이 줄고, 판이 다 차면 더 녹지 않는다', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1)
        ..stageIndex = 40;
      final s = run.startStage()..turn = 2;
      int ice() => s.board.cells.where((c) => c == Cell.lock).length;
      final before = ice();
      run.endTurn(s);
      expect(ice(), before - 1);
      expect(s.event, StageRule.melt);
      for (final i in s.board.empties) {
        s.board.cells[i] = Cell.rival;
      }
      expect(run.endTurn(s), isEmpty);
    });
    test('습격: 기본돌만 빼앗긴다', () {
      final (run, s) = game(['MMM....'],
          stage: 46, kinds: {(0, 0): StoneKind.crown, (2, 0): StoneKind.three});
      s.turn = 3;
      run.endTurn(s);
      expect(s.board.cells[1], Cell.rival);
      expect(s.board.kinds.containsKey(1), isFalse);
      s.turn = 6;
      expect(run.endTurn(s), isEmpty);
    });
    test('30과 50스테이지를 깨면 급수가 오른다', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      expect([
        for (run.stageIndex = 0; run.stageIndex < 50; run.stageIndex++)
          if (run.ranksUp) run.stageIndex + 1
      ], [
        30,
        50
      ]);
    });
  });

  test('이미 나간 오늘의 판에는 새 돌·유물이 섞이지 않는다', () {
    final old = DailyPuzzle.of(2).newRun(), now = DailyPuzzle.of(3).newRun();
    expect(old.pool.length, 50);
    expect(old.relicPool.length, 36);
    expect(now.pool.length, 65);
    expect(now.relicPool.length, 50);
    final later = {for (var d = 16; d < 39; d++) DailyPuzzle.of(d).stageIndex};
    expect(later.length, 23);
  });
}
