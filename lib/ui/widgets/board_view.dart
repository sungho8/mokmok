import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/board.dart';
import '../../core/hints.dart';
import '../../core/move_fx.dart';
import '../../core/relics.dart';
import '../../core/scoring.dart';
import '../../core/stones.dart';
import '../theme.dart';
import 'relic_view.dart';
import 'stone_view.dart';

part 'move_fx_paint.dart';

/// 줄 점수에 따른 연출 단계.
enum Heat { low, mid, high, epic }

Heat heatFor(int score) {
  if (score >= 40) return Heat.epic;
  if (score >= 15) return Heat.high;
  if (score >= 6) return Heat.mid;
  return Heat.low;
}

/// 단계별 이름 (정산 콜아웃 등).
String heatWord(Heat h) => switch (h) {
      Heat.low => '',
      Heat.mid => 'Nice!',
      Heat.high => 'Great!',
      Heat.epic => 'INSANE!!',
    };

/// 금빛 반짝임 (epic 단계). t 는 0..1 주기.
/// 진한 금색 ↔ 밝은 크림색을 오가며, s 가 낮을수록 흰색에 가깝다.
Color goldShimmer(double t, {double s = 0.75, double v = 1, double a = 1}) {
  final k = (sin(t * 2 * pi) + 1) / 2;
  final gold = Color.lerp(const Color(0xFFF59E0B), const Color(0xFFFFF1C2), k)!;
  final c = Color.lerp(Colors.white, gold, s.clamp(0.0, 1.0))!;
  final hsv = HSVColor.fromColor(c);
  return hsv.withValue((hsv.value * v).clamp(0.0, 1.0)).withAlpha(a).toColor();
}

String _keyOf(LineResult l) =>
    '${l.line.mine ? 'm' : 'r'}${l.line.cells.join(',')}';

/// 판 그리기.
/// - 줄은 돌 밑에 빛줄기(beam)로 이어 그린다. 점수가 높을수록 굵고 화려해진다.
///   low: 노란 줄 · mid: 숨 쉬는 글로우 · high: 금빛 반짝임 + 점수 배지 · epic: 진한 금빛 + 별가루
/// - 줄이 새로 생기거나 점수가 오르면 그 자리에서 터지는 연출(링 + 파티클 + 점수)이 나온다.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.board,
    required this.width,
    this.lines = const [],
    this.focusLine,
    this.focusProgress = 1,
    this.lastPlaced,
    this.lastRival = const [],
    this.lastBombed,
    this.onTap,
    this.onInspect,
    this.highlight = const {},
    this.canTapCell,
    this.enabled = true,
    this.bursts = true,
    this.badges = true,
    this.dark = false,
    this.dimOthers = false,
    this.hints = const {},
    this.gains = const {},
    this.showNumbers = false,
    this.fx,
    this.scoreAt = Offset.zero,
    this.guarded = const {},
    this.markBlocked = true,
  });

  final Board board;
  final double width;

  /// 점수가 나는 줄 (내 줄 + 라이벌 줄).
  final List<LineResult> lines;

  /// 정산 중 지금 계산하는 줄. focusProgress 만큼 빛줄기가 뻗어 나간다.
  final LineResult? focusLine;
  final double focusProgress;

  final int? lastPlaced;
  final List<int> lastRival;
  final int? lastBombed;
  final ValueChanged<int>? onTap;

  /// 돌이 있는 칸을 탭(또는 길게 누름)하면 돌 정보 보기.
  final ValueChanged<int>? onInspect;

  /// 돌 정보를 보는 동안 밝게 표시할 칸 (그 돌이 걸린 줄).
  final Set<int> highlight;

  /// 둘 수 있는 칸인지 (없으면 빈칸만). 다리돌·유령돌은 잠긴 칸·라이벌 돌도.
  final bool Function(int)? canTapCell;

  bool _tappable(int i) =>
      enabled &&
      onTap != null &&
      (canTapCell?.call(i) ?? board.cells[i] == Cell.empty);
  final bool enabled;

  /// 줄이 생길 때 터지는 연출.
  final bool bursts;

  /// high 이상 줄 끝에 점수 배지.
  final bool badges;

  /// 정산(밤 무대)용 어두운 판.
  final bool dark;

  /// focusLine 이 아닌 칸을 어둡게 (큰 줄 집중).
  final bool dimOthers;

  /// 고른 돌을 두면 효과가 나는 칸 (금색 = 바로 점수, 초록 = 자리 조건 맞음).
  final Map<int, CellHint> hints;

  /// 판 위 특수 돌이 지금 효과로 더하는(빼는) 점수.
  /// 평소에는 얇은 테두리만, [showNumbers]면 돌 아래 칩으로 숫자까지.
  final Map<int, int> gains;

  /// 돌 효과와 모든 줄의 점수를 숫자로 보여 준다 (점수 막대를 누르는 동안).
  final bool showNumbers;

  /// 방금 둔 수의 연출. id 가 바뀌면 처음부터 재생한다.
  final MoveFx? fx;

  /// 얻은 점수가 날아갈 곳 (판 왼쪽 위 기준).
  final Offset scoreAt;

  /// 폭탄이 지키는 칸 (라이벌이 바로 못 두는 자리).
  final Set<int> guarded;

  /// 둘 수 없는 빈칸에 × 를 그린다 (금수).
  final bool markBlocked;

  /// 판 위젯 안에서 칸 i 의 가운데 좌표와 칸 크기 (build 와 같은 계산).
  static (Offset, double) cellGeom(Board board, double width, int i) {
    final (pad, gap, cell) = metrics(board, width);
    final x = i % board.width, y = i ~/ board.width;
    return (
      Offset(
          pad + x * (cell + gap) + cell / 2, pad + y * (cell + gap) + cell / 2),
      cell
    );
  }

  /// 판 안쪽 여백 · 칸 사이 · 칸 크기. 큰 판일수록 여백을 줄여 칸을 키운다.
  static (double, double, double) metrics(Board board, double width) {
    final n = board.width;
    final pad = n >= 8 ? 6.0 : (n >= 7 ? 8.0 : 10.0);
    final gap = n >= 8 ? 2.0 : (n >= 7 ? 3.0 : 5.0);
    final cell = (width - pad * 2 - gap * (n - 1)) / n;
    return (pad, gap, cell);
  }

  /// 칸 안에서 돌이 차지하는 비율. 큰 판은 칸이 작아서 돌을 더 꽉 채운다.
  static double stoneRatio(Board board) => board.width >= 8 ? 0.88 : 0.82;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _Burst {
  _Burst(this.line, this.ctrl);
  final LineResult line;
  final AnimationController ctrl;
}

