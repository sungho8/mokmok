import 'dart:math';

import 'board.dart';
import 'scoring.dart';
import 'stones.dart';

enum RivalStrength { weak, normal, strong }

/// 일반 오목처럼 두는 라이벌. 내 줄을 막으면서 자기 줄도 만든다.
class RivalAI {
  RivalAI(this.rng);
  final Random rng;

  static int _runWeight(int n, int open) {
    if (n >= 5) return n == 5 ? 5000 : 300;
    if (n == 4) return open > 0 ? 900 : 400;
    if (n == 3) return 200 + 80 * open;
    if (n == 2) return 20 + 15 * open;
    return 2 * open;
  }

  /// (x,y)에 owner 돌을 두었을 때 dx,dy 방향 줄 길이와 열린 끝 수.
  static (int, int) _run(Board b, int x, int y, int dx, int dy, Cell owner) {
    var n = 1;
    var open = 0;
    for (final s in const [1, -1]) {
      var cx = x + dx * s, cy = y + dy * s;
      while (b.at(cx, cy) == owner && n < b.maxRun) {
        n++;
        cx += dx * s;
        cy += dy * s;
      }
      if (b.at(cx, cy) == Cell.empty) open++;
    }
    return (n, open);
  }

  /// 칸의 가치 = 공격(내 줄) × att + 수비(상대 줄 막기) × def.
  static double evaluate(Board b, int i, Cell me, Cell opp,
      {double att = 1, double def = 1}) {
    final x = b.xOf(i), y = b.yOf(i);
    var s = 0.0;
    for (final (dx, dy) in Scorer.dirs) {
      final (n, o) = _run(b, x, y, dx, dy, me);
      s += _runWeight(n, o) * att;
      final (n2, o2) = _run(b, x, y, dx, dy, opp);
      s += _runWeight(n2, o2) * def;
    }
    return s;
  }

  /// 미끼돌 옆 칸은 라이벌이 끌린다.
  static double _lure(Board b, int i) {
    var n = 0;
    for (final (nx, ny) in b.neighbors8(b.xOf(i), b.yOf(i))) {
      if (b.at(nx, ny) == Cell.mine &&
          b.kinds[b.indexAt(nx, ny)] == StoneKind.decoy) {
        n++;
      }
    }
    return 250.0 * n;
  }

  int? chooseMove(Board b, RivalStrength strength, [List<int>? cands]) {
    final empties = cands ?? b.empties;
    if (empties.isEmpty) return null;
    final (att, def, noise) = switch (strength) {
      RivalStrength.weak => (0.6, 1.0, 300.0),
      RivalStrength.normal => (1.0, 1.1, 60.0),
      RivalStrength.strong => (1.1, 1.3, 10.0),
    };
    int? best;
    var bestScore = double.negativeInfinity;
    for (final i in empties) {
      final v = evaluate(b, i, Cell.rival, Cell.mine, att: att, def: def) +
          _lure(b, i) +
          (b.gold.contains(i) ? 60 : 0) +
          rng.nextDouble() * noise;
      if (v > bestScore) {
        bestScore = v;
        best = i;
      }
    }
    return best;
  }
}
