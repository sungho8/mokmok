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
    baseTarget: 100,
    obstacle: '없음',
  ),
  StageDef(
    number: 2,
    shapeLabel: '잠긴 칸',
    boardLabel: '7×7 · 잠긴 칸 4개',
    build: () => Board.square(7, locks: const [(1, 1), (5, 1), (1, 5), (5, 5)]),
    rivalPerTurn: 1,
    strength: RivalStrength.weak,
    baseTarget: 230,
    obstacle: '잠긴 칸 4개',
  ),
  StageDef(
    number: 3,
    shapeLabel: '십자 판',
    boardLabel: '8×8 · 모서리 없음 · 48칸',
    build: () => Board.cross(8, 2),
    rivalPerTurn: 1,
    strength: RivalStrength.normal,
    baseTarget: 460,
    obstacle: '없음',
  ),
];

/// 스테이지별 등급 확률 (T1, T2, T3).
const Map<int, List<int>> tierOdds = {
  1: [80, 20, 0],
  2: [60, 30, 10],
  3: [45, 35, 20],
};

const int rerollsPerStage = 3;
const int shopSize = 3;

/// 급수 표시: 18급 → 1급.
String rankLabel(int rank) => '$rank급';

int targetFor(StageDef s, int rank) =>
    (s.baseTarget * (1 + 0.15 * (18 - rank))).round();

class PlaceOutcome {
  PlaceOutcome({required this.turnDone, this.bombRemoved});

  /// 고른 돌을 다 두어서 라이벌 차례로 넘어가는지.
  final bool turnDone;
  final int? bombRemoved;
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

  StoneKind get selectedKind => shop[selected];
  bool get inMultiPlacement => pending > 0;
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

  /// 상점 등급 확률. 고급 상점이면 1등급 30%p를 2·3등급으로 나눈다.
  List<int> get odds {
    final o = tierOdds[stageDef.number]!;
    if (!relics.contains(Relic.luxury)) return o;
    final shift = min(30, o[0]);
    return [o[0] - shift, o[1] + shift ~/ 2, o[2] + shift - shift ~/ 2];
  }

  StoneKind drawStone() {
    final odds = this.odds;
    final r = rng.nextInt(100);
    final tier = r < odds[0] ? 1 : (r < odds[0] + odds[1] ? 2 : 3);
    var cands = pool.where((k) => stoneDefs[k]!.tier == tier).toList();
    if (cands.isEmpty) {
      cands = pool.where((k) => stoneDefs[k]!.tier == 1).toList();
    }
    return cands[rng.nextInt(cands.length)];
  }

  List<StoneKind> drawShop() =>
      [for (var i = 0; i < shopSize; i++) drawStone()];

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
  /// 기습으로 지운 칸을 돌려준다.
  List<int> takeRelic(StageState s, Relic r) {
    relics.add(r);
    switch (r) {
      case Relic.supply:
        s.rerollsLeft += 3;
      case Relic.ambush:
        final removed = <int>[];
        for (var k = 0; k < 2; k++) {
          final t = _longestRivalStone(s.board);
          if (t == null) break;
          s.board.cells[t] = Cell.empty;
          removed.add(t);
        }
        return removed;
      default:
        break;
    }
    return const [];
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

  void toggleLock(StageState s) => s.locked = !s.locked;

  bool reroll(StageState s) {
    if (s.rerollsLeft <= 0 || s.inMultiPlacement) return false;
    s.rerollsLeft--;
    s.shop = drawShop();
    s.selected = 0;
    return true;
  }

  /// 내 돌 두기. 빈칸이 아니면 null.
  PlaceOutcome? place(StageState s, int cell) {
    final b = s.board;
    if (b.cells[cell] != Cell.empty) return null;
    if (!s.inMultiPlacement) {
      s.placing = s.selectedKind;
      s.pending = stoneDefs[s.placing]!.placements;
    }
    final kind = s.placing!;
    b.cells[cell] = Cell.mine;
    b.kinds[cell] = kind == StoneKind.twin ? StoneKind.basic : kind;
    s.lastPlaced = cell;
    s.lastBombed = null;
    s.pending--;

    int? removed;
    if (kind == StoneKind.bomb) {
      removed = _bombTarget(b, cell);
      if (removed != null) {
        b.cells[removed] = Cell.empty;
        s.lastBombed = removed;
      }
    }

    final done = s.pending <= 0 || b.isFull;
    if (done) {
      s.pending = 0;
      s.placing = null;
      if (s.locked) {
        s.shop = List.of(s.shop)..[s.selected] = drawStone();
      } else {
        s.shop = drawShop();
      }
      s.selected = 0;
    }
    return PlaceOutcome(turnDone: done, bombRemoved: removed);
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
    return m;
  }
}
