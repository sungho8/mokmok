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

/// 프로토타입 런 = 3스테이지. 목표 점수는 시뮬레이션(봇 플레이 150판) 결과로 잡음.
final List<StageDef> stageDefs = [
  StageDef(
    number: 1,
    shapeLabel: '작은 판',
    boardLabel: '5×5 · 25칸',
    build: () => Board.square(5),
    rivalPerTurn: 1,
    strength: RivalStrength.weak,
    baseTarget: 30,
    obstacle: '없음',
  ),
  StageDef(
    number: 2,
    shapeLabel: '잠긴 칸',
    boardLabel: '7×7 · 잠긴 칸 4개',
    build: () => Board.square(7, locks: const [(1, 1), (5, 1), (1, 5), (5, 5)]),
    rivalPerTurn: 1,
    strength: RivalStrength.weak,
    baseTarget: 75,
    obstacle: '잠긴 칸 4개',
  ),
  StageDef(
    number: 3,
    shapeLabel: '십자 판',
    boardLabel: '7×7 · 모서리 없음 · 33칸',
    build: Board.cross7,
    rivalPerTurn: 1,
    strength: RivalStrength.normal,
    baseTarget: 85,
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

class RunState {
  RunState({required this.rank, required this.pool, int? seed})
      : rng = Random(seed);

  final int rank;
  final List<StoneKind> pool;
  final Random rng;
  final Set<Relic> relics = {};
  int stageIndex = 0;

  StageDef get stageDef => stageDefs[stageIndex];
  bool get isLastStage => stageIndex == stageDefs.length - 1;

  StoneKind drawStone() {
    final odds = tierOdds[stageDef.number]!;
    final r = rng.nextInt(100);
    final tier = r < odds[0] ? 1 : (r < odds[0] + odds[1] ? 2 : 3);
    var cands = pool.where((k) => stoneDefs[k]!.tier == tier).toList();
    if (cands.isEmpty) {
      cands = pool.where((k) => stoneDefs[k]!.tier == 1).toList();
    }
    return cands[rng.nextInt(cands.length)];
  }

  List<StoneKind> drawShop() => [for (var i = 0; i < shopSize; i++) drawStone()];

  StageState startStage() => StageState(
        def: stageDef,
        board: stageDef.build(),
        target: targetFor(stageDef, rank),
        shop: drawShop(),
      );

  List<Relic> relicChoices() {
    final left = Relic.values.where((r) => !relics.contains(r)).toList()
      ..shuffle(rng);
    return left.take(3).toList();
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