class _BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  late final AnimationController _loop;
  late final AnimationController _fx;
  final List<_Burst> _bursts = [];
  Map<String, int> _prev = {};

  @override
  void initState() {
    super.initState();
    _loop = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400));
    _fx = AnimationController(vsync: this, value: 1);
    _prev = {for (final l in widget.lines) _keyOf(l): l.total};
    _syncLoop();
  }

  bool get _needsLoop =>
      widget.focusLine != null ||
      widget.lines.any((l) => l.line.mine && heatFor(l.plain) != Heat.low);

  void _syncLoop() {
    if (_needsLoop && !_loop.isAnimating) {
      _loop.repeat();
    } else if (!_needsLoop && _loop.isAnimating) {
      _loop.stop();
    }
  }

  @override
  void didUpdateWidget(covariant BoardView old) {
    super.didUpdateWidget(old);
    final now = {for (final l in widget.lines) _keyOf(l): l.total};
    final fx = widget.fx;
    final played = fx != null && fx.id != old.fx?.id;
    if (played) {
      _fx.duration = Duration(milliseconds: fx.endAt + _fxTail);
      _fx.forward(from: 0);
    } else if (fx == null && old.fx != null) {
      _fx.value = 1;
    }
    if (widget.bursts) {
      for (final l in widget.lines) {
        // 이번 수의 결과는 _MoveOver 가 보여 준다. 폭탄으로 짧아진 라이벌 줄이
        // 새 줄처럼 터지는 것도 막는다.
        if (played) continue;
        final k = _keyOf(l);
        final before = _prev[k];
        if (before == null || l.total > before) _spawn(l);
      }
    }
    _prev = now;
    _syncLoop();
  }

  void _spawn(LineResult l) {
    final h = heatFor(l.plain);
    final ms = !l.line.mine
        ? 700
        : switch (h) {
            Heat.low => 750,
            Heat.mid => 900,
            Heat.high => 1100,
            Heat.epic => 1400,
          };
    final ctrl =
        AnimationController(vsync: this, duration: Duration(milliseconds: ms));
    final b = _Burst(l, ctrl);
    _bursts.add(b);
    ctrl.forward().whenComplete(() {
      if (!mounted) return;
      setState(() => _bursts.remove(b));
      ctrl.dispose();
    });
  }

  @override
  void dispose() {
    _loop.dispose();
    _fx.dispose();
    for (final b in _bursts) {
      b.ctrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final (pad, gap, cell) = BoardView.metrics(board, widget.width);
    final geo = _Geo(pad, gap, cell);
    final radius = board.width >= 8 ? 5.0 : 8.0;

    final fx = widget.fx;
    final fxKeys = {
      if (fx != null)
        for (final l in fx.lines) _keyOf(l)
    };
    double fxMs() =>
        fx == null ? 1e9 : _fx.value * (fx.endAt + _fxTail).toDouble();

    // 칸마다 가장 높은 줄 단계. 방금 생긴 줄은 빛이 지나간 칸부터.
    Map<int, Heat> heats(double ms) {
      final out = <int, Heat>{};
      for (final l in widget.lines) {
        if (!l.line.mine) continue;
        final h = heatFor(l.plain);
        final sweep = fxKeys.contains(_keyOf(l)) ? _sweep(ms) : 1.0;
        for (var k = 0; k < l.line.cells.length; k++) {
          if (sweep < 1 && sweep * l.line.cells.length <= k) break;
          final i = l.line.cells[k];
          final cur = out[i];
          if (cur == null || h.index > cur.index) out[i] = h;
        }
      }
      return out;
    }

    final rivalCells = <int>{};
    for (final l in widget.lines) {
      if (!l.line.mine) rivalCells.addAll(l.line.cells);
    }
    final focusCells = widget.focusLine?.line.cells.toSet() ?? const <int>{};
    final dimming = widget.dimOthers && widget.focusLine != null;

    Widget grid(Widget Function(int i) cellBuilder) => Padding(
          padding: EdgeInsets.all(pad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var y = 0; y < board.height; y++) ...[
                if (y > 0) SizedBox(height: gap),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var x = 0; x < board.width; x++) ...[
                      if (x > 0) SizedBox(width: gap),
                      cellBuilder(board.index(x, y)),
                    ],
                  ],
                ),
              ],
            ],
          ),
        );

    // 돌 층은 매 프레임 다시 그릴 필요가 없다.
    final stones = IgnorePointer(
      child: RepaintBoundary(
        child: grid((i) => _dim(dimming && !focusCells.contains(i),
            _stone(i, cell, focusCells.contains(i)))),
      ),
    );

    return AnimatedBuilder(
      animation: Listenable.merge([_loop, _fx, ..._bursts.map((b) => b.ctrl)]),
      child: stones,
      builder: (context, stonesLayer) {
        final t = _loop.value;
        final ms = fxMs();
        final heatOf = heats(ms);
        final playing = fx != null && _fx.isAnimating;
        final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        return Transform.translate(
            offset: playing && !still ? _shake(fx, ms) : Offset.zero,
            child: Container(
              width: widget.width,
              decoration: BoxDecoration(
                color: widget.dark ? BoardDark.board : C.surface,
                borderRadius: BorderRadius.circular(16),
                // 테두리는 폭을 줄이지 않도록 그림자로.
                boxShadow: widget.dark
                    ? const [BoxShadow(color: BoardDark.edge, spreadRadius: 1)]
                    : null,
              ),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  // 1) 칸 배경 + 탭
                  grid((i) => _dim(
                      dimming && !focusCells.contains(i),
                      _bg(i, cell, radius, heatOf[i], rivalCells.contains(i),
                          focusCells.contains(i), t))),
                  // 2) 빛줄기
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _BeamPainter(
                          board: board,
                          geo: geo,
                          lines: widget.lines,
                          focus: widget.focusLine,
                          focusProgress: widget.focusProgress,
                          dimOthers: dimming,
                          fresh: fxKeys,
                          freshProgress: _sweep(ms),
                          t: t,
                        ),
                      ),
                    ),
                  ),
                  if (playing)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                            painter: _MoveUnder(
                                board: board, geo: geo, fx: fx, ms: ms)),
                      ),
                    ),
                  // 3) 돌
                  // key: 연출 층이 끼고 빠져도 돌이 새로 만들어져 다시 떨어지지 않게.
                  KeyedSubtree(
                      key: const ValueKey('stones'), child: stonesLayer!),
                  // 4) 반짝이 · 배지 · 터지는 연출
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _FxPainter(
                          board: board,
                          geo: geo,
                          lines: widget.lines,
                          bursts: [
                            for (final b in _bursts) (b.line, b.ctrl.value)
                          ],
                          badges: widget.badges,
                          allBadges: widget.showNumbers,
                          t: t,
                        ),
                      ),
                    ),
                  ),
                  // 5) 방금 둔 수의 결과
                  if (playing)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _MoveOver(
                              board: board,
                              geo: geo,
                              fx: fx,
                              ms: ms,
                              scoreAt: widget.scoreAt),
                        ),
                      ),
                    ),
                ],
              ),
            ));
      },
    );
  }

  Widget _dim(bool on, Widget child) => AnimatedOpacity(
      opacity: on ? 0.28 : 1,
      duration: const Duration(milliseconds: 250),
      child: child);

  Widget _bg(int i, double size, double radius, Heat? heat, bool rival,
      bool focus, double t) {
    final board = widget.board;
    final c = board.cells[i];
    if (c == Cell.hole) return SizedBox.square(dimension: size);
    final gold = board.gold.contains(i);
    if (c == Cell.lock) {
      final can = widget._tappable(i);
      return GestureDetector(
        onTap: can ? () => widget.onTap!(i) : null,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              color: widget.dark
                  ? BoardDark.lock
                  : board.icy
                      ? const Color(0xFFBAE6FD)
                      : const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(radius),
              border: can
                  ? Border.all(color: C.primaryInk, width: 2)
                  : gold
                      ? Border.all(color: C.gold, width: 2)
                      : null),
          child: Icon(
              can
                  ? Icons.add_rounded
                  : board.icy
                      ? Icons.ac_unit_rounded
                      : Icons.lock_rounded,
              size: size * 0.42,
              color: widget.dark
                  ? BoardDark.board
                  : board.icy
                      ? const Color(0xFF0284C7)
                      : Colors.white),
        ),
      );
    }

    final dark = widget.dark;
    Color bg = dark ? BoardDark.cell : C.cell;
    if (heat != null) {
      bg = switch (heat) {
        Heat.low => const Color(0xFFFEF3C7),
        Heat.mid => const Color(0xFFFDE68A),
        Heat.high => Color.lerp(const Color(0xFFFCD34D),
            const Color(0xFFFFF7D6), (sin(t * pi * 2) + 1) / 2 * 0.5)!,
        Heat.epic => goldShimmer(t + i * 0.03, s: 0.28),
      };
    } else if (rival) {
      bg = dark ? BoardDark.rivalCell : C.rivalSoft;
    }
    if (gold && c == Cell.empty) {
      bg = dark ? const Color(0xFF4A3B12) : const Color(0xFFFDE68A);
    }
    if (focus && heat == null && c == Cell.mine) bg = C.line;
    if (focus && c == Cell.rival && dark) bg = BoardDark.rivalFocus;

    final canTap = widget._tappable(i);
    final guard = c == Cell.empty && widget.guarded.contains(i);
    if (guard) bg = C.primarySoft;
    final special = canTap && c != Cell.empty;
    final stone = c == Cell.mine || c == Cell.rival;
    final inspect = widget.enabled && stone ? widget.onInspect : null;
    final lit = widget.highlight.contains(i);
    if (lit) bg = Color.lerp(bg, C.line, 0.85)!;
    return GestureDetector(
      onTap: canTap
          ? () => widget.onTap!(i)
          : inspect == null
              ? null
              : () => inspect(i),
      onLongPress: inspect == null ? null : () => inspect(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
          border: lit
              ? Border.all(color: C.gold, width: 2)
              : special
                  ? Border.all(color: C.primaryInk, width: 2)
                  : guard
                      ? Border.all(color: C.primary, width: 2)
                      : i == widget.lastBombed
                          ? Border.all(color: C.rival, width: 2)
                          : gold
                              ? Border.all(color: C.gold, width: 2.5)
                              : null,
        ),
        child: guard
            ? Icon(Icons.shield_rounded, size: size * 0.5, color: C.primary)
            : gold && c == Cell.empty && !widget.hints.containsKey(i)
                ? Icon(Icons.star_rounded, size: size * 0.5, color: C.gold)
                : null,
      ),
    );
  }

  Widget _stone(int i, double size, bool focus) {
    final c = widget.board.cells[i];
    Widget? stone;
    if (c == Cell.mine) {
      stone = StoneView(
          kind: widget.board.kinds[i] ?? StoneKind.basic,
          size: size * BoardView.stoneRatio(widget.board),
          cut: widget.dark ? BoardDark.cell : C.cell);
    } else if (c == Cell.rival) {
      stone = StoneView(
          kind: StoneKind.basic,
          size: size * BoardView.stoneRatio(widget.board),
          rival: true);
    }
    if (stone == null) {
      // 금수 칸: 빈칸인데 둘 수 없으면 옅은 ×.
      final forbidden = widget.markBlocked &&
          c == Cell.empty &&
          widget.enabled &&
          widget.canTapCell != null &&
          !widget.canTapCell!(i);
      final hint = widget.enabled ? widget.hints[i] : null;
      return SizedBox.square(
        dimension: size,
        child: forbidden
            ? Icon(Icons.close_rounded,
                size: size * 0.5, color: C.rival.withValues(alpha: 0.45))
            : hint == null
                ? null
                : Center(child: _HintMark(hint: hint, size: size)),
      );
    }

    final rivalOrder = c == Cell.rival ? widget.lastRival.indexOf(i) : -1;
    final isNew = (c == Cell.mine && i == widget.lastPlaced) || rivalOrder >= 0;
    if (isNew && !widget.dark) {
      stone = _Drop(
        key: ValueKey('drop-$i-${c.name}'),
        size: size,
        rival: c == Cell.rival,
        order: widget.lastRival.length > 1 ? rivalOrder + 1 : 0,
        child: stone,
      );
    }
    final gain = c == Cell.mine ? widget.gains[i] : null;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          if (gain != null && !widget.dark)
            Container(
              width: size * 0.96,
              height: size * 0.96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: gain > 0 ? const Color(0xFFF59E0B) : C.rival,
                    width: 1.5),
              ),
            ),
          AnimatedScale(
            key: const ValueKey('stone'),
            scale: focus ? 1.12 : 1.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutBack,
            child: _FxStone(
                anim: _fx, fx: widget.fx, cell: i, size: size, child: stone),
          ),
          if (gain != null && widget.showNumbers)
            Positioned(
              bottom: -size * 0.1,
              child: _GainChip(gain: gain, size: size),
            ),
        ],
      ),
    );
  }
}

