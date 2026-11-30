// 봇끼리 스테이지를 돌려 라운드 길이와 점수 분포를 본다.
// 실행: dart run tool/simulate.dart [판수]
import 'dart:math';

import 'package:mokmok/core/board.dart';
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

void main(List<String> args) {
  final games = args.isEmpty ? 200 : int.parse(args.first);
  for (var si = 0; si < stageDefs.length; si++) {
    final totals = <int>[];
    final turns = <int>[];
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
        s.turn++;
      }
      totals.add(Scorer.score(s.board, run.relics).total);
      turns.add(s.turn - 1);
    }
    totals.sort();
    int q(double p) => totals[((totals.length - 1) * p).round()];
    final target = targetFor(stageDefs[si], 18);
    final pass = totals.where((t) => t >= target).length / totals.length;
    print('스테이지 ${si + 1}: 평균 턴 ${(turns.reduce((a, b) => a + b) / turns.length).toStringAsFixed(1)}'
        ' · 점수 p25/p50/p75 = ${q(.25)}/${q(.5)}/${q(.75)}'
        ' · 목표 $target 통과율 ${(pass * 100).toStringAsFixed(0)}%');
  }
}
