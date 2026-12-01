import 'dart:math';

import 'board.dart';
import 'relics.dart';
import 'rival_ai.dart';
import 'scoring.dart';
import 'stones.dart';

class StageDef {
  const StageDef({
    required this.number,
    required this.shapeLabel,
    required this.boardLabel,
    required this.build,
    required this.rivalPerTurn,
    required this.strength,
    required this.baseTarget,
    required this.obstacle,
  });

  final int number;
  final String shapeLabel;
  final String boardLabel;
  final Board Function() build;
  final int rivalPerTurn;
  final RivalStrength strength;

  /// 18급 기준 목표 점수. 급수가 오를수록 커진다.
  final int baseTarget;
  final String obstacle;

  String get strengthLabel => switch (strength) {
        RivalStrength.weak => '약함',
        RivalStrength.normal => '보통',
        RivalStrength.strong => '강함',
      };
}

/// 스테이지 = 독립된 한 판 (36 / 45 / 48칸, 한 판 약 17 / 22 / 24턴).
/// 스테이지를 깨면 다음 스테이지가 열린다. 유물은 판 안에서 5수마다 고른다.
/// 목표 점수는 tool/simulate.dart (유물 무작위 선택 봇)로 잡음.
final List<StageDef> stageDefs = [
  StageDef(
    number: 1,
    shapeLabel: '기본 판',
    boardLabel: '6×6 · 36칸',
    build: () => Board.square(6),
    rivalPerTurn: 1,
    strength: RivalStrength.weak,
    baseTarget: 130,
    obstacle: '없음',
  ),
  StageDef(
    number: 2,
    shapeLabel: '잠긴 칸',
    boardLabel: '7×7 · 잠긴 칸 4개',
    build: () => Board.square(7, locks: const [(1, 1), (5, 1), (1, 5), (5, 5)]),
    rivalPerTurn: 1,
    strength: RivalStrength.weak,
    baseTarget: 280,
    obstacle: '잠긴 칸 4개',
  ),
  StageDef(
    number: 3,
    shapeLabel: '십자 판',
    boardLabel: '8×8 · 모서리 없음 · 48칸',
    build: () => Board.cross(8, 2),
    rivalPerTurn: 1,
    strength: RivalStrength.normal,
    baseTarget: 620,
    obstacle: '없음',
  ),
];

/// 스테이지별 등급 확률 (T1, T2, T3, T4).
const Map<int, List<int>> tierOdds = {
  1: [72, 22, 6, 0],
  2: [55, 30, 12, 3],
  3: [42, 33, 18, 7],
};

const int rerollsPerStage = 3;
const int shopSize = 3;

/// 시한폭탄돌이 터지기까지 내 턴 수.
const int timeBombTurns = 4;

/// 급수 표시: 18급 → 1급.
String rankLabel(int rank) => '$rank급';

int targetFor(StageDef s, int rank) =>
    (s.baseTarget * (1 + 0.15 * (18 - rank))).round();

class PlaceOutcome {
  PlaceOutcome(
      {required this.turnDone,
      this.bombRemoved,
      this.effectCells = const [],
      this.exploded = const []});

  /// 고른 돌을 다 두어서 라이벌 차례로 넘어가는지.
  final bool turnDone;
  final int? bombRemoved;

  /// 놓을 때 효과로 바뀐 칸 (장벽·뒤집기·흡수·폭탄).
  final List<int> effectCells;

  /// 시한폭탄이 터져 비워진 칸.
  final List<int> exploded;

  bool get hasEffect =>
      bombRemoved != null || effectCells.isNotEmpty || exploded.isNotEmpty;
}

class StageState {
  StageState({
    required this.def,
    required this.board,
    required this.target,
    required this.shop,
  });

  final StageDef def;
  final Board board;
  final int target;
  List<StoneKind> shop;
  bool locked = false;
  int selected = 0;
  int rerollsLeft = rerollsPerStage;
  int turn = 1;

  /// 쌍돌처럼 연속으로 둘 때 남은 개수 (0이면 상점에서 고를 수 있음).
  int pending = 0;
  StoneKind? placing;

  int? lastPlaced;
  int? lastBombed;
  List<int> lastRival = [];

  /// 이번 판에 둔 눈덩이돌 수.
  int snowballs = 0;

  /// 상점 칸마다 잠근 채 기다린 턴 수 (인내돌).
  List<int> shopAge = List.filled(shopSize, 0);