/// 돌을 고른 동안 빈칸에 뜨는 표시.
/// 금색 알약 = 여기 두면 이 돌 효과로 바로 붙는 점수, 초록 원 = 자리 조건이 맞는 칸.
class _HintMark extends StatelessWidget {
  const _HintMark({required this.hint, required this.size});
  final CellHint hint;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fs = max(10.0, size * 0.3);
    if (hint.fires) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: size * 0.08, vertical: 2),
        decoration: BoxDecoration(
          color: C.gold,
          borderRadius: BorderRadius.circular(size * 0.2),
          boxShadow: [
            BoxShadow(
                color: C.gold.withValues(alpha: 0.45), blurRadius: size * 0.2)
          ],
        ),
        child: Text(hint.label,
            maxLines: 1,
            style: TextStyle(
                fontFamily: 'Pretendard',
                fontSize: fs,
                height: 1.1,
                fontWeight: FontWeight.w800,
                color: C.onPrimary)),
      );
    }
    return Container(
      width: size * 0.7,
      height: size * 0.7,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: C.primary.withValues(alpha: 0.2),
        border: Border.all(color: C.primary, width: 1.5),
      ),
      child: hint.label.isEmpty
          ? null
          : FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Text(hint.label,
                    style: TextStyle(
                        fontFamily: 'Pretendard',
                        fontSize: fs * 0.9,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        color: C.primaryInk)),
              ),
            ),
    );
  }
}

