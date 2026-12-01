import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';

Board _board(List<String> rows, [Map<(int, int), StoneKind> kinds = const {}]) {
  final b = Board.blank(rows.first.length, rows.length);
  for (var y = 0; y < rows.length; y++) {
    for (var x = 0; x < rows[y].length; x++) {
      final i = b.index(x, y);
      b.cells[i] = switch (rows[y][x]) {
        'M' => Cell.mine,
        'R' => Cell.rival,
        '#' => Cell.hole,
        'L' => Cell.lock,
        _ => Cell.empty,
      };
    }
  }
  kinds.forEach((p, k) => b.kinds[b.index(p.$1, p.$2)] = k);
  return b;
}

void main() {
  test('기본 점수: 3목 3, 4목 4, 5목 10, 6목 6', () {
    expect(Scorer.baseFor(3), 3);
    expect(Scorer.baseFor(4), 4);
    expect(Scorer.baseFor(5), 10);
    expect(Scorer.baseFor(6), 6);
  });

  test('줄은 같은 방향 최대 길이 하나로만 센다', () {
    final b = _board(['MMMMM', '.....', '.....']);
    final lines = Scorer.findLines(b, Cell.mine);
    expect(lines.length, 1);
    expect(lines.single.length, 5);
    expect(Scorer.score(b, {}).total, 10);
  });

  test('6목은 5목보다 점수가 낮다', () {
    final b = _board(['MMMMMM']);
    expect(Scorer.score(b, {}).total, 6);
  });

  test('라이벌 줄은 같은 규칙으로 뺀다', () {
    final b = _board(['MMMM.', 'RRR..']);
    expect(Scorer.score(b, {}).total, 4 - 3);
  });

  test('구멍과 잠긴 칸은 줄을 끊는다', () {
    final b = _board(['MM#MM', 'MMLMM']);
    expect(Scorer.findLines(b, Cell.mine), isEmpty);
  });

  test('더하기 먼저, 곱하기 나중: 삼목돌 + 배율돌 3목 = (3+3)×2', () {
    final b =
        _board(['MMM'], {(0, 0): StoneKind.three, (1, 0): StoneKind.mult});
    expect(Scorer.score(b, {}).total, 12);
  });

  test('배율돌 두 개면 ×4', () {
    final b =
        _board(['MMMMM'], {(0, 0): StoneKind.mult, (4, 0): StoneKind.mult});
    expect(Scorer.score(b, {}).total, 40);
  });

  test('교차점의 돌은 두 줄 모두에 효과를 준다', () {
    final b = _board(['MMM', '.M.', '.M.'], {(1, 0): StoneKind.mult});
    // 가로 3목 ×2 = 6, 세로 3목 ×2 = 6
    expect(Scorer.score(b, {}).total, 12);
  });

  test('포위돌: 주변 라이벌 1개당 배율 +1', () {
    final b = _board(['RRR', 'MMM', '...'], {(1, 1): StoneKind.siege});
    // 가운데 돌 주변 라이벌 3개 → ×4. 라이벌 3목 −3
    expect(Scorer.score(b, {}).total, 3 * 4 - 3);
  });

  test('형제돌 2개가 같은 줄이면 ×4', () {
    final b = _board(
        ['MMMM'], {(0, 0): StoneKind.sibling, (1, 0): StoneKind.sibling});
    expect(Scorer.score(b, {}).total, 16);
  });

  test('오목 순혈: 5목만 인정하고 ×3', () {
    final b = _board(['MMMMM', '.....', 'MMM..']);
    expect(Scorer.score(b, {Relic.purist}).total, 30);
  });

  test('교차로 유물: 두 줄 이상에 속한 돌 1개당 +5', () {
    final b = _board(['MMM', '.M.', '.M.']);
    expect(Scorer.score(b, {Relic.crossroad}).total, 3 + 3 + 5);
  });

  test('쌍돌은 두 번 둔 뒤에 턴이 끝난다', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 1);
    final s = run.startStage();
    s.shop = [StoneKind.twin, StoneKind.basic, StoneKind.basic];
    s.selected = 0;
    final a = run.place(s, 0)!;
    expect(a.turnDone, isFalse);
    expect(s.inMultiPlacement, isTrue);
    final b = run.place(s, 1)!;
    expect(b.turnDone, isTrue);
    expect(s.board.cells[0], Cell.mine);
    expect(s.board.cells[1], Cell.mine);
  });

  test('상점 잠금: 고른 칸만 새로 채운다', () {
    final run = RunState(rank: 18, pool: starterPool, seed: 2);
    final s = run.startStage();
    s.shop = [StoneKind.mult, StoneKind.four, StoneKind.three];
    s.locked = true;
    s.selected = 0;
    run.place(s, 0);
    expect(s.shop[1], StoneKind.four);
    expect(s.shop[2], StoneKind.three);
  });

  group('새 유물', () {
    test('사선의 달인: 대각선 줄 +4', () {
      final b = _board(['M..', '.M.', '..M']);
      expect(Scorer.score(b, {Relic.diagonal}).total, 3 + 4);
    });

    test('중앙 장악: 한가운데 칸을 지나는 줄 ×2', () {
      // 6×6의 한가운데는 (2..3, 2..3)
      final b =
          _board(['MMM...', '......', '..MMM.', '......', '......', '......']);
      expect(Scorer.score(b, {Relic.center}).total, 3 + 3 * 2);
    });

    test('끝없는 줄: 6목 = 18', () {
      final b = _board(['MMMMMM']);
      expect(Scorer.score(b, {Relic.endless}).total, 18);
    });

    test('물량 공세: 내 줄 1개당 +2', () {
      final b = _board(['MMM', '...', 'MMM']);
      final r = Scorer.score(b, {Relic.volume});
      expect(r.total, 3 + 3 + 4);
      expect(r.bonuses.single.value, 4);
    });

    test('철벽: 라이벌 3목은 감점 없음, 4목은 그대로', () {
      final b = _board(['RRR..', 'RRRR.', 'MMMM.']);
      expect(Scorer.score(b, {}).total, 4 - 3 - 4);
      expect(Scorer.score(b, {Relic.wall}).total, 4 - 4);
    });

    test('보급: 리롤 3회 추가', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 3);
      final s = run.startStage();
      run.takeRelic(s, Relic.supply);
      expect(s.rerollsLeft, rerollsPerStage + 3);
    });

    test('기습: 가장 긴 라이벌 줄부터 2개 제거', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 4);
      final s = run.startStage();
      for (var x = 0; x < 4; x++) {
        s.board.cells[s.board.index(x, 0)] = Cell.rival;
      }
      s.board.cells[s.board.index(0, 5)] = Cell.rival;
      final removed = run.takeRelic(s, Relic.ambush);
      expect(removed.length, 2);
      expect(s.board.yOf(removed.first), 0);
      expect(s.board.cells.where((c) => c == Cell.rival).length, 3);
    });

    test('고급 상점: 1등급 확률을 2·3등급으로 옮긴다', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 5);
      expect(run.odds, [72, 22, 6, 0]);
      run.relics.add(Relic.luxury);
      expect(run.odds, [42, 37, 21, 0]);
    });
  });

  group('유물 타이밍', () {
    test('5·15·25수 일반, 10·20·30수 희귀', () {
      expect(relicGradeAfterTurn(4), isNull);
      expect(relicGradeAfterTurn(5), RelicGrade.common);
      expect(relicGradeAfterTurn(10), RelicGrade.rare);
      expect(relicGradeAfterTurn(15), RelicGrade.common);
      expect(relicGradeAfterTurn(20), RelicGrade.rare);
      expect(relicGradeAfterTurn(25), RelicGrade.common);
      expect(relicGradeAfterTurn(30), RelicGrade.rare);
    });

    test('다음 유물까지 남은 수', () {
      expect(turnsUntilRelic(1), 5);
      expect(turnsUntilRelic(5), 1);
      expect(turnsUntilRelic(6), 5);
    });

    test('후보는 해당 등급에서, 가진 유물은 빼고 3개', () {
      final run = RunState(rank: 18, pool: starterPool, seed: 6);
      run.relics.add(Relic.aesthete);
      final offer = run.offerRelics(RelicGrade.common);
      expect(offer.length, 3);
      expect(offer.toSet().length, 3);
      expect(offer, isNot(contains(Relic.aesthete)));
      expect(
          offer.every((r) => relicDefs[r]!.grade == RelicGrade.common), isTrue);
    });
  });

  test('정산 내역(parts)으로 다시 계산해도 줄 점수와 같다', () {
    final rng = Random(7);
    final kinds = StoneKind.values;
    for (var k = 0; k < 300; k++) {
      final b = Board.blank(7, 7);
      for (var i = 0; i < b.cells.length; i++) {
        final r = rng.nextDouble();
        b.cells[i] = r < 0.5 ? Cell.mine : (r < 0.85 ? Cell.rival : Cell.empty);
        if (b.cells[i] == Cell.mine && rng.nextDouble() < 0.3) {
          b.kinds[i] = kinds[rng.nextInt(kinds.length)];
        }
      }
      final relics = {
        for (final r in Relic.values)
          if (rng.nextDouble() < 0.3) r
      };
      final res = Scorer.score(b, relics);
      for (final l in res.mine) {
        var base = Scorer.baseFor(l.line.length);
        var add = 0, mult = 1;
        for (final p in l.parts) {
          switch (p.kind) {
            case PartKind.base:
              base *= p.value;
            case PartKind.add:
              add += p.value;
            case PartKind.mult:
              mult *= p.value;
          }
        }
        expect((base + add) * mult, l.total, reason: l.tags.join(','));
      }
    }
  });
}
