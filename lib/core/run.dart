import 'lang.dart';
import 'dart:math';

import 'board.dart';
import 'relics.dart';
import 'rival_ai.dart';
import 'scoring.dart';
import 'seeded.dart';
import 'stages.dart';
import 'stones.dart';

export 'stages.dart';

/// 기본 리롤 수 (스테이지마다 다를 수 있음).
const int rerollsPerStage = 3;

/// 시한폭탄돌이 터지기까지 내 턴 수.
const int timeBombTurns = 4;

/// 급수 표시: 18급 → 1급.
String rankLabel(int rank) => L('{0}급', 'Rank {0}', [rank]);

int targetFor(StageDef s, int rank) =>
    (s.baseTarget * (1 + 0.15 * (18 - rank))).round() * s.pointScale;

/// 별 k개(1~3)를 받는 점수: 목표 / 1.5배 / 2배.
int starNeed(int target, int k) => switch (k) {
      1 => target,
      2 => (target * 1.5).round(),
      _ => target * 2,
    };

/// 점수로 받는 별 개수 (0~3).
int starsFor(int total, int target) =>
    [1, 2, 3].where((k) => total >= starNeed(target, k)).length;

class PlaceOutcome {
  PlaceOutcome(
      {required this.cell,
      required this.turnDone,
      this.bombRemoved,
      this.effectCells = const [],
      this.exploded = const []});

  /// 실제로 돌이 놓인 칸 (중력 판에서는 누른 칸과 다를 수 있음).
  final int cell;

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
  late int rerollsLeft = def.rerolls;
  int turn = 1;

  /// 쌍돌처럼 연속으로 둘 때 남은 개수 (0이면 상점에서 고를 수 있음).
  int pending = 0;
  StoneKind? placing;

  /// 이번 턴에 쓴 리롤 수 (공정한 난수의 갈래).
  int turnRerolls = 0;

  /// 폭탄으로 비운 자리. 바로 다음 라이벌 차례에는 라이벌이 못 둔다.
  Set<int> guarded = {};

  int? lastPlaced;
  int? lastBombed;
  List<int> lastRival = [];

  /// 이번 판에 둔 눈덩이돌 수.
  int snowballs = 0;

  /// 상점 칸마다 잠근 채 기다린 턴 수 (인내돌).
  late List<int> shopAge = List.filled(def.shopSize, 0);

  /// 이끼로 막 잠긴 칸 (연출용).
  List<int> lastMoss = [];

  /// 방금 판에서 일어난 일 (알림용).
  StageRule? event;

