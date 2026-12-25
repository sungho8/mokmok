import 'lang.dart';
import 'dart:math';

import 'board.dart';
import 'relics.dart';
import 'stones.dart';

/// 같은 방향으로 끊기지 않고 이어진 최대 길이의 줄 (3목 이상).
class Line {
  Line(this.mine, this.cells, this.dx, this.dy);
  final bool mine;
  final List<int> cells;
  final int dx;
  final int dy;
  int get length => cells.length;
}

/// 줄 점수 내역 한 조각. 정산에서 "점수 × 배율" 칩과 유물 발동 표시에 쓴다.
enum PartKind {
  /// 기본 점수를 몇 배로 (끝없는 줄).
  base,
  add,
  mult,
}

class Part {
  const Part(this.label, this.kind, this.value, {this.relic, this.text});
  final String label;
  final PartKind kind;
  final int value;

  /// 유물이 만든 조각이면 그 유물.
  final Relic? relic;

  /// 표시 글자를 따로 정할 때 (÷2, 10점 등).
  final String? text;

  String get valueText =>
      text ?? (kind == PartKind.add ? '+$value' : '×$value');
}

class LineResult {
  LineResult({
    required this.line,
    required this.base,
    required this.add,
    required this.mult,
    required this.tags,
    this.parts = const [],
    this.scale = 1,
  });

  final Line line;
  final int base;
  final int add;
  final int mult;

  /// 점수에 기여한 돌·유물 이름.
  final List<String> tags;

  /// 덧셈·곱셈 내역 (같은 이름은 하나로 합침).
  final List<Part> parts;

  /// 판 배율 (뒤쪽 스테이지일수록 커진다).
  final int scale;

  /// 판 배율을 뺀 점수. 연출의 크기는 이걸로 정한다.
  int get plain => (base + add) * mult;
  int get total => plain * scale;
  bool get isBig => mult >= 2 || line.length == 5;

  String get lengthLabel => L('{0}목', '{0}-row', [line.length]);

  /// "(10 + 3) × 2" 같은 계산식. 단순하면 그냥 숫자.
  String get formula {
    if (base == 0 && add == 0) return '0';
    if (mult > 1) {
      final head = add > 0 ? '($base + $add)' : '$base';
      return '$head × $mult';
    }
    return add > 0 ? '$base + $add' : '$base';
  }
}

/// 줄 하나에 속하지 않는 보너스 (교차로, 물량 공세 등).
class Bonus {
  const Bonus(this.label, this.formula, this.value, {this.relic});
  final String label;
  final String formula;
  final int value;
  final Relic? relic;
}

class RoundResult {
  RoundResult({
    required this.mine,
    required this.rival,
    this.bonuses = const [],
  });

  final List<LineResult> mine;
  final List<LineResult> rival;
  final List<Bonus> bonuses;

  int get bonusTotal => bonuses.fold(0, (s, b) => s + b.value);
  int get mineTotal => mine.fold(0, (s, l) => s + l.total) + bonusTotal;
  int get rivalTotal => rival.fold(0, (s, l) => s + l.total);
  int get total => mineTotal - rivalTotal;

  /// 내 줄에 속한 칸 (하이라이트용).
  Set<int> get mineCells => {for (final l in mine) ...l.line.cells};
  Set<int> get rivalCells => {for (final l in rival) ...l.line.cells};
}

/// 점수 계산에 필요한 판 밖 정보.
class ScoreCtx {
  const ScoreCtx(
      {this.target,
      this.rerollsLeft = 0,
      this.comeback = false,
      this.rivalRows = const []});

  /// 목표 점수 (역전돌).
  final int? target;

  /// 남은 리롤 (저금통).
  final int rerollsLeft;

  /// 역전돌 발동 여부 (score가 정한다).
  final bool comeback;

  /// 라이벌 줄 (복수돌·저주돌).
  final List<Line> rivalRows;
}

class Scorer {
  static const dirs = [(1, 0), (0, 1), (1, 1), (1, -1)];

  /// 기본 점수: 3목 3 · 4목 4 · 5목 10 · 6목 이상 n.
  static int baseFor(int n) => n == 5 ? 10 : n;

