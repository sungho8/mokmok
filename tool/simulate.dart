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

/// 봇은 등급이 높은 돌을 먼저 고른다 (같은 등급이면 상점 순서).
int _rank(StoneKind k) => -stoneDefs[k]!.tier;

int _bestCell(RunState run, StageState s, Random rng) {
  final b = s.board;
  int? best;
  var bestV = double.negativeInfinity;
  final cands = [
    for (var i = 0; i < b.cells.length; i++)
      if (run.canPlace(s, i)) i
  ];
  for (final i in cands) {
    final v = RivalAI.evaluate(b, i, Cell.mine, Cell.rival, att: 1, def: 0.8) +
        rng.nextDouble() * 20;
    if (v > bestV) {
      bestV = v;
      best = i;
    }
  }
  return best!;
}

Relic _pickRelic(
    RunState run, StageState s, List<Relic> offer, Random rng, bool random) {
  if (random) return offer[rng.nextInt(offer.length)];
  Relic? best;
  var bestV = double.negativeInfinity;
  for (final r in offer) {
    final b = s.board.copy();
    var rerolls = s.rerollsLeft;
    if (relicDefs[r]!.instant) {
      // 즉시 유물은 복사한 판에 발동해 보고 예상 점수로 비교한다.
      final probe = RunState(rank: run.rank, pool: run.pool, seed: 1)
        ..stageIndex = run.stageIndex;
      final ps = StageState(def: s.def, board: b, target: 0, shop: s.shop)
        ..turn = s.turn
        ..rivalHistory.addAll(s.rivalHistory);
      probe.takeRelic(ps, r);
      rerolls = ps.rerollsLeft;
    }
    final v = Scorer.score(b, {...run.relics, r},
                target: s.target, rerollsLeft: rerolls)
            .total +
        rng.nextDouble();
    if (v > bestV) {
      bestV = v;
      best = r;
    }
  }
  return best!;
}

/// 스테이지별로 바라는 봇 통과율. 1스테이지 90% → 30스테이지 45%로 서서히 내려가고
/// 31스테이지부터는 새 규칙을 익히게 50%로 조금 풀었다가 50스테이지 38%까지.
/// 보스(5의 배수)는 8%p 더 낮다.
double keepRate(int n) {
  final base =
      n <= 30 ? 0.90 - (n - 1) * (0.45 / 29) : 0.50 - (n - 31) * (0.12 / 19);
  return n % 5 == 0 ? base - 0.08 : base;
}

void main(List<String> args) {
  final games = args.isEmpty ? 200 : int.parse(args.first);
  final random = args.contains('random');
  // full 을 붙이면 모든 돌이 해금된 상태로 돌린다.
  // 숫자 두 개를 더 주면 그 범위 스테이지만 (예: 200 4 10).
  final nums = args.map(int.tryParse).whereType<int>().toList();
  final from = nums.length > 1 ? nums[1] - 1 : 0;
  final to = nums.length > 2 ? nums[2] : stageDefs.length;
  for (var si = from; si < to; si++) {
    // 스테이지 N에 온 사람은 적어도 N−1판을 끝냈으니 4×(N−1)종이 해금돼 있다.
    final pool = args.contains('full')
        ? [...starterPool, ...unlockOrder]
        : [...starterPool, ...unlockOrder.take(unlocksPerGame * si)];
    final totals = <int>[];
    final turns = <int>[];
    var picks = 0;
    for (var g = 0; g < games; g++) {
      final run = RunState(rank: 18, pool: pool, seed: g * 31 + si);
      run.stageIndex = si;
      final ai = RivalAI(Random(g));
      final rng = Random(g + 999);
      final s = run.startStage();
      var lockedAt = 0;
      while (!s.board.isFull) {
        // 유물이 잠가 준 상점은 세 턴 동안 다 쓰고 푼다.
        if (s.locked && lockedAt == 0) lockedAt = s.turn;
        if (s.locked && s.turn >= lockedAt + 3) {
          run.toggleLock(s);
          lockedAt = 0;
        }
        final order = List.of(s.shop)
          ..sort((a, c) => _rank(a).compareTo(_rank(c)));
        s.selected = s.shop.indexOf(order.first);
        // 둘 곳이 없는 돌(다리·유령)이면 기본 순서로 다른 돌을 고른다.
        if (!List.generate(s.board.cells.length, (i) => i)
            .any((i) => run.canPlace(s, i))) {
          s.selected = s.shop
              .indexWhere((k) => k != StoneKind.bridge && k != StoneKind.ghost);
          if (s.selected < 0) {
            s.shop = [StoneKind.basic, ...s.shop.skip(1)];
            s.selected = 0;
          }
        }
        var done = false;
        while (!done && !s.board.isFull) {
          done = run.place(s, _bestCell(run, s, rng))!.turnDone;
        }
        for (var k = 0; k < s.def.rivalPerTurn; k++) {
          if (run.restRival(s)) continue;
          if (run.rivalMove(s, ai, extra: k > 0) == null) break;
        }
        run.endTurn(s);
        final grade = relicGradeAfterTurn(s.turn);
        s.turn++;
        if (grade != null && !s.board.isFull) {
          final offer = run.offerRelics(grade);
          run.takeRelic(s, _pickRelic(run, s, offer, rng, random));
          picks++;
        }
      }
      totals.add(Scorer.score(s.board, run.relics,
              target: s.target, rerollsLeft: s.rerollsLeft)
          .total);
      turns.add(s.turn - 1);
    }
    totals.sort();
    int q(double p) => totals[((totals.length - 1) * p).round()];
    final target = targetFor(stageDefs[si], 18);
    final pass = totals.where((t) => t >= target).length / totals.length;
    final keep = keepRate(si + 1);
    final suggested = (q(1 - keep) / 10).round() * 10;
    print(
        '스테이지 ${si + 1}: 평균 턴 ${(turns.reduce((a, b) => a + b) / turns.length).toStringAsFixed(1)}'
        ' · 점수 p25/p50/p75 = ${q(.25)}/${q(.5)}/${q(.75)}'
        ' · 유물 ${(picks / games).toStringAsFixed(1)}개'
        ' · 목표 $target 통과율 ${(pass * 100).toStringAsFixed(0)}%'
        ' · 통과율 ${(keep * 100).round()}% 목표 ≈ $suggested');
  }
}