/// 판 위 특수 돌 아래 칩: 지금 이 돌 효과로 더해지는(빠지는) 점수.
class _GainChip extends StatelessWidget {
  const _GainChip({required this.gain, required this.size});
  final int gain;
  final double size;

  @override
  Widget build(BuildContext context) {
    final up = gain > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: up ? C.gold : C.rival,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white, width: 1.2),
      ),
      child: Text(up ? '+$gain' : '−${-gain}',
          maxLines: 1,
          style: TextStyle(
              fontFamily: 'Pretendard',
              fontSize: max(9.0, size * 0.24),
              height: 1.1,
              fontWeight: FontWeight.w800,
              color: up ? C.onPrimary : Colors.white)),
    );
  }
}

/// 막 놓인 돌: 위에서 떨어져 눌렸다 펴지고 물결 고리가 한 번 퍼진다.
/// 라이벌 돌은 내 다음 수까지 점선 고리(+ 여러 개면 순번)가 남는다.
class _Drop extends StatelessWidget {
  const _Drop({
    super.key,
    required this.size,
    required this.rival,
    required this.order,
    required this.child,
  });
  final double size;
  final bool rival;
  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ink = rival ? C.rivalInk : C.primaryInk;
    final ring = rival ? C.rival : C.primary;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      builder: (_, t, stone) {
        // 0~0.35 떨어짐 · 0.35~0.55 눌림 · 0.55~1 펴짐
        double dy = 0, sx = 1, sy = 1, op = 1;
        if (t < 0.35) {
          final e = Curves.easeIn.transform(t / 0.35);
          dy = -size * 0.75 * (1 - e);
          sx = sy = 1.18 - 0.08 * e;
          op = (t / 0.12).clamp(0.0, 1.0);
        } else if (t < 0.55) {
          final e = (t - 0.35) / 0.2;
          sx = 1.1 + 0.08 * sin(e * pi);
          sy = 1.1 - 0.32 * sin(e * pi);
          if (e > 0.5) {
            sx = 1 + 0.18 * (1 - e);
            sy = 1 - 0.1 * (1 - e);
          }
        } else {
          final e = Curves.easeOutBack.transform((t - 0.55) / 0.45);
          sx = 1.02 - 0.02 * e;
          sy = 0.96 + 0.04 * e;
        }
        final rt = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (rt > 0 && rt < 1)
              Positioned.fill(
                child: OverflowBox(
                  maxWidth: size * 2,
                  maxHeight: size * 2,
                  child: Container(
                    width: size * (0.8 + 1.0 * rt),
                    height: size * (0.8 + 1.0 * rt),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: ring.withValues(alpha: 1 - rt), width: 3),
                    ),
                  ),
                ),
              ),
            if (rival)
              Opacity(
                opacity: ((t - 0.5) / 0.5).clamp(0.0, 1.0),
                child: CustomPaint(
                  size: Size.square(size * 0.98),
                  painter: _DashRing(ink),
                ),
              ),
            Opacity(
              opacity: op,
              child: Transform.translate(
                offset: Offset(0, dy),
                child: Transform(
                  alignment: Alignment.bottomCenter,
                  transform: Matrix4.diagonal3Values(sx, sy, 1),
                  child: stone,
                ),
              ),
            ),
            if (order > 0)
              Positioned(
                right: -size * 0.12,
                top: -size * 0.14,
                child: Transform.scale(
                  scale: ((t - 0.35) / 0.25).clamp(0.0, 1.0),
                  child: Container(
                    width: max(16, size * 0.42),
                    height: max(16, size * 0.42),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: ink,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: Text('$order',
                        style: TextStyle(
                            fontSize: max(10, size * 0.24),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1)),
                  ),
                ),
              ),
          ],
        );
      },
      child: child,
    );
  }
}