  static List<Line> findLines(Board b, Cell owner) {
    final res = <Line>[];
    for (final (dx, dy) in dirs) {
      for (var y = 0; y < b.height; y++) {
        for (var x = 0; x < b.width; x++) {
          if (b.at(x, y) != owner) continue;
          if (b.at(x - dx, y - dy) == owner) {
            // 이어진 판에서 한 바퀴가 통째로 내 돌이면 번호가 가장 작은 칸을 시작으로 본다.
            if (!_ringStart(b, x, y, dx, dy, owner)) continue;
          }
          final run = <int>[];
          var cx = x, cy = y;
          while (b.at(cx, cy) == owner && run.length < b.maxRun) {
            run.add(b.indexAt(cx, cy));
            cx += dx;
            cy += dy;
          }
          if (run.length >= 3) res.add(Line(owner == Cell.mine, run, dx, dy));
        }
      }
    }
    return res;
  }

  static bool _ringStart(Board b, int x, int y, int dx, int dy, Cell owner) {
    if (!b.wrapX && !b.wrapY) return false;
    final start = b.index(x, y);
    for (var k = 1; k <= b.cells.length; k++) {
      final i = b.indexAt(x + dx * k, y + dy * k);
      if (i < 0 || b.cells[i] != owner) return false;
      if (i == start) return true;
      if (i < start) return false;
    }
    return false;
  }

  /// 줄 양 끝 바로 바깥 칸 좌표.
  static List<(int, int)> endsOf(Board b, Line l) {
    final f = l.cells.first, e = l.cells.last;
    return [
      (b.xOf(f) - l.dx, b.yOf(f) - l.dy),
      (b.xOf(e) + l.dx, b.yOf(e) + l.dy),
    ];
  }

  static int _dirIndex(Line l) => dirs.indexOf((l.dx, l.dy));

  /// 칸마다 속한 내 줄의 방향 (공명·별·십자·외줄·별자리용).
  static Map<int, Set<int>> _lineDirs(List<Line> lines) {
    final m = <int, Set<int>>{};
    for (final l in lines) {
      for (final i in l.cells) {
        (m[i] ??= <int>{}).add(_dirIndex(l));
      }
    }
    return m;
  }

