import 'dart:math';

import 'stones.dart';

/// 칸의 상태. hole(구멍)과 lock(잠긴 칸)은 둘 수 없고 줄을 끊는다.
enum Cell { hole, empty, mine, rival, lock }

/// 판. 칸은 1차원 배열(index = y * width + x)로 들고 있다.
class Board {
  Board._(this.width, this.height, this.cells, this.kinds,
      [Map<int, int>? placedAt, Map<int, int>? tags])
      : placedAt = placedAt ?? <int, int>{},
        tags = tags ?? <int, int>{};

  final int width;
  final int height;
  final List<Cell> cells;

  /// 좌우 연결 판: 오른쪽 끝과 왼쪽 끝이 이어진다.
  bool wrapX = false;

  /// 위아래 연결 판: 맨 위와 맨 아래가 이어진다.
  bool wrapY = false;

  /// 황금 칸: 이 칸을 지나는 줄은 (내 줄도 라이벌 줄도) 점수 2배.
  Set<int> gold = {};

  /// 내 전용 칸: 다른 빈칸이 있는 한 라이벌이 두지 못한다 (장벽돌·바리케이드).
  Set<int> reserved = {};

  /// 잠긴 칸을 얼음으로 그린다 (녹는 얼음 판).
  bool icy = false;

  /// 지금까지 빼앗거나 없앤 라이벌 돌 수 (현상금).
  int captured = 0;

  /// 라이벌 줄 감점 배율 (라이벌이 한 턴에 여러 개 두는 스테이지).
  double rivalScale = 1;

  /// 판 배율: 이 판의 모든 점수(내 줄·보너스·감점)에 곱한다.
  int pointScale = 1;

  /// 내 돌이 놓인 칸의 돌 종류. (라이벌 돌은 모두 일반 돌)
  final Map<int, StoneKind> kinds;

  /// 내 돌이 놓인 턴 (첫 수의 힘 등).
  final Map<int, int> placedAt;

  /// 놓을 때 정해지는 돌별 값. 선봉·인내·막차·반격 = 1(발동),
  /// 눈덩이 = n번째, 동전 = 1(성공)/0, 주사위 = 1~6, 시한폭탄 = 놓은 턴.
  final Map<int, int> tags;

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

