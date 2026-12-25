import 'dart:math';

import 'board.dart';
import 'relics.dart';
import 'scoring.dart';
import 'stones.dart';

/// 유물 하나가 이번 수의 점수를 키운 순간.
class FxStep {
  const FxStep(this.relic, this.text, this.total);
  final Relic relic;

  /// 유물이 준 값 ('+4', '×3').
  final String text;

  /// 이 유물까지 반영한 가장 큰 줄의 점수. null = 줄이 아니라 합계에 붙는 보너스.
  final int? total;
}

/// 방금 둔 수(또는 고른 유물)가 판에서 만든 일. 연출은 이 값만 보고 그린다.
/// 시간은 모두 돌을 둔 순간부터의 ms.
class MoveFx {
  MoveFx._({
    required this.id,
    required this.cell,
    required this.gain,
    required this.lines,
    required this.steps,
    required this.stones,
    required this.struck,
    required this.flipped,
    required this.popped,
    required this.blocked,
    required this.setup,
  });

  final int id;

  /// 둔 칸. 유물을 고른 순간이면 null.
  final int? cell;

  /// 합계가 바뀐 만큼.
  final int gain;

  /// 새로 생기거나 점수가 오른 내 줄. 큰 줄부터.
  final List<LineResult> lines;
  final List<FxStep> steps;

  /// 이번 수로 효과 점수가 바뀐 특수 돌 (칸 → 바뀐 만큼). 많이 바뀐 셋까지.
  final Map<int, int> stones;

  /// 돌이 부서진 칸 → 부서진 돌이 내 돌이었는지.
  final Map<int, bool> struck;

  /// 라이벌 돌이 내 돌로 바뀐 칸.
  final Set<int> flipped;

  /// 전용 칸·황금 칸·세공·밀치기로 상태가 바뀐 칸.
  final Set<int> popped;

  /// 이 수가 막은 라이벌 줄 (둔 칸 포함, 없으면 빈 목록).
  final List<int> blocked;

  /// 다음에 두면 이 돌이 든 줄이 완성되는 빈칸.
  final List<int> setup;

  static const impact = 180;
  static const numberAt = 480;

  bool get _stoneStep => lines.isNotEmpty && stones.isNotEmpty;
  int get stoneAt => _stoneStep ? numberAt + 150 : numberAt;
  int get _gap => steps.length <= 1 ? 270 : min(270, 480 ~/ steps.length);

  /// k번째 유물이 점수에 꽂히는 순간.
  int stepAt(int k) => stoneAt + _gap * (k + 1);

  /// 점수가 합계로 날아가 닿는 순간.
  int get arriveAt => endAt - 60;

  /// 라이벌 차례로 넘어가도 되는 순간.
  int get endAt {
    if (lines.isNotEmpty || steps.isNotEmpty) {
      return (steps.isEmpty ? stoneAt : stepAt(steps.length - 1)) + 370;
    }
    if (struck.isNotEmpty || flipped.isNotEmpty) return 850;
    if (blocked.isNotEmpty) return 650;
    if (gain != 0 || popped.isNotEmpty) return 550;
    return 350;
  }

  /// 유물 전 → 돌 효과 전의 첫 숫자.
  int get baseTotal => lines.isEmpty ? 0 : lines.first.base * lines.first.scale;

  /// 돌 효과까지 반영한 숫자.
  late final int stoneTotal = lines.isEmpty ? 0 : _split(lines.first).$1;