  static LineResult scoreMineLine(Board b, Line line, Set<Relic> relics,
      {Map<int, Set<int>>? lineDirs, ScoreCtx ctx = const ScoreCtx()}) {
    final dirsOf = lineDirs ?? _lineDirs(findLines(b, Cell.mine));
    final n = line.length;
    final tags = <String>[];
    final parts = <Part>[];
    void part(String label, PartKind kind, int v, {Relic? relic}) {
      if (!tags.contains(label)) tags.add(label);
      final k = parts.indexWhere((p) => p.label == label && p.kind == kind);
      if (k < 0) {
        parts.add(Part(label, kind, v, relic: relic));
      } else {
        final p = parts[k];
        parts[k] = Part(
            label, kind, kind == PartKind.add ? p.value + v : p.value * v,
            relic: relic);
      }
    }

    if (relics.contains(Relic.purist) && n == 3) {
      return LineResult(
          line: line,
          scale: b.pointScale,
          base: 0,
          add: 0,
          mult: 1,
          tags: [
            L('오목 순혈', 'Purist')
          ],
          parts: [
            Part(L('오목 순혈', 'Purist'), PartKind.mult, 0, relic: Relic.purist)
          ]);
    }

    var base = baseFor(n);
    if (relics.contains(Relic.endless) && n >= 6) {
      base *= 5;
      part(L('끝없는 줄', 'Endless Row'), PartKind.base, 5, relic: Relic.endless);
    }
    var add = 0;
    var mult = 1;
    void plus(String label, int v, {Relic? relic}) {
      add += v;
      part(label, PartKind.add, v, relic: relic);
    }

    void times(String label, int v, {Relic? relic}) {
      mult *= v;
      part(label, PartKind.mult, v, relic: relic);
    }

    if (relics.contains(Relic.longWelcome) && n >= 6) {
      plus(L('장목 환영', 'Long Welcome'), 12, relic: Relic.longWelcome);
    }

    final ends = endsOf(b, line);
    final bothWall = ends.every((e) => b.isWall(e.$1, e.$2));
    final bothRival = ends.every((e) => b.at(e.$1, e.$2) == Cell.rival);
    final kindsIn = [for (final i in line.cells) b.kinds[i] ?? StoneKind.basic];
    final specials = kindsIn.where((k) => k != StoneKind.basic).length;
    final distinctSpecials =
        kindsIn.where((k) => k != StoneKind.basic).toSet().length;
    final dir = _dirIndex(line);
    final straight = dir == 0 || dir == 1;
    final amp = relics.contains(Relic.amplifier);
    final fortune = relics.contains(Relic.fortune);
    // 배율 증폭: 돌이 만드는 배율이 모두 1씩 커진다.
    void boost(String label, int v) => times(label, amp && v >= 2 ? v + 1 : v);
    var siblings = 0, gears = 0;

    for (var k = 0; k < line.cells.length; k++) {
      final i = line.cells[k];
      final kind = kindsIn[k];
      if (kind == StoneKind.basic) continue;
      final name = stoneDefs[kind]!.name;
      final rivalN = b.countNeighbors(i, Cell.rival);
      final mineN = b.countNeighbors(i, Cell.mine);
      final tag = b.tags[i] ?? 0;
      final lines = dirsOf[i]?.length ?? 1;
      switch (kind) {
        case StoneKind.three:
          if (n == 3) plus(name, 5);
        case StoneKind.four:
          if (n == 4) boost(name, 3);
        case StoneKind.mult:
          boost(name, 2);
        case StoneKind.five:
          if (n == 5) boost(name, 5);
        case StoneKind.crown:
          boost(name, 3);
        case StoneKind.resonance:
          if (lines >= 2) boost(name, lines);
        case StoneKind.wallClimb:
          final w = b.countWallNeighbors(i);
          if (w > 0) plus(name, 2 * w);
        case StoneKind.cluster:
          if (mineN > 0) plus(name, mineN);
        case StoneKind.centerStone:
          if (b.isCenterCell(i)) boost(name, 3);
        case StoneKind.siege:
          if (rivalN > 0) boost(name, 1 + rivalN);
        case StoneKind.lonely:
          if (rivalN <= 1) boost(name, 3);
        case StoneKind.corner:
          if (b.isCornerCell(i)) boost(name, 8);
        case StoneKind.balance:
          if (mineN > 0 && (mineN - rivalN).abs() <= 1) boost(name, 4);
        case StoneKind.packed:
          if (mineN + rivalN == 8) boost(name, 4);
        case StoneKind.enemyCamp:
          if (rivalN >= 5) boost(name, 6);
        case StoneKind.endStone:
          if (k == 0 || k == n - 1) boost(name, 2);
        case StoneKind.heart:
          if ((n == 3 || n == 5) && k == n ~/ 2) boost(name, 4);
        case StoneKind.crossStone:
          final d = dirsOf[i] ?? const <int>{};
          if (straight && d.contains(0) && d.contains(1)) boost(name, 4);
        case StoneKind.single:
          if (lines == 1) boost(name, 4);
        case StoneKind.sibling:
          siblings++;
        case StoneKind.wallEnd:
          if (bothWall) boost(name, 5);
        case StoneKind.captive:
          if (bothRival) boost(name, 4);
        case StoneKind.rainbow:
          plus(name, 3 * distinctSpecials);
        case StoneKind.star:
          if (lines >= 3) boost(name, 8);
        case StoneKind.perfect:
          if (n == 5 && specials >= 3) boost(name, 10);
        case StoneKind.vanguard:
          if (tag == 1) boost(name, 2);
        case StoneKind.snowball:
          if (tag > 0) plus(name, 3 * tag);
        case StoneKind.patience:
          if (tag == 1) boost(name, 4);
        case StoneKind.comeback:
          if (ctx.comeback) boost(name, 4);
        case StoneKind.lastCar:
          if (tag == 1) boost(name, 5);
        case StoneKind.decoy:
          if (rivalN > 0) plus(name, 2 * rivalN);
        case StoneKind.coin:
          boost(name, fortune || tag == 1 ? 3 : 0);
        case StoneKind.dice:
          final roll = tag.clamp(1, 6);
          boost(name, fortune ? 6 : roll);
        case StoneKind.greed:
          boost(name, 3);
        case StoneKind.glass:
          if (rivalN <= 1) boost(name, 5);
        case StoneKind.bridge:
          plus(name, 5);
        case StoneKind.twin:
          plus(name, 3);
        case StoneKind.triple:
          plus(name, 4);
        case StoneKind.curse:
          final near = {
            for (final (nx, ny) in b.neighbors8(b.xOf(i), b.yOf(i)))
              b.indexAt(nx, ny)
          };
          final hit =
              ctx.rivalRows.where((l) => l.cells.any(near.contains)).length;
          if (hit > 0) boost(name, 1 + hit);
        case StoneKind.seed:
          final grown = (b.lastTurn - (b.placedAt[i] ?? b.lastTurn)) ~/ 3;
          if (grown > 0) plus(name, grown);
        case StoneKind.buddy:
          final s = b.specialNeighbors(i);
          if (s > 0) plus(name, 2 * s);
        case StoneKind.fence:
          final w = ends.where((e) => b.isWall(e.$1, e.$2)).length;
          if (w > 0) plus(name, 3 * w);
        case StoneKind.mirrorStone:
          final o = b.opposite(i);
          if (o != i && b.cells[o] == Cell.mine) boost(name, 3);
        case StoneKind.chain:
          if (tag == 1) boost(name, 3);
        case StoneKind.relicStone:
          if (relics.isNotEmpty) plus(name, 2 * relics.length);
        case StoneKind.revenge:
          if (ctx.rivalRows.length >= 4) boost(name, 3);
        case StoneKind.longRow:
          if (n >= 6) boost(name, 5);
        case StoneKind.gear:
          gears++;
        case StoneKind.lastStand:
          if (ctx.rerollsLeft == 0) boost(name, 3);
        case StoneKind.dragon:
          if (n >= 4) boost(name, n);
        // 줄 점수에는 영향 없음 (놓을 때·라이벌 줄·보너스에서 처리)
        case StoneKind.basic:
        case StoneKind.barrier:
        case StoneKind.bomb:
        case StoneKind.ghost:
        case StoneKind.flip:
        case StoneKind.island:
        case StoneKind.counter:
        case StoneKind.shield:
        case StoneKind.absorb:
        case StoneKind.thief:
        case StoneKind.timeBomb:
        case StoneKind.gift:
        case StoneKind.push:
        case StoneKind.polish:
        case StoneKind.meteor:
          break;
      }
    }
    if (siblings > 0) boost(L('형제돌', 'Sibling'), 1 << siblings);

    // ── 유물 ──
    bool has(Relic r) => relics.contains(r);
    if (has(Relic.aesthete) && n == 3)
      plus(L('삼목의 미학', 'Art of Three'), 3, relic: Relic.aesthete);
    if (has(Relic.edge) && line.cells.any(b.isEdgeCell)) {
      plus(L('가장자리', 'Edge'), 3, relic: Relic.edge);
    }
    if (has(Relic.diagonal) && !straight)
      plus(L('사선', 'Diagonal'), 4, relic: Relic.diagonal);
    if (has(Relic.horizontal) && dir == 0) {
      plus(L('가로 본능', 'Horizontal'), 4, relic: Relic.horizontal);
    }
    if (has(Relic.vertical) && dir == 1)
      plus(L('세로 본능', 'Vertical'), 4, relic: Relic.vertical);
    if (has(Relic.longBreath) && n >= 4) {
      plus(L('긴 호흡', 'Long Breath'), 4, relic: Relic.longBreath);
    }
    if (has(Relic.opening) &&
        line.cells.any((i) => (b.placedAt[i] ?? 99) <= 5)) {
      plus(L('첫 수의 힘', 'Opening Move'), 4, relic: Relic.opening);
    }
    if (has(Relic.collector) && specials > 0) {
      plus(L('수집가', 'Collector'), 2 * specials, relic: Relic.collector);
    }
    if (has(Relic.fiveFinger) && n == 5) {
      plus(L('다섯 손가락', 'High Five'), 10, relic: Relic.fiveFinger);
    }
    if (has(Relic.evenRows) && (n == 4 || n == 6)) {
      plus(relicDefs[Relic.evenRows]!.name, 5, relic: Relic.evenRows);
    }
    if (has(Relic.basics) && specials < n) {
      plus(relicDefs[Relic.basics]!.name, 4 * (n - specials),
          relic: Relic.basics);
    }
    // 톱니돌: 여기까지 모은 + 점수를 세 배씩.
    if (gears > 0 && add > 0) {
      plus(stoneDefs[StoneKind.gear]!.name, add * (pow(3, gears).toInt() - 1));
    }
    if (line.cells.any(b.gold.contains)) {
      times(L('황금 칸', 'Gold Cell'), 2);
    }
    if (has(Relic.finale) &&
        line.cells.any((i) => (b.placedAt[i] ?? 0) > b.lastTurn - 5)) {
      times(relicDefs[Relic.finale]!.name, 2, relic: Relic.finale);
    }
    if (has(Relic.foundation) && specials <= 1) {
      times(L('기초 공사', 'Foundation'), 3, relic: Relic.foundation);
    }
    if (has(Relic.purist) && n == 5)
      times(L('오목 순혈', 'Purist'), 6, relic: Relic.purist);
    if (has(Relic.fourMaster) && n == 4) {
      times(L('사목 장인', 'Master of Four'), 3, relic: Relic.fourMaster);
    }
    if (has(Relic.center) && line.cells.any(b.isCenterCell)) {
      times(L('중앙 장악', 'Center Control'), 2, relic: Relic.center);
    }
    if (has(Relic.precision) && n == 5) {
      times(L('정밀 타격', 'Precision'), 3, relic: Relic.precision);
    }
    if (has(Relic.golden) &&
        parts.where((p) => p.kind == PartKind.mult && p.value >= 2).length >=
            2) {
      times(L('황금 비율', 'Golden Ratio'), 2, relic: Relic.golden);
    }
    return LineResult(
        line: line,
        base: base,
        add: add,
        mult: mult,
        tags: tags,
        parts: parts,
        scale: b.pointScale);
  }