  /// 문자 판. '.' 빈칸, '#' 구멍, 'L' 잠긴 칸, 'R' 처음부터 있는 라이벌 돌.
  factory Board.mask(List<String> rows) {
    final b = Board.blank(rows.first.length, rows.length);
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        b.cells[b.index(x, y)] = switch (rows[y][x]) {
          '#' => Cell.hole,
          'L' => Cell.lock,
          'R' => Cell.rival,
          _ => Cell.empty,
        };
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

  /// 좌우 연결 판이면 x를 판 안으로 감는다.
  int wrap(int x) => wrapX ? x % width : x;
  int _wrapV(int y) => wrapY ? y % height : y;

  /// 좌우 연결을 반영한 칸 번호 (판 밖이면 -1).
  int indexAt(int x, int y) {
    final wx = wrap(x), wy = _wrapV(y);
    return inside(wx, wy) ? index(wx, wy) : -1;
  }

  Cell at(int x, int y) {
    final wx = wrap(x), wy = _wrapV(y);
    return inside(wx, wy) ? cells[index(wx, wy)] : Cell.hole;
  }

  /// 같은 방향으로 이어 셀 때 넘지 않을 최대 길이 (좌우 연결 판에서 무한 반복 방지).
  int get maxRun => max(width, height);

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

  /// 구석 칸: 가로로도 세로로도 벽과 맞닿은 칸.
  bool isCornerCell(int i) {
    final x = xOf(i), y = yOf(i);
    return (isWall(x - 1, y) || isWall(x + 1, y)) &&
        (isWall(x, y - 1) || isWall(x, y + 1));
  }

  /// 판 가운데를 기준으로 정반대 칸.
  int opposite(int i) => cells.length - 1 - i;

  /// 주변 8칸의 내 특수 돌 수.
  int specialNeighbors(int i) => neighbors8(xOf(i), yOf(i))
      .where((p) =>
          at(p.$1, p.$2) == Cell.mine &&
          (kinds[indexAt(p.$1, p.$2)] ?? StoneKind.basic) != StoneKind.basic)
      .length;

  /// 내가 마지막으로 돌을 둔 턴.
  int get lastTurn => placedAt.values.fold(0, max);

  /// 이 칸 옆에 [turn]번째 턴에 둔 내 돌이 있는지 (사슬돌).
  bool touchesTurn(int i, int turn) => neighbors8(xOf(i), yOf(i)).any((p) =>
      at(p.$1, p.$2) == Cell.mine && placedAt[indexAt(p.$1, p.$2)] == turn);

  /// 라이벌 돌을 없앤다.
  void removeRival(int i) {
    clear(i);
    captured++;
  }

  /// 내 돌을 라이벌에게 빼앗긴다.
  void loseToRival(int i) {
    clear(i);
    cells[i] = Cell.rival;
  }

  /// 칸을 비운다 (돌 정보도 지움).
  void clear(int i) {
    cells[i] = Cell.empty;
    kinds.remove(i);
    placedAt.remove(i);
    tags.remove(i);
  }

  /// 칸을 내 돌로 (라이벌 돌을 빼앗을 때 등).
  void takeAsMine(int i, StoneKind kind, int turn) {
    if (cells[i] == Cell.rival) captured++;
    cells[i] = Cell.mine;
    kinds[i] = kind;
    placedAt[i] = turn;
    tags.remove(i);
  }

  int countWallNeighbors(int i) {
    final x = xOf(i), y = yOf(i);
    var n = 0;
    for (final (nx, ny) in neighbors8(x, y)) {
      if (isWall(nx, ny)) n++;
    }
    return n;
  }

  /// 내 돌 중 이 종류인 칸.
  Iterable<int> cellsOf(StoneKind k) sync* {
    for (final e in kinds.entries) {
      if (e.value == k && cells[e.key] == Cell.mine) yield e.key;
    }
  }

  // ── 중력 ──

  bool _block(int x, int y) {
    final c = at(x, y);
    return c == Cell.hole || c == Cell.lock;
  }

  /// 중력 판: 이 칸에 두면 실제로 떨어지는 칸 (아래가 빈칸이면 계속 내려감).
  int dropTarget(int i) {
    var x = xOf(i), y = yOf(i);
    while (y + 1 < height && at(x, y + 1) == Cell.empty) {
      y++;
    }
    return index(x, y);
  }

  /// 중력 판에서 돌이 멈춰 있을 수 있는 빈칸 (바로 아래가 판 끝·벽·돌).
  bool resting(int i) {
    final x = xOf(i), y = yOf(i);
    return cells[i] == Cell.empty &&
        (y + 1 >= height || at(x, y + 1) != Cell.empty);
  }

  /// 돌이 빠진 뒤 위에 있던 돌을 아래로 떨어뜨린다. 구멍·잠긴 칸은 바닥 역할.
  void settle() {
    for (var x = 0; x < width; x++) {
      var floor = height - 1;
      for (var y = height - 1; y >= 0; y--) {
        if (_block(x, y)) {
          floor = y - 1;
          continue;
        }
        final i = index(x, y);
        final c = cells[i];
        if (c == Cell.empty) continue;
        if (y != floor) {
          final j = index(x, floor);
          cells[j] = c;
          cells[i] = Cell.empty;
          for (final m in [kinds, placedAt, tags]) {
            final v = (m as Map).remove(i);
            if (v != null) m[j] = v;
          }
        }
        floor--;
      }
    }
  }

  // ── 물살 ──

  /// 모든 돌이 오른쪽으로 한 칸 밀린다. 벽(구멍·잠긴 칸·판 끝)에 닿은 돌은
  /// 그 구간의 왼쪽 끝으로 돌아온다. 옮겨 간 자리(원래 칸 → 새 칸)를 돌려준다.
  Map<int, int> tide() {
    final to = <int, int>{};
    for (var y = 0; y < height; y++) {
      var x = 0;
      while (x < width) {
        if (_block(x, y)) {
          x++;
          continue;
        }
        final from = x;
        while (x < width && !_block(x, y)) {
          x++;
        }
        for (var k = from; k < x; k++) {
          to[index(k, y)] = index(k + 1 < x ? k + 1 : from, y);
        }
      }
    }
    final old = List.of(cells);
    to.forEach((a, b) => cells[b] = old[a]);
    for (final m in <Map<int, Object>>[kinds, placedAt, tags]) {
      final o = Map.of(m);
      m.clear();
      o.forEach((i, v) => m[to[i] ?? i] = v);
    }
    return to;
  }

  Board copy() => Board._(width, height, List<Cell>.of(cells),
      Map<int, StoneKind>.of(kinds), Map.of(placedAt), Map.of(tags))
    ..wrapX = wrapX
    ..wrapY = wrapY
    ..gold = gold
    ..reserved = reserved
    ..icy = icy
    ..captured = captured
    ..rivalScale = rivalScale
    ..pointScale = pointScale;
}
