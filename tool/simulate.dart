// 봇끼리 스테이지를 돌려 라운드 길이와 점수 분포를 본다.
// 유물은 5수마다 고른다. 기본은 지금 예상 점수를 가장 많이 올리는 유물 (greedy),
// 인자에 random 을 붙이면 무작위로 고른다.
// 실행: dart run tool/simulate.dart [판수] [random]
import 'dart:math';

import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/rival_ai.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';

const _priority = [
  StoneKind.mult,
  StoneKind.five,
  StoneKind.sibling,
  StoneKind.siege,
  StoneKind.four,
  StoneKind.three,
  StoneKind.twin,
  StoneKind.bomb,
  StoneKind.basic,
];

int _bestCell(Board b, Random rng) {
  int? best;
  var bestV = double.negativeInfinity;
  for (final i in b.empties) {
    final v = RivalAI.evaluate(b, i, Cell.mine, Cell.rival, att: 1, def: 0.8) +
        rng.nextDouble() * 20;
    if (v > bestV) {
      bestV = v;
      best = i;
    }
  }
  return best!;
}

Relic _pickRelic(RunState run, StageState s, List<Relic> offer, Random rng,
    bool random) {
  if (random) return offer[rng.nextInt(offer.length)];
  Relic? best;
  var bestV = double.negativeInfinity;
  for (final r in offer) {
    final b = s.board.copy();
    if (r == Relic.ambush) {
      // 대략: 라이벌 줄 점수가 줄어드는 만큼을 이득으로 본다.
      final probe = RunState(rank: run.rank, pool: run.pool, seed: 1)
        ..stageIndex = run.stageIndex;
      final ps = StageState(def: s.def, board: b, target: 0, shop: s.shop);
      probe.takeRelic(ps, r);
    }
    final v = Scorer.score(b, {...run.relics, r}).total + rng.nextDouble();
    if (v > bestV) {
      bestV = v;
      best = r;
    }
  }
  return best!;
}

void main(List<String> args) {
  final games = args.isEmpty ? 200 : int.parse(args.first);
  final random = args.contains('random');
  for (var si = 0; si < stageDefs.length; si++) {
    final totals = <int>[];
    final turns = <int>[];
    var picks = 0;
    for (var g = 0; g < games; g++) {
      final run = RunState(rank: 18, pool: starterPool, seed: g * 31 + si);
      run.stageIndex = si;
      final ai = RivalAI(Random(g));
      final rng = Random(g + 999);
      final s = run.startStage();
      while (!s.board.isFull) {
        final order = List.of(s.shop)
          ..sort((a, c) => _priority.indexOf(a).compareTo(_priority.indexOf(c)));
        s.selected = s.shop.indexOf(order.first);
        var done = false;
        while (!done && !s.board.isFull) {
          done = run.place(s, _bestCell(s.board, rng))!.turnDone;
        }
        for (var k = 0; k < s.def.rivalPerTurn; k++) {
          if (run.rivalMove(s, ai) == null) break;
        }
        final grade = relicGradeAfterTurn(s.turn);
        s.turn++;
        if (grade != null && !s.board.isFull) {
          final offer = run.offerRelics(grade);
          run.takeRelic(s, _pickRelic(run, s, offer, rng, random));
          picks++;
        }
      }
      totals.add(Scorer.score(s.board, run.relics).total);
      turns.add(s.turn - 1);
    }
    totals.sort();
    int q(double p) => totals[((totals.length - 1) * p).round()];
    final target = targetFor(stageDefs[si], 18);
    final pass = totals.where((t) => t >= target).length / totals.length;
    // 유물 넣기 전 통과율(90/81/52%)을 유지하는 목표.
    const keep = [0.90, 0.81, 0.52];
    final suggested = q(1 - keep[si]);
    print('스테이지 ${si + 1}: 평균 턴 ${(turns.reduce((a, b) => a + b) / turns.length).toStringAsFixed(1)}'
        ' · 점수 p25/p50/p75 = ${q(.25)}/${q(.5)}/${q(.75)}'
        ' · 유물 ${(picks / games).toStringAsFixed(1)}개'
        ' · 목표 $target 통과율 ${(pass * 100).toStringAsFixed(0)}%'
        ' · 통과율 ${(keep[si] * 100).round()}% 유지 목표 ≈ $suggested');
  }
}
