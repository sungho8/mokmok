import 'lang.dart';
import 'board.dart';
import 'stones.dart';

/// 돌을 고른 동안 판 위 칸에 보여 주는 힌트.
class CellHint {
  const CellHint(this.label, {this.fires = false});

  /// 칸에 쓸 글자 ('+6', '×4' ...). 빈 문자열이면 점만.
  final String label;

  /// true = 지금 두면 이 돌의 효과로 바로 점수가 붙는다 (금색).
  /// false = 자리 조건은 맞지만 줄이 생겨야 점수가 붙는다 (초록).
  final bool fires;
}

/// 칸 [i](비어 있는 칸)에 [kind]를 두면 '자리 조건'이 맞는지.
/// 맞으면 그 칸에 쓸 글자(빈 문자열 가능), 아니면 null.
/// 줄 길이·타이밍·확률처럼 자리와 상관없는 조건은 다루지 않는다.
String? spotCondition(Board b, int i, StoneKind kind) {
  final rivalN = b.countNeighbors(i, Cell.rival);
  final mineN = b.countNeighbors(i, Cell.mine);
  final x = b.xOf(i), y = b.yOf(i);
  switch (kind) {
    case StoneKind.wallClimb:
      final w = b.countWallNeighbors(i);
      return w > 0 ? '+${2 * w}' : null;
    case StoneKind.cluster:
      return mineN > 0 ? '+$mineN' : null;
    case StoneKind.centerStone:
      return b.isCenterCell(i) ? '×3' : null;
    case StoneKind.siege:
      return rivalN > 0 ? '×${1 + rivalN}' : null;
    case StoneKind.lonely:
      return rivalN == 0 ? '×3' : null;
    case StoneKind.glass:
      return rivalN == 0 ? '×5' : null;
    case StoneKind.corner:
      return b.isCornerCell(i) ? '×4' : null;
    case StoneKind.balance:
      return mineN > 0 && mineN == rivalN ? '×3' : null;
    case StoneKind.packed:
      return mineN + rivalN == 8 ? '×4' : null;
    case StoneKind.enemyCamp:
      return rivalN >= 5 ? '×6' : null;
    case StoneKind.decoy:
      return rivalN > 0 ? '+${2 * rivalN}' : null;
    case StoneKind.island:
      final alone = b
          .neighbors8(x, y)
          .every((p) => b.isWall(p.$1, p.$2) || b.at(p.$1, p.$2) == Cell.rival);
      return alone ? '+25' : null;
    case StoneKind.buddy:
      final n = b.specialNeighbors(i);
      return n > 0 ? '+${2 * n}' : null;
    case StoneKind.mirrorStone:
      final o = b.opposite(i);
      return o != i && b.cells[o] == Cell.mine ? '×3' : null;
    case StoneKind.chain:
      return b.lastTurn > 0 && b.touchesTurn(i, b.lastTurn) ? '×3' : null;
    case StoneKind.polish:
      return b.neighbors8(x, y).any((p) =>
              b.at(p.$1, p.$2) == Cell.mine &&
              b.kinds[b.indexAt(p.$1, p.$2)] == StoneKind.basic)
          ? ''
          : null;
    case StoneKind.meteor:
      final n = [
        for (var c = 0; c < b.width; c++)
          if (b.at(c, y) == Cell.rival) c
      ].length;
      return n > 0 ? L('$n개', '$n') : null;
    case StoneKind.bomb:
    case StoneKind.absorb:
    case StoneKind.push:
      return rivalN > 0 ? '' : null;
    case StoneKind.flip:
      return rivalN > 0 ? L('$rivalN개', '$rivalN') : null;
    default:
      return null;
  }
}
