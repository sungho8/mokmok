// 돌·유물 하나하나의 가치를 잰다.
// 같은 판(같은 시드)을 '이 돌을 네 번 쓴 경우'와 '그 자리에 기본돌을 둔 경우'로
// 나란히 두고 마지막 점수 차이를 본다. 유물은 '하나 받은 경우'와 '안 받은 경우'.
// 봇은 특수 돌을 효과가 나는 칸에 두려고 한다 (사람처럼 힌트를 따라감).
// 실행: dart run tool/balance.dart [stone|relic] [판수] [조각] [조각 수]
import 'dart:math';

import 'package:mokmok/core/board.dart';
import 'package:mokmok/core/hints.dart';
import 'package:mokmok/core/relics.dart';
import 'package:mokmok/core/rival_ai.dart';
import 'package:mokmok/core/run.dart';
import 'package:mokmok/core/scoring.dart';
import 'package:mokmok/core/stones.dart';

/// 재는 판: 라이벌 1·2·3명, 잠긴 칸·중력·이끼·황금 칸을 골고루.
const stages = [2, 3, 7, 8, 14, 16, 19, 22, 26, 35];

/// 쓰는 때가 특별해서 비교할 판도 똑같이 맞춰 두는 돌.
const special = {StoneKind.patience, StoneKind.lastCar, StoneKind.lastStand};

/// 시험할 돌을 쓰는 턴, 유물을 받는 턴.
const stoneTurns = {3, 7, 11, 15};

int _total(RunState run, StageState s, Board b) =>
    Scorer.score(b, run.relics, target: s.target, rerollsLeft: s.rerollsLeft)
        .total;

int? _cell(RunState run, StageState s, StoneKind kind, Random rng) {
  final b = s.board;
  final v = <int, double>{};
  for (var i = 0; i < b.cells.length; i++) {
    if (!run.canPlace(s, i)) continue;
    final t = run.targetCell(s, i);
    v[i] = RivalAI.evaluate(b, t, Cell.mine, Cell.rival, att: 1, def: 0.8) +
        rng.nextDouble() * 20;
  }
  if (v.isEmpty) return null;
  final order = v.keys.toList()..sort((a, c) => v[c]!.compareTo(v[a]!));
  if (kind == StoneKind.basic || stoneDefs[kind]!.placements > 1) {
    return order.first;
  }
  // 효과가 나는 칸을 앞에: 줄 가치 상위 칸 + 자리 조건이 맞는 칸.
  final scale = s.def.pointScale;
  double? best;
  int? pick;
  final spots = order
      .where((i) =>
          b.cells[i] == Cell.empty &&
          spotCondition(b, run.targetCell(s, i), kind) != null)
      .take(6)
      .toSet();
  for (final i in {...order.take(6), ...spots}) {
    final t = run.targetCell(s, i);
    final gain = (_total(run, s, run.previewPlace(s, t, kind)) -
            _total(run, s, run.previewPlace(s, t, StoneKind.basic))) /
        scale;
    final x = v[i]! + 25 * gain + (spots.contains(i) ? 120 : 0);
    if (best == null || x > best) {
      best = x;
      pick = i;
    }
  }
  return pick;
}