class _DashRing extends CustomPainter {
  _DashRing(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final r = size.width / 2;
    final c = Offset(r, r);
    const n = 12;
    for (var k = 0; k < n; k++) {
      final a = k * 2 * pi / n;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), a,
          2 * pi / n * 0.55, false, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DashRing old) => old.color != color;
}

/// 어두운 판(정산 밤 무대) 색.
class BoardDark {
  static const board = Color(0xFF0F1830);
  static const edge = Color(0xFF22304F);
  static const cell = Color(0xFF18233D);
  static const lock = Color(0xFF2A3550);
  static const rivalCell = Color(0xFF4A2A17);
  static const rivalFocus = Color(0xFF7C3A12);
}

/// 칸 좌표 → 화면 좌표.
class _Geo {
  const _Geo(this.pad, this.gap, this.cell);
  final double pad;
  final double gap;
  final double cell;

  Offset center(Board b, int i) => Offset(
        pad + b.xOf(i) * (cell + gap) + cell / 2,
        pad + b.yOf(i) * (cell + gap) + cell / 2,
      );
}

/// 줄 양 끝 화면 좌표. 이어진 판에서 끊겨 보이는 줄은 가장 긴 조각만 잇는다.
(Offset, Offset) _ends(Board b, _Geo g, LineResult l) {
  final cells = l.line.cells;
  var bestS = 0, bestE = 0, s = 0;
  for (var k = 1; k <= cells.length; k++) {
    final cut = k == cells.length ||
        (b.xOf(cells[k]) - b.xOf(cells[k - 1])).abs() > 1 ||
        (b.yOf(cells[k]) - b.yOf(cells[k - 1])).abs() > 1;
    if (!cut) continue;
    if (k - 1 - s > bestE - bestS) {
      bestS = s;
      bestE = k - 1;
    }
    s = k;
  }
  return (g.center(b, cells[bestS]), g.center(b, cells[bestE]));
}