  /// 라이벌이 둔 칸 (시간 여행).
  final List<int> rivalHistory = [];

  StoneKind get selectedKind => shop[selected];
  bool get inMultiPlacement => pending > 0;

  /// 지금 두려는 돌 (연속 두기 중이면 기본돌).
  StoneKind get kindToPlace =>
      inMultiPlacement ? StoneKind.basic : selectedKind;
}

/// 한 판(스테이지 하나)의 진행. 유물은 이 판 안에서만 유지된다.
class RunState {
  RunState(
      {required this.rank, required this.pool, this.stageIndex = 0, int? seed})
      : rng = Random(seed);

  final int rank;
  final List<StoneKind> pool;
  final Random rng;
  final Set<Relic> relics = {};
  int stageIndex;

  StageDef get stageDef => stageDefs[stageIndex];
  bool get isLastStage => stageIndex == stageDefs.length - 1;

  /// 상점 등급 확률.
  /// 고급 상점: 1등급 30%p를 2·3등급으로. 행운의 주머니: 1등급 10%p를 3·4등급으로.
  List<int> get odds {
    final o = List.of(tierOdds[stageDef.number]!);
    if (relics.contains(Relic.luxury)) {
      final shift = min(30, o[0]);
      o[0] -= shift;
      o[1] += shift ~/ 2;
      o[2] += shift - shift ~/ 2;
    }
    if (relics.contains(Relic.lucky)) {
      final shift = min(10, o[0]);
      o[0] -= shift;
      o[2] += shift ~/ 2;
      o[3] += shift - shift ~/ 2;
    }
    return o;
  }

  StoneKind drawStone({int minTier = 1}) {
    final odds = this.odds;
    var total = 0;
    for (var t = minTier; t <= 4; t++) {
      total += odds[t - 1];
    }
    var tier = minTier;
    if (total > 0) {
      var r = rng.nextInt(total);
      for (var t = minTier; t <= 4; t++) {
        r -= odds[t - 1];
        if (r < 0) {
          tier = t;
          break;
        }
      }
    }
    // 그 등급 돌이 아직 해금 안 됐으면 한 등급씩 내려간다.
    for (var t = tier; t >= 1; t--) {
      final cands = pool.where((k) => stoneDefs[k]!.tier == t).toList();
      if (cands.isNotEmpty) return cands[rng.nextInt(cands.length)];
    }
    return StoneKind.basic;
  }

  List<StoneKind> drawShop({int minTier = 1}) =>
      [for (var i = 0; i < shopSize; i++) drawStone(minTier: minTier)];

  StageState startStage() => StageState(
        def: stageDef,
        board: stageDef.build(),
        target: targetFor(stageDef, rank),
        shop: drawShop(),
      );

  /// 고를 유물 3개. 해당 등급에서 먼저 뽑고, 모자라면 다른 등급으로 채운다.
  List<Relic> offerRelics(RelicGrade grade) {
    final left = Relic.values.where((r) => !relics.contains(r)).toList()
      ..shuffle(rng);
    final same = left.where((r) => relicDefs[r]!.grade == grade);
    final other = left.where((r) => relicDefs[r]!.grade != grade);
    return [...same, ...other].take(3).toList();
  }

  /// 유물 획득. 즉시 발동 유물은 여기서 효과를 낸다.
  /// 효과로 바뀐 칸을 돌려준다.
  List<int> takeRelic(StageState s, Relic r) {
    relics.add(r);
    final b = s.board;
    switch (r) {
      case Relic.supply:
        s.rerollsLeft += 3;
      case Relic.ambush:
        final removed = <int>[];
        for (var k = 0; k < 2; k++) {
          final t = _longestRivalStone(b);
          if (t == null) break;
          b.clear(t);
          removed.add(t);
        }
        return removed;
      case Relic.firstStrike:
        final t = _longestRivalStone(b);
        if (t == null) return const [];
        b.takeAsMine(t, StoneKind.basic, s.turn);
        return [t];
      case Relic.barricade:
        final cells = <int>[];
        for (var k = 0; k < 2; k++) {
          final t = _rivalWant(b, b.empties);
          if (t == null || b.empties.length <= 1) break;
          b.cells[t] = Cell.lock;
          cells.add(t);
        }
        return cells;
      case Relic.reinforce:
        s.shop = drawShop(minTier: 2);
        s.selected = 0;
        s.shopAge = List.filled(shopSize, 0);
      case Relic.timeTravel:
        final undone = <int>[];
        while (undone.length < 3 && s.rivalHistory.isNotEmpty) {
          final t = s.rivalHistory.removeLast();
          if (b.cells[t] == Cell.rival) {
            b.clear(t);
            undone.add(t);
          }
        }
        return undone;
      default:
        break;
    }
    return const [];
  }

