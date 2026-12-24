import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';

/// 문자 판으로 만든다. M 내 돌, R 라이벌, . 빈칸, # 잠긴 칸.
/// kinds: 좌표 → 돌 종류.
Board make(List<String> rows, [Map<(int, int), StoneKind> kinds = const {}]) {
  final b = Board.blank(rows.first.length, rows.length);
  for (var y = 0; y < rows.length; y++) {
    for (var x = 0; x < rows[y].length; x++) {
      b.cells[b.index(x, y)] = switch (rows[y][x]) {
        'M' => Cell.mine,
        'R' => Cell.rival,
        '#' => Cell.lock,
        _ => Cell.empty,
      };
    }
  }
  for (final e in kinds.entries) {
    b.kinds[b.index(e.key.$1, e.key.$2)] = e.value;
  }
  return b;
}

int mineTotal(Board b, [Set<Relic> relics = const {}]) =>
    Scorer.score(b, relics).mine.fold(0, (s, l) => s + l.total);

void main() {
  test('돌 65종, 해금 순서에 빠지거나 겹치는 돌 없음', () {
    expect(StoneKind.values.length, 65);
    expect(stoneDefs.length, 65);
    final all = [...starterPool, ...unlockOrder];
    expect(all.toSet().length, all.length);
    expect(all.toSet(), StoneKind.values.toSet());
  });

  test('유물 50종', () {
    expect(Relic.values.length, 50);
    expect(relicDefs.length, 50);
  });

  group('줄 길이·배율', () {
    test('왕관돌 ×3, 배율 증폭이면 ×4', () {
      final b = make(['MMM'], {(1, 0): StoneKind.crown});
      expect(mineTotal(b), 9);
      expect(mineTotal(b, {Relic.amplifier}), 12);
    });

    test('공명돌: 걸친 줄 수만큼', () {
      // 가운데 돌이 가로·세로 두 줄에 걸침
      final b = make(['.M.', 'MMM', '.M.'], {(1, 1): StoneKind.resonance});
      expect(mineTotal(b), 6 + 6);
    });
  });

  group('주변 조건', () {
    test('벽타기돌: 모서리 칸은 벽 5개 → +10', () {
      final b = make(['MMM', '...', '...'], {(0, 0): StoneKind.wallClimb});
      expect(mineTotal(b), 3 + 10);
    });

    test('고독돌: 라이벌 하나까지는 괜찮다', () {
      final b = make(['MMM', 'R..'], {(0, 0): StoneKind.lonely});
      expect(mineTotal(b), 9);
      b.cells[b.index(1, 1)] = Cell.rival;
      expect(mineTotal(b), 3);
    });

    test('구석돌: 두 면이 벽', () {
      final b = make(['MMM', '...'], {(0, 0): StoneKind.corner});
      expect(mineTotal(b), 24);
    });

    test('적진돌: 라이벌 5개 이상이면 ×6', () {
      final b = make(['RRR', 'MMM', 'RR.'], {(1, 1): StoneKind.enemyCamp});
      expect(mineTotal(b), 3 * 6);
    });

    test('무인도돌: 옆에 내 돌이 1개 이하면 +50', () {
      final b = make(['MR', 'RR'], {(0, 0): StoneKind.island});
      expect(Scorer.score(b, {}).bonusTotal, 50);
      expect(
          Scorer.score(make(['MM', 'RR'], {(0, 0): StoneKind.island}), {})
              .bonusTotal,
          50);
      expect(
          Scorer.score(make(['MM', 'MR'], {(0, 0): StoneKind.island}), {})
              .bonusTotal,
          0);
    });
  });

  group('줄 형태', () {
    test('끝돌은 끝에서만, 심장돌은 가운데에서만', () {
      expect(mineTotal(make(['MMM'], {(0, 0): StoneKind.endStone})), 6);
      expect(mineTotal(make(['MMM'], {(1, 0): StoneKind.endStone})), 3);
      expect(mineTotal(make(['MMM'], {(1, 0): StoneKind.heart})), 12);
      expect(mineTotal(make(['MMMM'], {(1, 0): StoneKind.heart})), 4);
    });

    test('벽끝돌: 양 끝이 벽', () {
      expect(mineTotal(make(['MMM'], {(0, 0): StoneKind.wallEnd})), 15);
      expect(mineTotal(make(['MMM.'], {(0, 0): StoneKind.wallEnd})), 3);
    });

    test('포로돌: 양 끝이 라이벌', () {
      expect(mineTotal(make(['RMMMR'], {(1, 0): StoneKind.captive})), 12);
    });

    test('무지개돌: 줄 안 특수 돌 종류 1개당 +3', () {
      final b = make([
        'MMM'
      ], {
        (0, 0): StoneKind.rainbow,
        (1, 0): StoneKind.cluster,
      });
      // 무지개 +6, 군집돌 이웃 2개 +2
      expect(mineTotal(b), 3 + 6 + 2);
    });

    test('완벽오목돌: 특수 돌 3개부터 ×10', () {
      final b = make([
        'MMMMM'
      ], {
        (0, 0): StoneKind.perfect,
        (1, 0): StoneKind.decoy,
        (2, 0): StoneKind.decoy,
      });
      expect(mineTotal(b), 100);
      b.kinds[2] = StoneKind.basic;
      expect(mineTotal(b), 10);
    });
  });

  group('라이벌 견제', () {
    test('방패돌이 끝을 막은 라이벌 줄은 0점, 줄마다 +20', () {
      final b = make(['MRRR'], {(0, 0): StoneKind.shield});
      expect(Scorer.score(b, {}).total, 20);
    });

    test('도둑돌: 막은 라이벌 줄 점수의 8배', () {
      final b = make(['MRRRR'], {(0, 0): StoneKind.thief});
      final r = Scorer.score(b, {});
      expect(r.rivalTotal, 4);
      expect(r.bonusTotal, 32);
    });

    test('저주돌: 옆 라이벌 줄은 0점, 그 수만큼 배율', () {
      final b = make(['RRR', 'MMM', '...', 'RRR'], {(2, 1): StoneKind.curse});
      final r = Scorer.score(b, {});
      expect(r.rivalTotal, 3); // 떨어진 줄은 그대로
      expect(r.mineTotal, 3 * 2);
    });
  });

  group('도박', () {
    test('동전돌: 실패하면 0, 행운의 여신이면 늘 ×3', () {
      final b = make(['MMM'], {(0, 0): StoneKind.coin});
      b.tags[0] = 0;
      expect(mineTotal(b), 0);
      expect(mineTotal(b, {Relic.fortune}), 9);
      b.tags[0] = 1;
      expect(mineTotal(b), 9);
    });

    test('탐욕돌: 줄에 없으면 −30', () {
      final b = make(['M..'], {(0, 0): StoneKind.greed});
      expect(Scorer.score(b, {}).total, -30);
    });

    test('역전돌: 목표보다 낮을 때만 ×4', () {
      final b = make(['MMM'], {(0, 0): StoneKind.comeback});
      expect(Scorer.score(b, {}, target: 100).total, 12);
      expect(Scorer.score(b, {}, target: 2).total, 3);
    });
  });

  group('놓을 때 효과', () {
    StageState stage(Board b, StoneKind kind) => StageState(
        def: stageDefs[0], board: b, target: 100, shop: [kind, kind, kind]);

    test('뒤집기돌: 인접 라이벌 돌을 모두 내 돌로', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      final b = make(['R.R', '...', '..R']);
      final s = stage(b, StoneKind.flip);
      run.place(s, b.index(1, 1));
      expect(b.cells.where((c) => c == Cell.rival), isEmpty);
    });

    test('다리돌은 잠긴 칸에, 유령돌은 라이벌 돌 위에', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      final b = make(['#R.']);
      final s = stage(b, StoneKind.bridge);
      expect(run.canPlace(s, 0), isTrue);
      expect(run.canPlace(s, 1), isFalse);
      s.shop = [StoneKind.ghost, StoneKind.ghost, StoneKind.ghost];
      expect(run.canPlace(s, 0), isFalse);
      expect(run.canPlace(s, 1), isTrue);
      run.place(s, 1);
      expect(b.cells[1], Cell.mine);
    });

    test('삼연돌: 3개를 두고 나서 턴이 끝나고, 각각 +4', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      final b = make(['.....']);
      final s = stage(b, StoneKind.triple);
      expect(run.place(s, 0)!.turnDone, isFalse);
      expect(run.place(s, 1)!.turnDone, isFalse);
      expect(run.place(s, 2)!.turnDone, isTrue);
      expect(mineTotal(b), 3 + 12);
    });

    test('시한폭탄돌: 4턴 뒤 주변 돌을 지움', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      final b = make(['R....', '.....', '.....']);
      final s = stage(b, StoneKind.timeBomb);
      run.place(s, b.index(1, 1));
      for (var t = 0; t < 3; t++) {
        s.turn++;
        s.shop = [StoneKind.basic, StoneKind.basic, StoneKind.basic];
        run.place(s, b.index(4, t));
      }
      expect(b.cells[0], Cell.rival);
      s.turn++;
      final out = run.place(s, b.index(3, 2))!;
      expect(out.exploded, contains(0));
      expect(b.cells[0], Cell.empty);
      expect(b.kinds[b.index(1, 1)], StoneKind.basic);
    });

    test('눈덩이돌: n번째면 +3n', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      final b = make(['.....']);
      final s = stage(b, StoneKind.snowball);
      for (var i = 0; i < 3; i++) {
        run.place(s, i);
        s.shop = [StoneKind.snowball, StoneKind.snowball, StoneKind.snowball];
      }
      expect(mineTotal(b), 3 + 3 + 6 + 9);
    });
  });

  group('새 유물', () {
    test('시간 여행: 라이벌 최근 3수를 되돌림', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 1);
      final b = make(['.....']);
      final s = StageState(
          def: stageDefs[0], board: b, target: 100, shop: starterPool);
      for (final i in [0, 1, 2, 3]) {
        b.cells[i] = Cell.rival;
        s.rivalHistory.add(i);
      }
      expect(run.takeRelic(s, Relic.timeTravel), [3, 2, 1]);
      expect(b.cells[0], Cell.rival);
    });

    test('가지치기: 라이벌 4목 이상은 감점 대신 +10', () {
      final b = make(['RRRRR']);
      expect(Scorer.score(b, {Relic.prune}).total, 10);
    });

    test('저금통: 남은 리롤 1회당 +15', () {
      final b = make(['...']);
      expect(Scorer.score(b, {Relic.piggy}, rerollsLeft: 2).bonusTotal, 30);
    });

    test('황금 비율: 배율이 둘 이상 붙은 줄 ×2', () {
      final b = make([
        'MMM'
      ], {
        (0, 0): StoneKind.mult,
        (1, 0): StoneKind.lonely,
      });
      expect(mineTotal(b), 3 * 2 * 3);
      expect(mineTotal(b, {Relic.golden}), 3 * 2 * 3 * 2);
    });
  });
}
