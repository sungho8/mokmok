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
  const Part(this.label, this.kind, this.value, {this.relic});
  final String label;
  final PartKind kind;
  final int value;

  /// 유물이 만든 조각이면 그 유물.
  final Relic? relic;

  String get valueText => kind == PartKind.add ? '+$value' : '×$value';
}

class LineResult {
  LineResult({
    required this.line,
    required this.base,
    required this.add,
    required this.mult,
    required this.tags,
    this.parts = const [],
  });

  final Line line;
  final int base;
  final int add;
  final int mult;

  /// 점수에 기여한 돌·유물 이름.
  final List<String> tags;

  /// 덧셈·곱셈 내역 (같은 이름은 하나로 합침).
  final List<Part> parts;

  int get total => (base + add) * mult;
  bool get isBig => mult >= 2 || line.length == 5;

  String get lengthLabel => '${line.length}목';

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
          if (b.at(x - dx, y - dy) == owner) continue; // 줄의 시작만
          final run = <int>[];
          var cx = x, cy = y;
          while (b.at(cx, cy) == owner) {
            run.add(b.index(cx, cy));
            cx += dx;
            cy += dy;
          }
          if (run.length >= 3) res.add(Line(owner == Cell.mine, run, dx, dy));
        }
      }
    }
    return res;
  }

  static LineResult scoreMineLine(Board b, Line line, Set<Relic> relics) {
    final n = line.length;
    final tags = <String>[];
    final parts = <Part>[];
    void part(String label, PartKind kind, int v, {Relic? relic}) {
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

    var base = baseFor(n);
    if (relics.contains(Relic.endless) && n >= 6) {
      base *= 3;
      tags.add('끝없는 줄');
      part('끝없는 줄', PartKind.base, 3, relic: Relic.endless);
    }
    var add = 0;
    var mult = 1;
    var siblings = 0;

    if (relics.contains(Relic.purist)) {
      if (n != 5) {
        return LineResult(line: line, base: 0, add: 0, mult: 1, tags: [
          '오목 순혈'
        ], parts: const [
          Part('오목 순혈', PartKind.mult, 0, relic: Relic.purist)
        ]);
      }
    }

    for (final i in line.cells) {
      final kind = b.kinds[i] ?? StoneKind.basic;
      switch (kind) {
        case StoneKind.three:
          if (n == 3) {
            add += 3;
            tags.add('삼목돌');
            part('삼목돌', PartKind.add, 3);
          }
        case StoneKind.four:
          if (n == 4) {
            add += 4;
            tags.add('사목돌');
            part('사목돌', PartKind.add, 4);
          }
        case StoneKind.mult:
          mult *= 2;
          tags.add('배율돌');
          part('배율돌', PartKind.mult, 2);
        case StoneKind.five:
          if (n == 5) {
            mult *= 3;
            tags.add('오목돌');
            part('오목돌', PartKind.mult, 3);
          }
        case StoneKind.siege:
          final c = b.countNeighbors(i, Cell.rival);
          if (c > 0) {
            mult *= 1 + c;
            tags.add('포위돌');
            part('포위돌', PartKind.mult, 1 + c);
          }
        case StoneKind.sibling:
          siblings++;
        case StoneKind.basic:
        case StoneKind.twin:
        case StoneKind.bomb:
          break;
      }
    }
    if (siblings > 0) {
      mult *= 1 << siblings;
      tags.add(siblings > 1 ? '형제돌×$siblings' : '형제돌');
      part('형제돌', PartKind.mult, 1 << siblings);
    }
    if (relics.contains(Relic.aesthete) && n == 3) {
      add += 3;
      tags.add('삼목의 미학');
      part('삼목의 미학', PartKind.add, 3, relic: Relic.aesthete);
    }
    if (relics.contains(Relic.edge) && line.cells.any(b.isEdgeCell)) {
      add += 3;
      tags.add('가장자리 장인');
      part('가장자리', PartKind.add, 3, relic: Relic.edge);
    }
    if (relics.contains(Relic.diagonal) && line.dx != 0 && line.dy != 0) {
      add += 4;
      tags.add('사선의 달인');
      part('사선', PartKind.add, 4, relic: Relic.diagonal);
    }
    if (relics.contains(Relic.purist)) {
      mult *= 3;
      tags.add('오목 순혈');
      part('오목 순혈', PartKind.mult, 3, relic: Relic.purist);
    }
    if (relics.contains(Relic.fourMaster) && n == 4) {
      mult *= 2;
      tags.add('사목 장인');
      part('사목 장인', PartKind.mult, 2, relic: Relic.fourMaster);
    }
    if (relics.contains(Relic.center) && line.cells.any(b.isCenterCell)) {
      mult *= 2;
      tags.add('중앙 장악');
      part('중앙 장악', PartKind.mult, 2, relic: Relic.center);
    }
    return LineResult(
        line: line, base: base, add: add, mult: mult, tags: tags, parts: parts);
  }

  static RoundResult score(Board b, Set<Relic> relics) {
    final mineLines = findLines(b, Cell.mine);
    final rivalLines = findLines(b, Cell.rival);
    final mine = [for (final l in mineLines) scoreMineLine(b, l, relics)]
      ..sort((a, c) => a.total.compareTo(c.total));
    final wall = relics.contains(Relic.wall);
    final rival = [
      for (final l in rivalLines)
        wall && l.length == 3
            ? LineResult(
                line: l,
                base: 0,
                add: 0,
                mult: 1,
                tags: ['철벽'],
                parts: const [Part('철벽', PartKind.mult, 0, relic: Relic.wall)])
            : LineResult(
                line: l, base: baseFor(l.length), add: 0, mult: 1, tags: [])
    ];

    final bonuses = <Bonus>[];
    if (relics.contains(Relic.crossroad)) {
      final counts = <int, int>{};
      for (final l in mineLines) {
        for (final i in l.cells) {
          counts[i] = (counts[i] ?? 0) + 1;
        }
      }
      final n = counts.values.where((v) => v >= 2).length;
      if (n > 0)
        bonuses.add(Bonus('교차로 · 두 줄에 걸친 돌 $n개', '$n × 5', n * 5,
            relic: Relic.crossroad));
    }
    if (relics.contains(Relic.volume) && mineLines.isNotEmpty) {
      final n = mineLines.length;
      bonuses
          .add(Bonus('물량 공세 · 내 줄 $n개', '$n × 2', n * 2, relic: Relic.volume));
    }
    return RoundResult(mine: mine, rival: rival, bonuses: bonuses);
  }
}