  /// 라이벌 줄 감점. 방패·저주·철벽·흡수 결계·가지치기가 걸리면 0점.
  static LineResult scoreRivalLine(Board b, Line l, Set<Relic> relics) {
    final n = l.length;
    LineResult zero(String why, {Relic? relic}) => LineResult(
        line: l,
        base: 0,
        add: 0,
        mult: 1,
        tags: [why],
        parts: [Part(why, PartKind.mult, 0, relic: relic)]);

    final ends = endsOf(b, l);
    bool endIs(StoneKind k) => ends.any((e) =>
        b.at(e.$1, e.$2) == Cell.mine && b.kinds[b.indexAt(e.$1, e.$2)] == k);
    if (endIs(StoneKind.shield)) return zero(L('방패돌', 'Shield'));
    final cursed = l.cells.any((i) {
      final x = b.xOf(i), y = b.yOf(i);
      return b.neighbors8(x, y).any((p) =>
          b.at(p.$1, p.$2) == Cell.mine &&
          b.kinds[b.indexAt(p.$1, p.$2)] == StoneKind.curse);
    });
    if (cursed) return zero(L('저주돌', 'Curse'));
    if (relics.contains(Relic.absorbWard)) {
      return zero(L('흡수 결계', 'Absorb Ward'), relic: Relic.absorbWard);
    }
    if (relics.contains(Relic.wall)) {
      return zero(L('철벽', 'Iron Wall'), relic: Relic.wall);
    }
    var base = baseFor(n);
    final tags = <String>[];
    final parts = <Part>[];
    if (n >= 4 && relics.contains(Relic.prune)) {
      return zero(L('가지치기', 'Pruning'), relic: Relic.prune);
    }
    final scale = b.rivalScale;
    if (scale < 1) {
      base = max(1, (base * scale).round());
      final t = '×${scale.toString().replaceFirst(RegExp(r'\.?0+$'), '')}';
      tags.add(L('{0} 라이벌 여럿', '{0} many rivals', [t]));
      parts.add(Part(L('라이벌 여럿', 'Many rivals'), PartKind.base, 0, text: t));
    }
    final gold = l.cells.any(b.gold.contains);
    if (gold) {
      tags.add(L('황금 칸', 'Gold Cell'));
      parts.add(Part(L('황금 칸', 'Gold Cell'), PartKind.mult, 2));
    }
    return LineResult(
        line: l,
        base: base,
        add: 0,
        mult: gold ? 2 : 1,
        tags: tags,
        parts: parts,
        scale: b.pointScale);
  }