/// 한 판. [stone]은 시험할 턴에 쓰는 돌, [relic]은 시험할 때 받는 유물(null이면 안 받음).
int play(int stage, int seed,
    {StoneKind? stone,
    StoneKind? when,
    Relic? relic,
    bool testRelic = false,
    int slot = 1}) {
  final run = RunState(
      rank: 18, pool: [...starterPool, ...unlockOrder], seed: seed, fair: true)
    ..stageIndex = stage - 1;
  final s = run.startStage();
  final rng = Random(seed + 7);
  var used = 0;
  var lockedAt = 0;
  while (!s.board.isFull) {
    // 유물이 잠가 준 상점은 세 턴 동안 다 쓰고 푼다.
    if (s.locked && lockedAt == 0) lockedAt = s.turn;
    if (s.locked && s.turn >= lockedAt + 3) {
      run.toggleLock(s);
      lockedAt = 0;
    }
    // 봇이 못 하는 행동은 조건을 맞춰 준다: 잠그고 기다리기, 리롤 다 쓰기, 막판까지 아끼기.
    final late = when == StoneKind.lastCar;
    final due = late
        ? s.board.empties.length <= 10 && used < 3
        : stoneTurns.contains(s.turn);
    if (when == StoneKind.lastStand) s.rerollsLeft = 0;
    if (stone != null && due) {
      used++;
      s.shop[0] = stone;
      s.selected = 0;
      s.locked = when == StoneKind.patience;
      if (s.locked) s.shopAge[0] = 3;
    } else {
      // 좋은 돌을 고르되 늘 최고만 고르지는 않는다.
      final order = [for (var k = 0; k < s.shop.length; k++) k]..sort((a, c) =>
          stoneDefs[s.shop[c]]!.tier.compareTo(stoneDefs[s.shop[a]]!.tier));
      s.selected = order.first;
    }
    var done = false;
    while (!done && !s.board.isFull) {
      final c = _cell(run, s, s.kindToPlace, rng);
      if (c == null) {
        s.shop[s.selected] = StoneKind.basic;
        continue;
      }
      done = run.place(s, c)!.turnDone;
    }
    for (var k = 0; k < s.def.rivalPerTurn; k++) {
      if (run.restRival(s)) continue;
      final r = RivalAI(run.rivalRng(s, k)!);
      if (run.rivalMove(s, r, extra: k > 0) == null) break;
    }
    run.endTurn(s);
    final grade = relicGradeAfterTurn(s.turn);
    final nth = s.turn ~/ 5;
    s.turn++;
    if (grade != null && !s.board.isFull) {
      if (testRelic && nth == slot) {
        if (relic != null) run.takeRelic(s, relic);
        continue;
      }
      final offer = run
          .offerRelics(grade)
          .where((r) => r != relic && !(testRelic && relicDefs[r]!.instant))
          .toList();
      if (offer.isEmpty) continue;
      run.takeRelic(s, offer.first);
    }
  }
  return _total(run, s, s.board);
}

void main(List<String> args) {
  final what = args.isEmpty ? 'stone' : args[0];
  final games = args.length > 1 ? int.parse(args[1]) : 60;
  final part = args.length > 2 ? int.parse(args[2]) : 0;
  final parts = args.length > 3 ? int.parse(args[3]) : 1;
  final base = <(int, int, int), int>{};
  final med = <int, double>{};

  void row(String tier, String name, List<double> d, List<double> wins) {
    final mean = exp(d.reduce((a, b) => a + b) / d.length) - 1;
    final up = wins.reduce((a, b) => a + b) / wins.length;
    print('$tier\t$name\t${(mean * 100).round()}\t${(up * 100).round()}');
  }

  final relics = what == 'relic';
  final slots = relics ? const [1, 2, 3] : const [1];
  for (final st in stages) {
    final all = <int>[];
    for (final slot in slots) {
      for (var g = 0; g < games; g++) {
        final v = relics
            ? play(st, g * 13 + st, testRelic: true, slot: slot)
            : play(st, g * 13 + st, stone: StoneKind.basic);
        base[(st, slot, g)] = v;
        all.add(v);
      }
    }
    all.sort();
    med[st] = max(1, all[all.length ~/ 2]).toDouble();
  }
  void measure(String tier, String name, int Function(int, int, int) game,
      {int Function(int, int, int)? against}) {
    final d = <double>[], w = <double>[];
    for (final st in stages) {
      for (final slot in slots) {
        for (var g = 0; g < games; g++) {
          final a = game(st, slot, g),
              b = against?.call(st, slot, g) ?? base[(st, slot, g)]!;
          // 점수 비율의 기하평균. 바닥은 중앙값의 10% (0점·음수 판 때문).
          final low = med[st]! * 0.1;
          d.add(log(max(a.toDouble(), low) / max(b.toDouble(), low)));
          w.add(a > b ? 1 : (a == b ? 0.5 : 0));
        }
      }
    }
    row(tier, name, d, w);
  }

  if (relics) {
    for (var k = 0; k < Relic.values.length; k++) {
      if (k % parts != part) continue;
      final r = Relic.values[k];
      measure(
          relicDefs[r]!.grade.name,
          '${r.name}\t${relicDefs[r]!.name}',
          (st, slot, g) =>
              play(st, g * 13 + st, relic: r, testRelic: true, slot: slot));
    }
  } else {
    for (var k = 1; k < StoneKind.values.length; k++) {
      if (k % parts != part) continue;
      final s = StoneKind.values[k];
      measure('T${stoneDefs[s]!.tier}', '${s.name}\t${stoneDefs[s]!.name}',
          (st, slot, g) => play(st, g * 13 + st, stone: s, when: s),
          against: special.contains(s)
              ? (st, slot, g) =>
                  play(st, g * 13 + st, stone: StoneKind.basic, when: s)
              : null);
    }
  }
}
