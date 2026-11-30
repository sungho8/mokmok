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

class LineResult {
  LineResult({
    required this.line,
    required this.base,
    required this.add,
    required this.mult,
    required this.tags,
  });

  final Line line;
  final int base;
  final int add;
  final int mult;

  /// 점수에 기여한 돌·유물 이름.
  final List<String> tags;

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

class RoundResult {
  RoundResult({
    required this.mine,
    required this.rival,
    required this.crossBonus,
    required this.crossCount,
  });

  final List<LineResult> mine;
  final List<LineResult> rival;
  final int crossBonus;
  final int crossCount;

  int get mineTotal => mine.fold(0, (s, l) => s + l.total) + crossBonus;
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
    var base = baseFor(n);
    var add = 0;
    var mult = 1;
    var siblings = 0;

    if (relics.contains(Relic.purist)) {
      if (n != 5) {
        return LineResult(
            line: line, base: 0, add: 0, mult: 1, tags: ['오목 순혈']);
      }
      mult *= 3;
      tags.add('오목 순혈');
    }

    for (final i in line.cells) {
      final kind = b.kinds[i] ?? StoneKind.basic;
      switch (kind) {
        case StoneKind.three:
          if (n == 3) {
            add += 3;
            tags.add('삼목돌');
          }
        case StoneKind.four:
          if (n == 4) {
            add += 4;
            tags.add('사목돌');
          }
        case StoneKind.mult:
          mult *= 2;
          tags.add('배율돌');
        case StoneKind.five:
          if (n == 5) {
            mult *= 3;
            tags.add('오목돌');
          }
        case StoneKind.siege:
          final c = b.countNeighbors(i, Cell.rival);
          if (c > 0) {
            mult *= 1 + c;
            tags.add('포위돌');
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
    }
    if (relics.contains(Relic.aesthete) && n == 3) {
      add += 3;
      tags.add('삼목의 미학');
    }
    if (relics.contains(Relic.fourMaster) && n == 4) {
      mult *= 2;
      tags.add('사목 장인');
    }
    if (relics.contains(Relic.edge) && line.cells.any(b.isEdgeCell)) {
      add += 3;
      tags.add('가장자리 장인');
    }
    return LineResult(line: line, base: base, add: add, mult: mult, tags: tags);
  }

  static RoundResult score(Board b, Set<Relic> relics) {
    final mineLines = findLines(b, Cell.mine);
    final rivalLines = findLines(b, Cell.rival);
    final mine = [for (final l in mineLines) scoreMineLine(b, l, relics)]
      ..sort((a, c) => a.total.compareTo(c.total));
    final rival = [
      for (final l in rivalLines)
        LineResult(line: l, base: baseFor(l.length), add: 0, mult: 1, tags: [])
    ];

    var crossCount = 0;
    if (relics.contains(Relic.crossroad)) {
      final counts = <int, int>{};
      for (final l in mineLines) {
        for (final i in l.cells) {
          counts[i] = (counts[i] ?? 0) + 1;
        }
      }
      crossCount = counts.values.where((v) => v >= 2).length;
    }
    return RoundResult(
      mine: mine,
      rival: rival,
      crossBonus: crossCount * 5,
      crossCount: crossCount,
    );
  }
}