  static RoundResult score(Board b, Set<Relic> relics,
      {int? target, int rerollsLeft = 0}) {
    final rows = findLines(b, Cell.rival);
    final first =
        _score(b, relics, ScoreCtx(rerollsLeft: rerollsLeft, rivalRows: rows));
    if (target != null &&
        first.total < target &&
        b.cellsOf(StoneKind.comeback).isNotEmpty) {
      return _score(
          b,
          relics,
          ScoreCtx(
              target: target,
              rerollsLeft: rerollsLeft,
              comeback: true,
              rivalRows: rows));
    }
    return first;
  }

  static RoundResult _score(Board b, Set<Relic> relics, ScoreCtx ctx) {
    final mineLines = findLines(b, Cell.mine);
    final rivalLines = findLines(b, Cell.rival);
    final dirsOf = _lineDirs(mineLines);
    final mine = [
      for (final l in mineLines)
        scoreMineLine(b, l, relics, lineDirs: dirsOf, ctx: ctx)
    ]..sort((a, c) => a.total.compareTo(c.total));
    final rival = [for (final l in rivalLines) scoreRivalLine(b, l, relics)];

    final bonuses = <Bonus>[];
    bool has(Relic r) => relics.contains(r);

    // ── 돌 보너스 ──
    var islands = 0;
    for (final i in b.cellsOf(StoneKind.island)) {
      if (b.countNeighbors(i, Cell.mine) <= 1) islands++;
    }
    if (islands > 0) {
      bonuses.add(Bonus(L('무인도돌 {0}개', 'Island ×{0}', [islands]),
          '$islands × 50', islands * 50));
    }
    final counters =
        b.cellsOf(StoneKind.counter).where((i) => b.tags[i] == 1).length;
    if (counters > 0) {
      bonuses.add(Bonus(
          L('반격돌 · 라이벌 3목 막음 {0}번', 'Counter · blocked 3-rows: {0}',
              [counters]),
          '$counters × 30',
          counters * 30));
    }
    var stolen = 0;
    for (final l in rivalLines) {
      final hit = endsOf(b, l).any((e) =>
          b.at(e.$1, e.$2) == Cell.mine &&
          b.kinds[b.indexAt(e.$1, e.$2)] == StoneKind.thief);
      if (hit) stolen += 8 * baseFor(l.length);
    }
    final blocked = rivalLines
        .where((l) => endsOf(b, l).any((e) =>
            b.at(e.$1, e.$2) == Cell.mine &&
            b.kinds[b.indexAt(e.$1, e.$2)] == StoneKind.shield))
        .length;
    if (blocked > 0) {
      bonuses.add(Bonus(
          L('방패돌 · 막은 줄 {0}개', 'Shield · blocked rows: {0}', [blocked]),
          '$blocked × 20',
          blocked * 20));
    }
    if (stolen > 0)
      bonuses.add(Bonus(L('도둑돌 · 라이벌 줄 훔침', 'Thief · stole a rival row'),
          '+$stolen', stolen));
    final greedy =
        b.cellsOf(StoneKind.greed).where((i) => !dirsOf.containsKey(i)).length;
    if (greedy > 0) {
      bonuses.add(Bonus(
          L('탐욕돌 · 줄에 못 낀 돌 {0}개', 'Greed · stones without a row: {0}',
              [greedy]),
          '$greedy × −30',
          -30 * greedy));
    }

    // ── 유물 보너스 ──
    if (has(Relic.crossroad)) {
      final n = dirsOf.values.where((v) => v.length >= 2).length;
      if (n > 0) {
        bonuses.add(Bonus(
            L('교차로 · 두 줄에 걸친 돌 {0}개', 'Crossroads · stones in 2 rows: {0}',
                [n]),
            '$n × 6',
            n * 6,
            relic: Relic.crossroad));
      }
    }
    if (has(Relic.constellation)) {
      final n = dirsOf.values.where((v) => v.length >= 3).length;
      if (n > 0) {
        bonuses.add(Bonus(
            L('별자리 · 세 줄에 걸친 돌 {0}개', 'Constellation · stones in 3 rows: {0}',
                [n]),
            '$n × 50',
            n * 50,
            relic: Relic.constellation));
      }
    }
    if (has(Relic.volume) && mineLines.isNotEmpty) {
      final n = mineLines.length;
      bonuses.add(Bonus(
          L('물량 공세 · 내 줄 {0}개', 'Mass Attack · my rows: {0}', [n]),
          '$n × 5',
          n * 5,
          relic: Relic.volume));
    }
    if (has(Relic.mirror) && rivalLines.isNotEmpty) {
      final n = rivalLines.length;
      bonuses.add(Bonus(L('거울 · 라이벌 줄 {0}개', 'Mirror · rival rows: {0}', [n]),
          '$n × 4', n * 4,
          relic: Relic.mirror));
    }
    if (has(Relic.absorbWard) && rivalLines.isNotEmpty) {
      final sum = rivalLines.fold(0, (s, l) => s + baseFor(l.length));
      bonuses.add(Bonus(L('흡수 결계 · 라이벌 줄 점수', 'Absorb Ward · rival rows'),
          '$sum × 2', sum * 2,
          relic: Relic.absorbWard));
    }
    if (has(Relic.prune)) {
      final n = rivalLines.where((l) => l.length >= 4).length;
      if (n > 0) {
        bonuses.add(Bonus(
            L('가지치기 · 라이벌 4목 이상 {0}개', 'Pruning · rival rows of 4+: {0}', [n]),
            '$n × 10',
            n * 10,
            relic: Relic.prune));
      }
    }
    if (has(Relic.piggy) && ctx.rerollsLeft > 0) {
      final n = ctx.rerollsLeft;
      bonuses.add(Bonus(
          L('저금통 · 남은 리롤 {0}회', 'Piggy Bank · rerolls left: {0}', [n]),
          '$n × 15',
          n * 15,
          relic: Relic.piggy));
    }
    void simple(Relic r, String detail, String formula, int v) {
      if (has(r) && v > 0) {
        bonuses.add(
            Bonus('${relicDefs[r]!.name} · $detail', formula, v, relic: r));
      }
    }

    final myCells = [
      for (var i = 0; i < b.cells.length; i++)
        if (b.cells[i] == Cell.mine) i
    ];
    simple(Relic.conquest, L('내 돌 {0}개', 'stones: {0}', [myCells.length]),
        '${myCells.length} × 3', myCells.length * 3);
    if (has(Relic.corners)) {
      final n = myCells.where(b.isCornerCell).length;
      simple(Relic.corners, L('구석의 내 돌 {0}개', 'corner stones: {0}', [n]),
          '$n × 20', n * 20);
    }
    if (mineLines.length >= 8) {
      final n = mineLines.length;
      simple(Relic.bigFamily, L('내 줄 {0}개', 'my rows: {0}', [n]), '+60', 60);
    }
    simple(Relic.bounty, L('잡은 돌 {0}개', 'captured: {0}', [b.captured]),
        '${b.captured} × 10', b.captured * 10);
    if (has(Relic.pairs) || has(Relic.diversity)) {
      final count = <StoneKind, int>{};
      for (final i in myCells) {
        final k = b.kinds[i] ?? StoneKind.basic;
        if (k != StoneKind.basic) count[k] = (count[k] ?? 0) + 1;
      }
      final pairs = count.values.fold(0, (s, n) => s + n ~/ 2);
      simple(Relic.pairs, L('같은 돌 {0}쌍', 'pairs: {0}', [pairs]), '$pairs × 15',
          pairs * 15);
      final n = count.length;
      simple(
          Relic.diversity, L('특수 돌 {0}종', 'kinds: {0}', [n]), '$n × 3', n * 3);
    }
    if ({for (final l in mineLines) _dirIndex(l)}.length == 4) {
      simple(Relic.compass, L('네 방향 모두', 'all 4 directions'), '+60', 60);
    }
    if (mine.isNotEmpty) {
      final top = mine.last.plain;
      simple(Relic.encore, L('가장 큰 줄 한 번 더', 'best row again'), '+$top', top);
    }

    final k = b.pointScale;
    return RoundResult(mine: mine, rival: rival, bonuses: [
      for (final x in bonuses)
        k == 1
            ? x
            : Bonus(x.label, '${x.formula} × $k', x.value * k, relic: x.relic)
    ]);
  }
}
