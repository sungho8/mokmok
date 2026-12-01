import 'stones.dart';

/// 칸의 상태. hole(구멍)과 lock(잠긴 칸)은 둘 수 없고 줄을 끊는다.
enum Cell { hole, empty, mine, rival, lock }

/// 판. 칸은 1차원 배열(index = y * width + x)로 들고 있다.
class Board {
  Board._(this.width, this.height, this.cells, this.kinds);

  final int width;
  final int height;
  final List<Cell> cells;

  /// 내 돌이 놓인 칸의 돌 종류. (라이벌 돌은 모두 일반 돌)
  final Map<int, StoneKind> kinds;

  factory Board.blank(int width, int height) => Board._(
        width,
        height,
        List<Cell>.filled(width * height, Cell.empty),
        <int, StoneKind>{},
      );

  /// 정사각 판. locks 는 잠긴 칸 좌표.
  factory Board.square(int n, {List<(int, int)> locks = const []}) {
    final b = Board.blank(n, n);
    for (final (x, y) in locks) {
      b.cells[b.index(x, y)] = Cell.lock;
    }
    return b;
  }

  /// n×n에서 네 모서리 c×c를 뺀 십자 판.
  factory Board.cross(int n, int c) {
    final b = Board.blank(n, n);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final edgeX = x < c || x > n - 1 - c;
        final edgeY = y < c || y > n - 1 - c;
        if (edgeX && edgeY) b.cells[b.index(x, y)] = Cell.hole;
      }
    }
    return b;
  }

  /// 7×7에서 네 모서리 2×2를 뺀 십자 판 (33칸).
  factory Board.cross7() => Board.cross(7, 2);

  int index(int x, int y) => y * width + x;
  int xOf(int i) => i % width;
  int yOf(int i) => i ~/ width;

  bool inside(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  Cell at(int x, int y) => inside(x, y) ? cells[index(x, y)] : Cell.hole;

  /// 판 바깥, 구멍, 잠긴 칸.
  bool isWall(int x, int y) {
    final c = at(x, y);
    return c == Cell.hole || c == Cell.lock;
  }

  List<int> get empties => [
        for (var i = 0; i < cells.length; i++)
          if (cells[i] == Cell.empty) i
      ];

  bool get isFull => !cells.contains(Cell.empty);

  int get playableCount =>
      cells.where((c) => c != Cell.hole && c != Cell.lock).length;

  /// 주변 8칸 좌표.
  Iterable<(int, int)> neighbors8(int x, int y) sync* {
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        if (dx == 0 && dy == 0) continue;
        yield (x + dx, y + dy);
      }
    }
  }

  int countNeighbors(int i, Cell type) {
    final x = xOf(i), y = yOf(i);
    var n = 0;
    for (final (nx, ny) in neighbors8(x, y)) {
      if (at(nx, ny) == type) n++;
    }
    return n;
  }

  /// 판 한가운데 칸 (짝수 판은 2×2, 홀수 판은 3×3).
  bool isCenterCell(int i) {
    final cx = (width - 1) / 2, cy = (height - 1) / 2;
    return (xOf(i) - cx).abs() <= 1 && (yOf(i) - cy).abs() <= 1;
  }

  /// 판 가장자리(바깥이나 구멍·잠긴 칸과 상하좌우로 맞닿은 칸).
  bool isEdgeCell(int i) {
    final x = xOf(i), y = yOf(i);
    return isWall(x - 1, y) ||
        isWall(x + 1, y) ||
        isWall(x, y - 1) ||
        isWall(x, y + 1);
  }

  Board copy() => Board._(
      width, height, List<Cell>.of(cells), Map<int, StoneKind>.of(kinds));
}