/// 돌 밑에 깔리는 빛줄기.
class _BeamPainter extends CustomPainter {
  _BeamPainter({
    required this.board,
    required this.geo,
    required this.lines,
    required this.focus,
    required this.focusProgress,
    required this.t,
    this.dimOthers = false,
    this.fresh = const {},
    this.freshProgress = 1,
  });

  /// 방금 생긴 줄과 그 빛줄기가 뻗은 정도.
  final Set<String> fresh;
  final double freshProgress;

  final Board board;
  final _Geo geo;
  final List<LineResult> lines;
  final LineResult? focus;
  final double focusProgress;
  final double t;
  final bool dimOthers;

  @override
  void paint(Canvas canvas, Size size) {
    // 낮은 단계부터 그려서 화려한 줄이 위로 오게.
    final sorted = [...lines]..sort((a, b) =>
        (a.line.mine ? a.total : -1).compareTo(b.line.mine ? b.total : -1));
    // 큰 줄 집중 중이면 다른 줄 빛줄기는 어둡게.
    if (dimOthers) {
      canvas.saveLayer(Offset.zero & size,
          Paint()..color = const Color.fromRGBO(0, 0, 0, 0.25));
    }
    for (final l in sorted) {
      final isFocus = focus != null && _keyOf(l) == _keyOf(focus!);
      if (isFocus) continue;
      _beam(canvas, l, fresh.contains(_keyOf(l)) ? freshProgress : 1, false);
    }
    if (dimOthers) canvas.restore();
    for (final l in sorted) {
      final isFocus = focus != null && _keyOf(l) == _keyOf(focus!);
      if (isFocus) _beam(canvas, l, focusProgress, true);
    }
    if (focus != null && !lines.any((l) => _keyOf(l) == _keyOf(focus!))) {
      _beam(canvas, focus!, focusProgress, true);
    }
  }

