import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/rival_ai.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';

StageState _stage(RunState run, int number) {
  run.stageIndex = number - 1;
  return run.startStage()
    ..shop = [StoneKind.basic, StoneKind.basic, StoneKind.basic];
}

void main() {
  test('50스테이지, 번호 순서·보스 5의 배수', () {
    expect(stageDefs.length, 50);
    for (var i = 0; i < stageDefs.length; i++) {
      final d = stageDefs[i];
      expect(d.number, i + 1);
      expect(d.boss, d.number % 5 == 0);
      final o = tierOddsFor(d.number);
      expect(o.reduce((a, b) => a + b), 100);
    }
  });

  test('한 판 내 수가 대략 16~26번', () {
    for (final d in stageDefs) {
      final b = d.build();
      final moss = d.has(StageRule.moss) ? 1 / d.mossEvery : 0;
      final turns = b.empties.length / (1 + d.rivalPerTurn + moss);
      expect(turns, inInclusiveRange(16, 26), reason: '스테이지 ${d.number}');
    }
  });

  test('중력: 누른 칸이 아니라 아래로 떨어진 칸에 놓임', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 1);
    final s = _stage(run, 5);
    final b = s.board;
    final out = run.place(s, b.index(3, 0))!;
    expect(out.cell, b.index(3, b.height - 1));
    expect(b.cells[b.index(3, b.height - 1)], Cell.mine);
    // 라이벌도 바닥에 닿은 칸에만 둔다
    for (final i in run.rivalCandidates(s)) {
      expect(b.resting(i), isTrue);
    }
  });

  test('중력: 돌이 빠지면 위 돌이 내려옴', () {
    final b = Board.mask(['...', '...', '...']);
    b.cells[b.index(0, 1)] = Cell.mine;
    b.kinds[b.index(0, 1)] = StoneKind.mult;
    b.cells[b.index(0, 2)] = Cell.rival;
    b.clear(b.index(0, 2));
    b.settle();
    expect(b.cells[b.index(0, 2)], Cell.mine);
    expect(b.kinds[b.index(0, 2)], StoneKind.mult);
    expect(b.cells[b.index(0, 1)], Cell.empty);
  });

  test('좌우 연결: 오른쪽 끝과 왼쪽 끝이 한 줄', () {
    final b = Board.mask(['MM...M'.replaceAll('M', '.')]);
    for (final x in [4, 5, 0, 1]) {
      b.cells[b.index(x, 0)] = Cell.mine;
    }
    expect(Scorer.findLines(b, Cell.mine), isEmpty);
    b.wrapX = true;
    final lines = Scorer.findLines(b, Cell.mine);
    expect(lines.length, 1);
    expect(lines.first.length, 4);
  });

  test('좌우 연결: 가로 한 줄이 통째로 차도 한 번만 셈', () {
    final b = Board.mask(['....'])..wrapX = true;
    for (var x = 0; x < 4; x++) {
      b.cells[x] = Cell.mine;
    }
    final lines = Scorer.findLines(b, Cell.mine);
    expect(lines.length, 1);
    expect(lines.first.length, 4);
  });

  test('금수: 3목 두 줄을 한 번에 만드는 칸은 못 둠', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 1);
    final s = _stage(run, 10);
    final b = s.board;
    // (3,3)에 두면 가로 3목 + 세로 3목
    for (final (x, y) in const [(1, 3), (2, 3), (3, 1), (3, 2)]) {
      b.cells[b.index(x, y)] = Cell.mine;
    }
    expect(run.canPlace(s, b.index(3, 3)), isFalse);
    expect(run.canPlace(s, b.index(0, 3)), isTrue);
  });

  test('이끼: mossEvery 턴마다 잠긴 칸 옆이 잠김', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 1);
    final s = _stage(run, 8);
    final locks = s.board.cells.where((c) => c == Cell.lock).length;
    s.turn = 2;
    expect(run.endTurn(s), isEmpty);
    s.turn = 3;
    final grown = run.endTurn(s);
    expect(grown.length, 1);
    expect(s.board.cells.where((c) => c == Cell.lock).length, locks + 1);
    expect(s.board.isEdgeCell(grown.first), isTrue);
  });

  test('라이벌 둘: 감점 ×0.5', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 1);
    final s = _stage(run, 11);
    final b = s.board;
    for (var x = 0; x < 5; x++) {
      b.cells[b.index(x, 0)] = Cell.rival;
    }
    // 5목 10점 × 0.5, 여기에 판 배율 ×4.
    expect(Scorer.score(b, {}).rivalTotal, 5 * s.def.pointScale);
  });

  test('좁은 상점·리롤 없음', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 1);
    run.stageIndex = 6;
    expect(run.startStage().shop.length, 2);
    run.stageIndex = 12;
    final s = run.startStage();
    expect(s.rerollsLeft, 0);
    expect(run.reroll(s), isFalse);
  });

  test('모든 스테이지를 봇으로 끝까지 둘 수 있음', () {
    for (final d in stageDefs) {
      final run = RunState(rank: 18, pool: starterPool, seed: d.number);
      run.stageIndex = d.number - 1;
      final s = run.startStage();
      final ai = RivalAI(Random(d.number));
      var guard = 0;
      while (!s.board.isFull && guard++ < 200) {
        s.shop = List.filled(s.def.shopSize, StoneKind.basic);
        final cell = [
          for (var i = 0; i < s.board.cells.length; i++)
            if (run.canPlace(s, i)) i
        ].first;
        run.place(s, cell);
        for (var k = 0; k < d.rivalPerTurn; k++) {
          if (run.rivalMove(s, ai) == null) break;
        }
        run.endTurn(s);
        s.turn++;
      }
      expect(s.board.isFull, isTrue, reason: '스테이지 ${d.number}');
    }
  });

  test('시작 화면 규칙 카드: 처음 나오는 요소만 NEW', () {
    expect(stageNotes(stageDefs[0]), isEmpty);
    final s11 = stageNotes(stageDefs[10]);
    expect(s11.first.isNew, isTrue);
    expect(s11.first.title, contains('2번'));
    // 5스테이지 중력은 처음, 14스테이지 중력은 다시 나옴
    expect(stageNotes(stageDefs[4]).single.isNew, isTrue);
    expect(stageNotes(stageDefs[13]).where((n) => n.title == '중력').single.isNew,
        isFalse);
  });
}