  static MoveFx of({
    required int id,
    required int? cell,
    required Board before,
    required Board after,
    required RoundResult was,
    required RoundResult now,
    required Map<int, int> gainsBefore,
    required Map<int, int> gainsAfter,
    Iterable<int> touched = const [],
    StoneKind kind = StoneKind.basic,
    bool gravity = false,
  }) {
    final old = {for (final l in was.mine) l.line.cells.join(','): l.total};
    final lines = [
      for (final l in now.mine)
        if (l.total > (old[l.line.cells.join(',')] ?? 0)) l
    ]..sort((a, b) => b.total.compareTo(a.total));

    final struck = <int, bool>{}, flipped = <int>{}, popped = <int>{};
    for (final i in touched) {
      if (i == cell) continue;
      final wasRival = before.cells[i] == Cell.rival;
      final taken = kind == StoneKind.flip ||
          kind == StoneKind.absorb ||
          cell == null && after.cells[i] == Cell.mine;
      if (wasRival && taken) {
        flipped.add(i);
      } else if (wasRival ||
          before.cells[i] == Cell.mine && after.cells[i] != Cell.mine) {
        struck[i] = !wasRival;
      } else {
        popped.add(i);
      }
    }
    if (cell != null && before.cells[cell] == Cell.rival) struck[cell] = false;
    popped.addAll({
      ...after.reserved.difference(before.reserved),
      ...after.gold.difference(before.gold),
    });

    final changed = [
      for (final e in gainsAfter.entries)
        if (e.value - (gainsBefore[e.key] ?? 0) != 0)
          MapEntry(e.key, e.value - (gainsBefore[e.key] ?? 0))
    ]..sort((a, b) => b.value.abs().compareTo(a.value.abs()));

    final steps = <FxStep>[
      if (cell != null && lines.isNotEmpty) ..._split(lines.first).$2,
      if (cell != null) ..._bonusSteps(was, now),
    ];
    final gain = now.total - was.total;
    final blocked = cell == null || flipped.isNotEmpty
        ? const <int>[]
        : _blocked(before, cell);
    final quiet = cell != null &&
        gain <= 0 &&
        lines.isEmpty &&
        blocked.isEmpty &&
        struck.isEmpty &&
        flipped.isEmpty;
    return MoveFx._(
      id: id,
      cell: cell,
      gain: gain,
      lines: lines,
      steps: steps,
      stones: Map.fromEntries(changed.take(3)),
      struck: struck,
      flipped: flipped,
      popped: popped,
      blocked: blocked,
      setup: quiet ? _setup(after, cell, gravity) : const [],
    );
  }

  /// 줄 점수를 (돌 효과까지의 점수, 유물마다 커지는 단계)로 나눈다.
  static (int, List<FxStep>) _split(LineResult l) {
    var add = 0, mult = 1;
    for (final p in l.parts.where((p) => p.relic == null)) {
      if (p.kind == PartKind.add) add += p.value;
      if (p.kind == PartKind.mult) mult *= p.value;
    }
    int now() => (l.base + add) * mult * l.scale;
    final first = now();
    final relics = l.parts.where((p) => p.relic != null).toList();
    final steps = <FxStep>[];
    for (final p in [
      ...relics.where((p) => p.kind != PartKind.mult),
      ...relics.where((p) => p.kind == PartKind.mult),
    ]) {
      if (p.kind == PartKind.add) add += p.value;
      if (p.kind == PartKind.mult) mult *= p.value;
      steps.add(FxStep(
          p.relic!,
          p.kind == PartKind.add ? '+${p.value * l.scale}' : '×${p.value}',
          now()));
    }
    return (first, steps);
  }

  /// 줄 밖에서 점수가 오른 유물. 정복은 돌마다 늘 붙어서 뺀다.
  static List<FxStep> _bonusSteps(RoundResult was, RoundResult now) {
    final old = {for (final b in was.bonuses) b.relic: b.value};
    return [
      for (final b in now.bonuses)
        if (b.relic != null &&
            b.relic != Relic.conquest &&
            b.value > (old[b.relic] ?? 0))
          FxStep(b.relic!, '+${b.value - (old[b.relic] ?? 0)}', null)
    ];
  }

  /// 라이벌이 [cell]에 뒀다면 생겼을 가장 긴 줄.
  static List<int> _blocked(Board before, int cell) {
    if (before.cells[cell] != Cell.empty) return const [];
    final b = before.copy()..cells[cell] = Cell.rival;
    var best = const <int>[];
    for (final l in Scorer.findLines(b, Cell.rival)) {
      if (l.cells.contains(cell) && l.length > best.length) best = l.cells;
    }
    return best;
  }

  static List<int> _setup(Board after, int cell, bool gravity) {
    final out = <int>[];
    for (var i = 0; i < after.cells.length; i++) {
      if (after.cells[i] != Cell.empty || gravity && !after.resting(i)) {
        continue;
      }
      // 판 끝에서 이어지는 자리는 선으로 그을 수 없어 뺀다.
      if ((after.xOf(i) - after.xOf(cell)).abs() > 2 ||
          (after.yOf(i) - after.yOf(cell)).abs() > 2) {
        continue;
      }
      final b = after.copy()..cells[i] = Cell.mine;
      if (Scorer.findLines(b, Cell.mine)
          .any((l) => l.cells.contains(i) && l.cells.contains(cell))) {
        out.add(i);
      }
    }
    return out.take(4).toList();
  }
}