  void _beam(Canvas canvas, LineResult l, double progress, bool isFocus) {
    if (progress <= 0) return;
    var (a, b) = _ends(board, geo, l);
    b = Offset.lerp(a, b, progress.clamp(0.0, 1.0))!;
    final s = geo.cell;
    final cap = StrokeCap.round;

    if (!l.line.mine) {
      canvas.drawLine(
          a,
          b,
          Paint()
            ..color = C.rival.withValues(alpha: isFocus ? 0.75 : 0.4)
            ..strokeWidth = s * (isFocus ? 0.42 : 0.3)
            ..strokeCap = cap);
      return;
    }

    final h = heatFor(l.plain);
    final pulse = (sin(t * pi * 2) + 1) / 2; // 0..1
    final boost = isFocus ? 1.25 : 1.0;

    switch (h) {
      case Heat.low:
        canvas.drawLine(
            a,
            b,
            Paint()
              ..color = const Color(0xFFFCD34D).withValues(alpha: 0.7)
              ..strokeWidth = s * 0.3 * boost
              ..strokeCap = cap);
      case Heat.mid:
        canvas.drawLine(
            a,
            b,
            Paint()
              ..color = C.gold.withValues(alpha: 0.35 + 0.35 * pulse)
              ..strokeWidth = s * 0.62 * boost
              ..strokeCap = cap
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.14));
        canvas.drawLine(
            a,
            b,
            Paint()
              ..color = const Color(0xFFF59E0B)
              ..strokeWidth = s * 0.3 * boost
              ..strokeCap = cap);
      case Heat.high:
        canvas.drawLine(
            a,
            b,
            Paint()
              ..color =
                  const Color(0xFFF59E0B).withValues(alpha: 0.45 + 0.35 * pulse)
              ..strokeWidth = s * 0.85 * boost
              ..strokeCap = cap
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.22));
        // 금빛 띠 위로 흰 하이라이트가 흘러간다.
        final dir = b - a;
        final len = max(dir.distance, 1.0);
        final u = dir / len;
        final shift = ((t * 2) % 1) * (len + s * 2) - s;
        final hl = a + u * shift;
        canvas.drawLine(
            a,
            b,
            Paint()
              ..shader = ui.Gradient.linear(
                hl - u * s * 1.2,
                hl + u * s * 1.2,
                const [Color(0xFFF59E0B), Color(0xFFFFFBEB), Color(0xFFF59E0B)],
                const [0, 0.5, 1],
                TileMode.clamp,
              )
              ..strokeWidth = s * 0.36 * boost
              ..strokeCap = cap);
      case Heat.epic:
        canvas.drawLine(
            a,
            b,
            Paint()
              ..color = goldShimmer(t * 2, s: 0.8)
                  .withValues(alpha: 0.55 + 0.3 * pulse)
              ..strokeWidth = s * 1.05 * boost
              ..strokeCap = cap
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.3));
        final colors = [
          for (var k = 0; k < 7; k++) goldShimmer(t * 1.5 + k / 6)
        ];
        canvas.drawLine(
            a,
            b,
            Paint()
              ..shader = ui.Gradient.linear(
                  a,
                  b == a ? a + const Offset(1, 0) : b,
                  colors,
                  [for (var k = 0; k < 7; k++) k / 6],
                  TileMode.mirror)
              ..strokeWidth = s * 0.42 * boost
              ..strokeCap = cap);
        canvas.drawLine(
            a,
            b,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.55)
              ..strokeWidth = s * 0.1
              ..strokeCap = cap);
    }
  }

  @override
  bool shouldRepaint(covariant _BeamPainter old) => true;
}

Path _starPath(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy - r)
  ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
  ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
  ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
  ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
  ..close();

/// 돌 위에 올라가는 반짝이 · 점수 배지 · 터지는 연출.
class _FxPainter extends CustomPainter {
  _FxPainter({
    required this.board,
    required this.geo,
    required this.lines,
    required this.bursts,
    required this.badges,
    required this.t,
    this.allBadges = false,
  });

  /// 낮은 줄과 라이벌 줄까지 모두 배지로.
  final bool allBadges;