  /// 라이벌이 가장 두고 싶어하는 칸.
  int? _rivalWant(Board b, Iterable<int> cands) {
    int? best;
    var bestV = double.negativeInfinity;
    for (final i in cands) {
      final v = RivalAI.evaluate(b, i, Cell.rival, Cell.mine);
      if (v > bestV) {
        bestV = v;
        best = i;
      }
    }
    return best;
  }

  /// 가장 긴 라이벌 줄에 걸친 돌 (줄이 없으면 아무 라이벌 돌).
  int? _longestRivalStone(Board b) {
    int? best;
    var bestLen = 0;
    for (final l in Scorer.findLines(b, Cell.rival)) {
      if (l.length > bestLen) {
        bestLen = l.length;
        best = l.cells[l.length ~/ 2];
      }
    }
    if (best != null) return best;
    final any = [
      for (var i = 0; i < b.cells.length; i++)
        if (b.cells[i] == Cell.rival) i
    ];
    return any.isEmpty ? null : any[rng.nextInt(any.length)];
  }

  void select(StageState s, int slot) {
    if (s.inMultiPlacement) return;
    s.selected = slot;
  }

  void toggleLock(StageState s) {
    s.locked = !s.locked;
    if (!s.locked) s.shopAge = List.filled(shopSize, 0);
  }

  bool reroll(StageState s) {
    if (s.rerollsLeft <= 0 || s.inMultiPlacement) return false;
    s.rerollsLeft--;
    s.shop = drawShop();
    s.selected = 0;
    s.shopAge = List.filled(shopSize, 0);
    return true;
  }

  /// 지금 고른 돌을 이 칸에 둘 수 있는지.
  /// 다리돌은 잠긴 칸, 유령돌은 라이벌 돌 위에도 둘 수 있다.
  bool canPlace(StageState s, int cell) {
    final c = s.board.cells[cell];
    if (c == Cell.empty) return true;
    final k = s.kindToPlace;
    if (k == StoneKind.bridge) return c == Cell.lock;
    if (k == StoneKind.ghost) return c == Cell.rival;
    return false;
  }

  /// 내 돌 두기. 둘 수 없는 칸이면 null.
  PlaceOutcome? place(StageState s, int cell) {
    final b = s.board;
    if (!canPlace(s, cell)) return null;
    if (!s.inMultiPlacement) {
      s.placing = s.selectedKind;
      s.pending = stoneDefs[s.placing]!.placements;
    }
    final picked = s.placing!;
    final kind = (picked == StoneKind.twin || picked == StoneKind.triple)
        ? StoneKind.basic
        : picked;
    final counterHit = kind == StoneKind.counter && _blocksRivalFour(b, cell);
    b.cells[cell] = Cell.mine;
    b.kinds[cell] = kind;
    b.placedAt[cell] = s.turn;
    b.tags.remove(cell);
    s.lastPlaced = cell;
    s.lastBombed = null;
    s.pending--;

    // 놓을 때 정해지는 값
    switch (kind) {
      case StoneKind.vanguard:
        if (s.turn <= 3) b.tags[cell] = 1;
      case StoneKind.snowball:
        b.tags[cell] = ++s.snowballs;
      case StoneKind.patience:
        if (s.locked && s.shopAge[s.selected] >= 3) b.tags[cell] = 1;
      case StoneKind.lastCar:
        if (b.isFull) b.tags[cell] = 1;
      case StoneKind.counter:
        if (counterHit) b.tags[cell] = 1;
      case StoneKind.coin:
        b.tags[cell] = rng.nextBool() ? 1 : 0;
      case StoneKind.dice:
        b.tags[cell] = rng.nextInt(6) + 1;
      case StoneKind.timeBomb:
        b.tags[cell] = s.turn;
      default:
        break;
    }

    // 놓을 때 효과
    int? removed;
    final effects = <int>[];
    switch (kind) {
      case StoneKind.bomb:
        removed = _bombTarget(b, cell);
        if (removed != null) {
          b.clear(removed);
          s.lastBombed = removed;
          effects.add(removed);
        }
      case StoneKind.barrier:
        final x = b.xOf(cell), y = b.yOf(cell);
        final around = [
          for (final (nx, ny) in b.neighbors8(x, y))
            if (b.at(nx, ny) == Cell.empty) b.index(nx, ny)
        ];
        // 마지막 빈칸은 잠그지 않는다 (판이 끝나야 하므로 상관없지만 내 칸을 남김).
        final t = _rivalWant(b, around);
        if (t != null && b.empties.length > 1) {
          b.cells[t] = Cell.lock;
          effects.add(t);
        }
      case StoneKind.flip:
        final x = b.xOf(cell), y = b.yOf(cell);
        for (final (nx, ny) in b.neighbors8(x, y)) {
          if (b.at(nx, ny) == Cell.rival) {
            final i = b.index(nx, ny);
            b.takeAsMine(i, StoneKind.basic, s.turn);
            effects.add(i);
          }
        }
      case StoneKind.absorb:
        final t = _bombTarget(b, cell);
        if (t != null) {
          b.takeAsMine(t, StoneKind.basic, s.turn);
          effects.add(t);
        }
      default:
        break;
    }

    final done = s.pending <= 0 || b.isFull;
    var exploded = const <int>[];
    if (done) {
      s.pending = 0;
      s.placing = null;
      if (s.locked) {
        s.shopAge = [
          for (var k = 0; k < shopSize; k++)
            k == s.selected ? 0 : s.shopAge[k] + 1
        ];
        s.shop = List.of(s.shop)..[s.selected] = drawStone();
      } else {
        s.shopAge = List.filled(shopSize, 0);
        s.shop = drawShop();
      }
      s.selected = 0;
      exploded = _tickTimeBombs(s);
    }
    return PlaceOutcome(
        turnDone: done,
        bombRemoved: removed,
        effectCells: effects,
        exploded: exploded);
  }

