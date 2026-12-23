import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/daily.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/seeded.dart';
import 'package:mokmok/core/stones.dart';

void main() {
  test('난수 순서는 고정값 (바뀌면 이미 나간 오늘의 판이 사람마다 달라진다)', () {
    final r = SeededRandom(12345);
    expect([for (var i = 0; i < 5; i++) r.nextInt(1000)], _golden);
    expect(mixSeed([1, 2, 3]), mixSeed([1, 2, 3]));
    expect(mixSeed([1, 2, 3]), isNot(mixSeed([3, 2, 1])));
  });

  test('날짜가 같으면 같은 판, 한 바퀴 안에서는 판이 겹치지 않는다', () {
    expect(DailyPuzzle.dayOf(DateTime(2026, 12, 23, 23, 59)), 1);
    expect(DailyPuzzle.dayOf(DateTime(2027, 1, 1)), 10);
    expect(DailyPuzzle.dateOf(10), DateTime.utc(2027, 1, 1));
    expect(DailyPuzzle.of(7).stageIndex, DailyPuzzle.of(7).stageIndex);
    final cycle = {for (var d = 1; d <= 15; d++) DailyPuzzle.of(d).stageIndex};
    expect(cycle.length, 15);
    expect({for (var d = 1; d <= 30; d++) DailyPuzzle.of(d).seed}.length, 30);
  });

  test('다르게 두어도 같은 턴의 상점은 같다', () {
    List<List<StoneKind>> shops({required bool fromEnd, bool reroll = false}) {
      final run = DailyPuzzle.of(3).newRun();
      final s = run.startStage();
      final out = <List<StoneKind>>[];
      for (var t = 0; t < 8; t++) {
        out.add(List.of(s.shop));
        if (reroll && t == 2) run.reroll(s);
        s.shop[0] = StoneKind.basic;
        s.selected = 0;
        final e = s.board.empties;
        run.place(s, fromEnd ? e.last : e.first);
        run.endTurn(s);
        s.turn++;
      }
      return out;
    }

    expect(shops(fromEnd: true), shops(fromEnd: false));
    // 리롤은 그 턴 상점만 바꾸고 다음 턴부터는 다시 같다.
    expect(shops(fromEnd: true, reroll: true), shops(fromEnd: false));
  });

  test('유물 후보 순서도 같다', () {
    final a = DailyPuzzle.of(5).newRun(), b = DailyPuzzle.of(5).newRun();
    expect(a.offerRelics(RelicGrade.common), b.offerRelics(RelicGrade.common));
  });

  test('폭탄으로 비운 칸에는 라이벌이 바로 다시 두지 못한다', () {
    final run = RunState(rank: 18, pool: const [StoneKind.basic], seed: 1);
    final s = run.startStage();
    final b = s.board;
    b.cells[b.index(2, 2)] = Cell.rival;
    s.shop[0] = StoneKind.bomb;
    s.selected = 0;
    run.place(s, b.index(3, 2));
    expect(b.cells[b.index(2, 2)], Cell.empty);
    expect(run.rivalCandidates(s), isNot(contains(b.index(2, 2))));
    run.endTurn(s);
    expect(run.rivalCandidates(s), contains(b.index(2, 2)));
  });

  test('중력 판에서는 폭탄 뒤 새로 둘 수 있게 된 칸을 지킨다', () {
    final run = RunState(
        rank: 18, pool: const [StoneKind.basic], stageIndex: 4, seed: 1);
    final s = run.startStage();
    final b = s.board;
    b.cells[b.index(2, 6)] = Cell.rival;
    b.cells[b.index(2, 5)] = Cell.rival;
    s.shop[0] = StoneKind.bomb;
    s.selected = 0;
    run.place(s, b.index(3, 0)); // 바닥으로 떨어진다
    expect(s.guarded, {b.index(2, 5)});
    expect(run.rivalCandidates(s), isNot(contains(b.index(2, 5))));
  });

  test('판 배율은 내 줄·감점·목표에 똑같이 곱한다', () {
    final d = stageDefs[10];
    expect(d.pointScale, 4);
    expect(targetFor(d, 18), d.baseTarget * 4);
    Board board(int k) {
      final b = Board.square(5)..pointScale = k;
      for (var x = 0; x < 4; x++) {
        b.cells[b.index(x, 0)] = Cell.mine;
        b.cells[b.index(x, 4)] = Cell.rival;
      }
      b.cells[b.index(4, 4)] = Cell.rival;
      return b;
    }

    const relics = {Relic.volume};
    final one = Scorer.score(board(1), relics),
        four = Scorer.score(board(4), relics);
    expect(four.total, one.total * 4);
    expect(four.mine.first.plain, one.mine.first.total);
  });
}

const _golden = [552, 676, 86, 303, 930];