  final Board board;
  final _Geo geo;
  final List<LineResult> lines;
  final List<(LineResult, double)> bursts;
  final bool badges;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final s = geo.cell;
    for (final l in lines) {
      final h = heatFor(l.plain);
      final big = l.line.mine && (h == Heat.high || h == Heat.epic);
      if (big) _sparkles(canvas, l, h);
      if (allBadges || badges && big) _badge(canvas, l, h);
    }
    for (final (l, p) in bursts) {
      _burst(canvas, l, p, s);
    }
  }

  void _sparkles(Canvas canvas, LineResult l, Heat h) {
    final (a, b) = _ends(board, geo, l);
    final s = geo.cell;
    final n = h == Heat.epic ? 9 : 5;
    final rng = Random(l.line.cells.first * 31 + l.line.cells.last);
    for (var k = 0; k < n; k++) {
      final phase = rng.nextDouble();
      final along = rng.nextDouble();
      final side = (rng.nextDouble() - 0.5) * s * 0.9;
      final local = ((t * (h == Heat.epic ? 3 : 2) + phase) % 1);
      final tw = sin(local * pi); // 0→1→0
      if (tw <= 0.05) continue;
      final dir = b - a;
      final normal = dir.distance == 0
          ? const Offset(0, 1)
          : Offset(-dir.dy, dir.dx) / dir.distance;
      final p = Offset.lerp(a, b, along)! + normal * side;
      final color = h == Heat.epic ? goldShimmer(phase + t) : Colors.white;
      _star(canvas, p, s * (0.12 + 0.14 * tw), color.withValues(alpha: tw));
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    canvas.drawPath(_starPath(c, r), Paint()..color = color);
  }

  void _badge(Canvas canvas, LineResult l, Heat h) {
    final (a, b) = _ends(board, geo, l);
    final s = geo.cell;
    // 오른쪽·위쪽에 있는 끝에 붙인다.
    final end = (b.dx + -b.dy) >= (a.dx + -a.dy) ? b : a;
    final pos = end + Offset(s * 0.38, -s * 0.38);
    final tp = TextPainter(
      text: TextSpan(
        text: l.line.mine ? '${l.total}' : '−${l.total}',
        style: TextStyle(
          fontFamily: 'Pretendard',
          fontWeight: FontWeight.w800,
          fontSize: max(10.0, s * 0.3),
          color: !l.line.mine || h == Heat.epic
              ? Colors.white
              : const Color(0xFF78350F),
          fontFeatures: tabular,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final w = tp.width + 10, ht = tp.height + 4;
    final scale = 1 + 0.06 * sin(t * pi * 4);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(scale);
    final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w, height: ht),
        Radius.circular(ht / 2));
    final fill = Paint();
    if (!l.line.mine) {
      fill.color = C.rivalInk;
    } else if (h == Heat.epic) {
      fill.shader = ui.Gradient.linear(
          Offset(-w / 2, 0),
          Offset(w / 2, 0),
          [goldShimmer(t), goldShimmer(t + 0.33), goldShimmer(t + 0.66)],
          const [0, 0.5, 1]);
    } else {
      fill.color = C.gold;
    }
    canvas.drawRRect(rect.shift(const Offset(0, 1.5)),
        Paint()..color = Colors.black.withValues(alpha: 0.12));
    canvas.drawRRect(rect, fill);
    canvas.drawRRect(
        rect,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  void _burst(Canvas canvas, LineResult l, double p, double s) {
    final (a, b) = _ends(board, geo, l);
    final c = Offset.lerp(a, b, 0.5)!;
    final mine = l.line.mine;
    final h = heatFor(l.plain);
    final power = !mine ? 0.7 : 1.0 + h.index * 0.45;
    final base = !mine
        ? C.rival
        : switch (h) {
            Heat.low => const Color(0xFFF59E0B),
            Heat.mid => const Color(0xFFF59E0B),
            Heat.high => C.gold,
            Heat.epic => goldShimmer(p * 2),
          };
    final ease = Curves.easeOutCubic.transform(p);
    final fade = (1 - p).clamp(0.0, 1.0);

    // 줄 전체가 번쩍
    if (p < 0.35) {
      final f = 1 - p / 0.35;
      canvas.drawLine(
          a,
          b,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.8 * f)
            ..strokeWidth = s * 0.5
            ..strokeCap = StrokeCap.round
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.15));
    }

    // 링
    canvas.drawCircle(
        c,
        s * (0.4 + 1.6 * power * ease),
        Paint()
          ..color = base.withValues(alpha: 0.8 * fade)
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.12 * fade + 1);

    // 파티클
    final n = !mine ? 6 : 8 + h.index * 6;
    final rng = Random(l.line.cells.first * 7 + l.total);
    for (var k = 0; k < n; k++) {
      final ang = rng.nextDouble() * pi * 2;
      final dist = s * (0.8 + rng.nextDouble() * 1.6) * power * ease;
      final pos =
          c + Offset(cos(ang), sin(ang)) * dist + Offset(0, s * 0.6 * p * p);
      final col = h == Heat.epic && mine ? goldShimmer(k / n + p) : base;
      final r = s * (0.06 + rng.nextDouble() * 0.08) * (1 - p * 0.5);
      if (k.isEven) {
        canvas.drawCircle(pos, r, Paint()..color = col.withValues(alpha: fade));
      } else {
        _star(canvas, pos, r * 1.8, col.withValues(alpha: fade));
      }
    }

    // 떠오르는 점수
    final rise = s * (0.3 + 1.1 * ease);
    final pop = p < 0.2 ? Curves.easeOutBack.transform(p / 0.2) : 1.0;
    final tp = TextPainter(
      text: TextSpan(
        text: mine ? '+${l.total}' : '−${l.total}',
        style: TextStyle(
          fontFamily: 'Pretendard',
          fontWeight: FontWeight.w800,
          fontSize: max(14.0, s * (0.42 + h.index * 0.1)) * (mine ? 1.0 : 0.85),
          color: (mine
                  ? (h == Heat.epic
                      ? goldShimmer(p * 2, v: 0.85)
                      : const Color(0xFFB45309))
                  : C.rivalInk)
              .withValues(alpha: fade),
          shadows: [
            Shadow(
                color: Colors.white.withValues(alpha: fade),
                blurRadius: 0,
                offset: const Offset(0, 0)),
            Shadow(color: Colors.white.withValues(alpha: fade), blurRadius: 6),
          ],
          fontFeatures: tabular,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(c.dx, c.dy - rise);
    canvas.scale(pop);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _FxPainter old) => true;
}