  /// 내 턴이 끝날 때 4턴 지난 시한폭탄을 터뜨린다.
  /// 주변 8칸의 돌을 모두 비우고, 폭탄 자리는 기본돌로 남는다.
  List<int> _tickTimeBombs(StageState s) {
    final b = s.board;
    final out = <int>[];
    for (final i in b.cellsOf(StoneKind.timeBomb).toList()) {
      if (s.turn - (b.tags[i] ?? s.turn) < timeBombTurns) continue;
      final x = b.xOf(i), y = b.yOf(i);
      for (final (nx, ny) in b.neighbors8(x, y)) {
        final c = b.at(nx, ny);
        if (c == Cell.mine || c == Cell.rival) {
          final j = b.index(nx, ny);
          b.clear(j);
          out.add(j);
        }
      }
      b.kinds[i] = StoneKind.basic;
      b.tags.remove(i);
    }
    return out;
  }

  /// 이 칸이 라이벌 4목 이상의 바로 끝인지 (반격돌).
  bool _blocksRivalFour(Board b, int cell) {
    final x = b.xOf(cell), y = b.yOf(cell);
    for (final (dx, dy) in Scorer.dirs) {
      for (final sgn in const [1, -1]) {
        var n = 0;
        var cx = x + dx * sgn, cy = y + dy * sgn;
        while (b.at(cx, cy) == Cell.rival) {
          n++;
          cx += dx * sgn;
          cy += dy * sgn;
        }
        if (n >= 4) return true;
      }
    }
    return false;
  }

  /// 인접한 라이벌 돌 중 가장 긴 줄에 걸친 돌을 고른다.
  int? _bombTarget(Board b, int cell) {
    final x = b.xOf(cell), y = b.yOf(cell);
    int? best;
    var bestLen = -1;
    for (final (nx, ny) in b.neighbors8(x, y)) {
      if (b.at(nx, ny) != Cell.rival) continue;
      var len = 0;
      for (final (dx, dy) in Scorer.dirs) {
        for (final sgn in const [1, -1]) {
          var cx = nx + dx * sgn, cy = ny + dy * sgn;
          while (b.at(cx, cy) == Cell.rival) {
            len++;
            cx += dx * sgn;
            cy += dy * sgn;
          }
        }
      }
      if (len > bestLen) {
        bestLen = len;
        best = b.index(nx, ny);
      }
    }
    return best;
  }

  /// 라이벌 한 수. 둘 곳이 없으면 null.
  int? rivalMove(StageState s, RivalAI ai) {
    final m = ai.chooseMove(s.board, s.def.strength);
    if (m == null) return null;
    s.board.cells[m] = Cell.rival;
    s.rivalHistory.add(m);
    return m;
  }
}