  /// 라이벌이 쉬는 수 (휴전).
  int truce = 0;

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
      {required this.rank,
      required this.pool,
      this.relicPool = Relic.values,
      this.stageIndex = 0,
      int? seed,
      this.fair = false})
      : assert(!fair || seed != null),
        _seed = seed ?? 0,
        rng = Random(seed);

  /// 모두가 같은 상점·유물 후보·라이벌을 만나는 판 (오늘의 판).
  /// 무엇을 골랐든 'n번째 턴, 리롤 k번' 이 같으면 같은 결과가 나온다.
  final bool fair;
  final int _seed;

  Random _rngFor(int salt, [int a = 0, int b = 0]) =>
      fair ? SeededRandom(mixSeed([_seed, salt, a, b])) : rng;

  /// 이 턴에 라이벌이 쓸 난수 (공정한 판이 아니면 null).
  Random? rivalRng(StageState s, int nth) =>
      fair ? _rngFor(6, s.turn, nth) : null;

  final int rank;
  final List<StoneKind> pool;

  /// 이 판에 나올 수 있는 유물 (순서가 공정한 판의 후보 순서를 정한다).
  final List<Relic> relicPool;
  final Random rng;
  final Set<Relic> relics = {};
  int stageIndex;

  StageDef get stageDef => stageDefs[stageIndex];
  bool get isLastStage => stageIndex == stageDefs.length - 1;

  /// 깨면 급수가 오르는 판 (여섯 번째 지역의 보스와 마지막 보스).
  bool get ranksUp => stageDef.number == 30 || isLastStage;

  /// 상점 등급 확률.
  /// 고급 상점: 1등급을 모두 2·3등급으로. 행운의 주머니: 1·2등급 10%p를 3·4등급으로.
  List<int> get odds {
    final o = tierOddsFor(stageDef.number);
    if (relics.contains(Relic.luxury)) {
      final shift = o[0];
      o[0] = 0;
      o[1] += shift ~/ 2;
      o[2] += shift - shift ~/ 2;
    }
    if (relics.contains(Relic.lucky)) {
      final int a = min(10, o[0]), shift = a + min<int>(10 - a, o[1]);
      o[0] -= a;
      o[1] -= shift - a;
      o[2] += shift ~/ 2;
      o[3] += shift - shift ~/ 2;
    }
    return o;
  }

  StoneKind drawStone({int minTier = 1, Random? from}) {
    final rng = from ?? this.rng;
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

  List<StoneKind> drawShop({int minTier = 1, Random? from}) => [
        for (var i = 0; i < stageDef.shopSize; i++)
          drawStone(minTier: minTier, from: from)
      ];

  StageState startStage() {
    final b = stageDef.build()
      ..wrapX = stageDef.has(StageRule.wrap)
      ..wrapY = stageDef.has(StageRule.wrapY)
      ..icy = stageDef.has(StageRule.melt)
      ..rivalScale = stageDef.rivalScale
      ..pointScale = stageDef.pointScale;
    return StageState(
      def: stageDef,
      board: b,
      target: targetFor(stageDef, rank),
      shop: drawShop(from: _rngFor(1, 1)),
    );
  }

  /// 라이벌(과 바리케이드)이 둘 수 있는 빈칸. 중력 판은 바닥에 닿은 칸만.
  List<int> rivalCandidates(StageState s) {
    final b = s.board;
    final all = s.def.has(StageRule.gravity)
        ? [
            for (final i in b.empties)
              if (b.resting(i)) i
          ]
        : b.empties;
    final free = [
      for (final i in all)
        if (!s.guarded.contains(i) && !b.reserved.contains(i)) i
    ];
    return free.isEmpty ? all : free;
  }

  void _settle(StageState s) {
    if (s.def.has(StageRule.gravity)) s.board.settle();
  }

  /// 중력 판에서 이 칸을 누르면 실제로 놓이는 칸.
  int targetCell(StageState s, int cell) =>
      s.def.has(StageRule.gravity) && s.board.cells[cell] == Cell.empty
          ? s.board.dropTarget(cell)
          : cell;

  /// 금수: 내 돌을 두면 3목 이상 줄이 두 방향 이상 생기는 칸.
  bool _makesDouble(Board b, int cell) {
    final x = b.xOf(cell), y = b.yOf(cell);
    var lines = 0;
    for (final (dx, dy) in Scorer.dirs) {
      var n = 1;
      for (final sgn in const [1, -1]) {
        var cx = x + dx * sgn, cy = y + dy * sgn;
        while (b.at(cx, cy) == Cell.mine && n < b.maxRun) {
          n++;
          cx += dx * sgn;
          cy += dy * sgn;
        }
      }
      if (n >= 3) lines++;
    }
    return lines >= 2;
  }

  /// 금수로 막힌 칸인지. 둘 곳이 전부 금수면 풀어 준다.
  bool isForbidden(StageState s, int cell) {
    if (!s.def.has(StageRule.renju)) return false;
    final b = s.board;
    if (!_makesDouble(b, cell)) return false;
    for (final i in b.empties) {
      final t = targetCell(s, i);
      if (!_makesDouble(b, t)) return true;
    }
    return false;
  }

  /// 내 턴과 라이벌 턴이 끝난 뒤. 이끼가 번질 차례면 번진 칸을 돌려준다.
  List<int> endTurn(StageState s) {
    s.lastMoss = [];
    s.guarded = {};
    s.turnRerolls = 0;
    s.event = null;
    final b = s.board;
    if (b.isFull) return const [];
    final event = _boardEvent(s);
    if (event.isNotEmpty) return event;
    if (!s.def.has(StageRule.moss) || s.turn % s.def.mossEvery != 0) {
      return const [];
    }
    if (b.empties.length <= 2) return const [];
    final locks = [
      for (var i = 0; i < b.cells.length; i++)
        if (b.cells[i] == Cell.lock) i
    ];
    final cands = <int>{};
    for (final l in locks) {
      final x = b.xOf(l), y = b.yOf(l);
      for (final (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
        if (b.at(nx, ny) == Cell.empty) cands.add(b.indexAt(nx, ny));
      }
    }
    final list = cands.isEmpty ? b.empties : cands.toList();
    final t = list[_rngFor(4, s.turn).nextInt(list.length)];
    b.cells[t] = Cell.lock;
    s.lastMoss = [t];
    s.event = StageRule.moss;
    return [t];
  }

  /// 물살·녹는 얼음·습격. 바뀐 칸을 돌려준다.
  List<int> _boardEvent(StageState s) {
    final b = s.board, d = s.def;
    bool due(StageRule r) => d.has(r) && s.turn % d.eventEvery == 0;
    var out = <int>[];
    if (due(StageRule.tide)) {
      final to = b.tide();
      s.lastPlaced = null;
      s.lastBombed = null;
      s.lastRival = [];
      for (var k = 0; k < s.rivalHistory.length; k++) {
        s.rivalHistory[k] = to[s.rivalHistory[k]] ?? s.rivalHistory[k];
      }
      s.event = StageRule.tide;
      out = to.values.toList();
    }
    if (due(StageRule.melt)) {
      final ice = [
        for (var i = 0; i < b.cells.length; i++)
          if (b.cells[i] == Cell.lock) i
      ];
      if (ice.isNotEmpty) {
        final t = ice[_rngFor(8, s.turn).nextInt(ice.length)];
        b.cells[t] = Cell.empty;
        _settle(s);
        s.lastMoss = [t];
        s.event = StageRule.melt;
        out = [...out, t];
      }
    }
    if (due(StageRule.raid)) {
      final plain = [
        for (var i = 0; i < b.cells.length; i++)
          if (b.cells[i] == Cell.mine &&
              (b.kinds[i] ?? StoneKind.basic) == StoneKind.basic)
            i
      ];
      if (plain.isNotEmpty) {
        final t = plain[_rngFor(9, s.turn).nextInt(plain.length)];
        b.loseToRival(t);
        s.lastMoss = [t];
        s.event = StageRule.raid;
        out = [...out, t];
      }
    }
    return out;
  }

  /// 휴전 중이면 라이벌의 한 수를 쉬게 하고 true.
  bool restRival(StageState s) {
    if (s.truce <= 0) return false;
    s.truce--;
    return true;
  }

  /// 내가 가장 두고 싶은 빈칸부터 [n]곳을 황금 칸으로.
  List<int> _gild(Board b, int n) {
    final free = b.empties.where((i) => !b.gold.contains(i)).toList();
    final value = {
      for (final i in free) i: RivalAI.evaluate(b, i, Cell.mine, Cell.rival)
    };
    free.sort((a, c) {
      final v = value[c]!.compareTo(value[a]!);
      return v != 0 ? v : a.compareTo(c);
    });
    final got = free.take(n).toList();
    b.gold = {...b.gold, ...got};
    return got;
  }

  /// 고를 유물 3개. 해당 등급에서 먼저 뽑고, 모자라면 다른 등급으로 채운다.
  List<Relic> offerRelics(RelicGrade grade) {
    // 이미 가진 유물만 빼므로, 공정한 판에서는 순서 자체가 모두에게 같다.
    final left = seededShuffle(relicPool, _rngFor(3, relics.length))
        .where((r) => !relics.contains(r))
        .toList();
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
        s.rerollsLeft += 4;
      case Relic.ambush:
        final removed = <int>[];
        for (var k = 0; k < 3; k++) {
          final t = _longestRivalStone(b);
          if (t == null) break;
          b.removeRival(t);
          removed.add(t);
        }
        _settle(s);
        return removed;
      case Relic.firstStrike:
        final taken = <int>[];
        for (var k = 0; k < 2; k++) {
          final t = _longestRivalStone(b);
          if (t == null) break;
          b.takeAsMine(t, StoneKind.basic, s.turn);
          taken.add(t);
        }
        return taken;
      case Relic.barricade:
        for (var k = 0; k < 3; k++) {
          _reserve(b, b.empties);
        }
      case Relic.reinforce:
        _fillShop(s, drawShop(minTier: 3, from: _rngFor(7, s.turn)));
        s.rerollsLeft += 2;
      case Relic.fortune:
        _fillShop(s, [
          for (var k = 0; k < s.def.shopSize; k++)
            k.isEven ? StoneKind.dice : StoneKind.coin
        ]);
      case Relic.timeTravel:
        final undone = <int>[];
        while (undone.length < 3 && s.rivalHistory.isNotEmpty) {
          final t = s.rivalHistory.removeLast();
          if (b.cells[t] == Cell.rival) {
            b.removeRival(t);
            undone.add(t);
          }
        }
        _settle(s);
        return undone;
      case Relic.gilded:
        _gild(b, 2);
      case Relic.alchemy:
        _gild(b, 5);
      case Relic.truce:
        s.truce += 4;
      case Relic.allIn:
        s.rerollsLeft = 0;
        _fillShop(s, drawShop(minTier: 4, from: _rngFor(10, s.turn)));
      default:
        break;
    }
    return const [];
  }

  /// 상점을 채우고 잠근다. 잠겨 있으니 여러 턴에 걸쳐 다 쓸 수 있다.
  void _fillShop(StageState s, List<StoneKind> shop) {
    s.shop = shop;
    s.selected = 0;
    s.locked = true;
    s.shopAge = List.filled(s.def.shopSize, 0);
  }

  /// 후보 가운데 라이벌이 가장 노리는 칸을 내 전용으로.
  int? _reserve(Board b, Iterable<int> cands) {
    final t = _rivalWant(b, cands.where((i) => !b.reserved.contains(i)));
    if (t != null) b.reserved = {...b.reserved, t};
    return t;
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
    return any.isEmpty ? null : any[_rngFor(5, any.length).nextInt(any.length)];
  }

  void select(StageState s, int slot) {
    if (s.inMultiPlacement) return;
    s.selected = slot;
  }

  void toggleLock(StageState s) {
    s.locked = !s.locked;
    if (!s.locked) s.shopAge = List.filled(s.def.shopSize, 0);
  }

  bool reroll(StageState s) {
    if (s.rerollsLeft <= 0 || s.inMultiPlacement) return false;
    s.rerollsLeft--;
    s.turnRerolls++;
    s.shop = drawShop(from: _rngFor(1, s.turn, s.turnRerolls));
    s.selected = 0;
    s.shopAge = List.filled(s.def.shopSize, 0);
    return true;
  }

  /// 지금 고른 돌을 이 칸에 둘 수 있는지.
  /// 다리돌은 잠긴 칸, 유령돌은 라이벌 돌 위에도 둘 수 있다.
  bool canPlace(StageState s, int cell) {
    final c = s.board.cells[cell];
    if (c == Cell.empty) return !isForbidden(s, targetCell(s, cell));
    final k = s.kindToPlace;
    if (k == StoneKind.bridge) return c == Cell.lock;
    if (k == StoneKind.ghost) return c == Cell.rival;
    return false;
  }

  /// 미리보기: 칸 [cell](실제로 놓일 칸)에 [kind]를 뒀을 때의 판. s 는 바꾸지 않는다.
  /// 놓을 때 정해지는 값과 놓을 때 효과(폭탄·뒤집기·흡수)까지 반영한다.
  /// 확률로 정해지는 값(동전·주사위)은 정하지 않는다.
  Board previewPlace(StageState s, int cell, StoneKind kind) {
    final b = s.board.copy();
    final counterHit = kind == StoneKind.counter && _blocksRivalRow(b, cell);
    final chained = b.touchesTurn(cell, s.turn - 1);
    b.takeAsMine(cell, kind, s.turn);
    switch (kind) {
      case StoneKind.vanguard:
        if (s.turn <= 3) b.tags[cell] = 1;
      case StoneKind.snowball:
        b.tags[cell] = s.snowballs + 1;
      case StoneKind.patience:
        if (s.locked && s.shopAge[s.selected] >= 2) b.tags[cell] = 1;
      case StoneKind.lastCar:
        if (b.empties.length < 10) b.tags[cell] = 1;
      case StoneKind.counter:
        if (counterHit) b.tags[cell] = 1;
      case StoneKind.chain:
        if (chained) b.tags[cell] = 1;
      default:
        break;
    }
    _areaEffect(b, cell, kind);
    switch (kind) {
      case StoneKind.bomb:
        final t = _bombTarget(b, cell);
        if (t != null) b.removeRival(t);
      case StoneKind.flip:
        final x = b.xOf(cell), y = b.yOf(cell);
        for (final (nx, ny) in b.neighbors8(x, y)) {
          if (b.at(nx, ny) == Cell.rival) {
            b.takeAsMine(b.indexAt(nx, ny), StoneKind.basic, s.turn);
          }
        }
      case StoneKind.absorb:
        final t = _bombTarget(b, cell);
        if (t != null) b.takeAsMine(t, StoneKind.basic, s.turn);
      default:
        break;
    }
    return b;
  }

  /// 밀치기·세공·운석돌을 놓았을 때의 효과. (바뀐 칸, 라이벌 돌이 사라진 칸)
  (List<int>, List<int>) _areaEffect(Board b, int cell, StoneKind kind) {
    final x = b.xOf(cell), y = b.yOf(cell);
    switch (kind) {
      case StoneKind.push:
        final moved = <int>[];
        for (final (nx, ny) in b.neighbors8(x, y).toList()) {
          if (b.at(nx, ny) != Cell.rival) continue;
          final tx = nx * 2 - x, ty = ny * 2 - y;
          if (b.at(tx, ty) != Cell.empty) continue;
          b.clear(b.indexAt(nx, ny));
          b.cells[b.indexAt(tx, ty)] = Cell.rival;
          moved.add(b.indexAt(tx, ty));
        }
        return (moved, const []);
      case StoneKind.polish:
        // 줄을 길게 잇고 있는 일반 돌부터 2개.
        final near = {
          for (final (nx, ny) in b.neighbors8(x, y))
            if (b.at(nx, ny) == Cell.mine) b.indexAt(nx, ny)
        }
            .where((i) =>
                i != cell &&
                stoneDefs[b.kinds[i] ?? StoneKind.basic]!.tier == 1)
            .toList();
        final value = {
          for (final i in near)
            i: RivalAI.evaluate(b, i, Cell.mine, Cell.rival, def: 0)
        };
        near.sort((a, c) {
          final v = value[c]!.compareTo(value[a]!);
          return v != 0 ? v : a.compareTo(c);
        });
        final got = near.take(2).toList();
        for (final i in got) {
          b.kinds[i] = StoneKind.mult;
          b.tags.remove(i);
        }
        return (got, const []);
      case StoneKind.meteor:
        final hit = [
          for (var c = 0; c < b.width; c++)
            if (b.at(c, y) == Cell.rival) b.index(c, y)
        ];
        hit.forEach(b.removeRival);
        return (hit, hit);
      default:
        return (const [], const []);
    }
  }

  /// 내 돌 두기. 둘 수 없는 칸이면 null.
  PlaceOutcome? place(StageState s, int cell) {
    final b = s.board;
    if (!canPlace(s, cell)) return null;
    cell = targetCell(s, cell);
    if (!s.inMultiPlacement) {
      s.placing = s.selectedKind;
      s.pending = stoneDefs[s.placing]!.placements;
    }
    final picked = s.placing!;
    final kind = picked;
    final counterHit = kind == StoneKind.counter && _blocksRivalRow(b, cell);
    final chained = b.touchesTurn(cell, s.turn - 1);
    if (b.cells[cell] == Cell.rival) b.captured++;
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
        if (s.locked && s.shopAge[s.selected] >= 2) b.tags[cell] = 1;
      case StoneKind.lastCar:
        if (b.empties.length < 10) b.tags[cell] = 1;
      case StoneKind.counter:
        if (counterHit) b.tags[cell] = 1;
      case StoneKind.chain:
        if (chained) b.tags[cell] = 1;
      case StoneKind.gift:
        s.rerollsLeft += 2;
      case StoneKind.coin:
        b.tags[cell] = _rngFor(2, s.turn).nextBool() ? 1 : 0;
      case StoneKind.dice:
        b.tags[cell] = _rngFor(2, s.turn).nextInt(6) + 1;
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
          b.removeRival(removed);
          s.lastBombed = removed;
          effects.add(removed);
        }
      case StoneKind.barrier:
        final x = b.xOf(cell), y = b.yOf(cell);
        final around = [
          for (final (nx, ny) in b.neighbors8(x, y))
            if (b.at(nx, ny) == Cell.empty) b.indexAt(nx, ny)
        ];
        for (var k = 0; k < 2; k++) {
          final t = _reserve(b, around);
          if (t != null) effects.add(t);
        }
      case StoneKind.flip:
        final x = b.xOf(cell), y = b.yOf(cell);
        for (final (nx, ny) in b.neighbors8(x, y)) {
          if (b.at(nx, ny) == Cell.rival) {
            final i = b.indexAt(nx, ny);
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

    final (changed, gone) = _areaEffect(b, cell, kind);
    effects.addAll(changed);
    if (removed != null || changed.isNotEmpty) {
      _settle(s);
      s.guarded = {
        for (final i in [if (removed != null) removed, ...gone])
          _guardCell(s, i)
      };
    }
    final done = s.pending <= 0 || b.isFull;
    var exploded = const <int>[];
    if (done) {
      s.pending = 0;
      s.placing = null;
      if (s.locked) {
        s.shopAge = [
          for (var k = 0; k < s.def.shopSize; k++)
            k == s.selected ? 0 : s.shopAge[k] + 1
        ];
        s.shop = List.of(s.shop)
          ..[s.selected] = drawStone(from: _rngFor(1, s.turn + 1));
      } else {
        s.shopAge = List.filled(s.def.shopSize, 0);
        s.shop = drawShop(from: _rngFor(1, s.turn + 1));
      }
      s.selected = 0;
      exploded = _tickTimeBombs(s);
      if (exploded.isNotEmpty) _settle(s);
    }
    return PlaceOutcome(
        cell: cell,
        turnDone: done,
        bombRemoved: removed,
        effectCells: effects,
        exploded: exploded);
  }

  /// 폭탄이 지켜 줄 칸. 중력 판에서는 돌이 내려오므로 그 열에서 새로 둘 수 있게 된 칸.
  int _guardCell(StageState s, int removed) {
    final b = s.board;
    if (!s.def.has(StageRule.gravity)) return removed;
    final x = b.xOf(removed);
    for (var y = b.yOf(removed); y >= 0; y--) {
      final i = b.index(x, y);
      if (b.resting(i)) return i;
    }
    return removed;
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
          final j = b.indexAt(nx, ny);
          c == Cell.rival ? b.removeRival(j) : b.clear(j);
          out.add(j);
        }
      }
      b.kinds[i] = StoneKind.basic;
      b.tags.remove(i);
    }
    return out;
  }

  /// 이 칸이 라이벌 3목 이상의 바로 끝인지 (반격돌).
  bool _blocksRivalRow(Board b, int cell) {
    final x = b.xOf(cell), y = b.yOf(cell);
    for (final (dx, dy) in Scorer.dirs) {
      for (final sgn in const [1, -1]) {
        var n = 0;
        var cx = x + dx * sgn, cy = y + dy * sgn;
        while (b.at(cx, cy) == Cell.rival && n < b.maxRun) {
          n++;
          cx += dx * sgn;
          cy += dy * sgn;
        }
        if (n >= 3) return true;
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
          while (b.at(cx, cy) == Cell.rival && len < b.maxRun * 8) {
            len++;
            cx += dx * sgn;
            cy += dy * sgn;
          }
        }
      }
      if (len > bestLen) {
        bestLen = len;
        best = b.indexAt(nx, ny);
      }
    }
    return best;
  }

  /// 라이벌 한 수. 둘 곳이 없으면 null.
  /// 한 턴에 여러 개 두는 스테이지에서 두 번째부터(extra)는 약하게 둔다.
  int? rivalMove(StageState s, RivalAI ai, {bool extra = false}) {
    final cands = rivalCandidates(s);
    final last = s.lastPlaced;
    // 따라쟁이: 첫 수는 내가 둔 곳의 정반대 칸.
    final copy = s.def.has(StageRule.copycat) && !extra && last != null
        ? s.board.opposite(last)
        : -1;
    final m = cands.contains(copy)
        ? copy
        : ai.chooseMove(
            s.board, extra ? RivalStrength.weak : s.def.strength, cands);
    if (m == null) return null;
    s.board.cells[m] = Cell.rival;
    s.rivalHistory.add(m);
    return m;
  }
}
