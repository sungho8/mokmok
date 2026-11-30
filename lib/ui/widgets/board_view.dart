import 'package:flutter/material.dart';

import '../../core/board.dart';
import '../../core/stones.dart';
import '../theme.dart';
import 'stone_view.dart';

/// 판 그리기. 줄에 속한 칸은 노랑(내 줄)·주황(라이벌 줄)으로 칠한다.
class BoardView extends StatelessWidget {
  const BoardView({
    super.key,
    required this.board,
    required this.width,
    this.mineLine = const {},
    this.rivalLine = const {},
    this.focus = const {},
    this.lastPlaced,
    this.lastRival = const [],
    this.lastBombed,
    this.onTap,
    this.enabled = true,
  });

  final Board board;
  final double width;
  final Set<int> mineLine;
  final Set<int> rivalLine;

  /// 정산 중 지금 계산하는 줄.
  final Set<int> focus;
  final int? lastPlaced;
  final List<int> lastRival;
  final int? lastBombed;
  final ValueChanged<int>? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    const pad = 10.0;
    final gap = board.width >= 7 ? 4.0 : 6.0;
    final cell = (width - pad * 2 - gap * (board.width - 1)) / board.width;
    return Container(
      width: width,
      padding: const EdgeInsets.all(pad),
      decoration: BoxDecoration(
          color: C.surface, borderRadius: BorderRadius.circular(16)),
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
                  _cell(board.index(x, y), cell),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(int i, double size) {
    final c = board.cells[i];
    if (c == Cell.hole) return SizedBox.square(dimension: size);
    if (c == Cell.lock) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: const Color(0xFFD1D5DB),
            borderRadius: BorderRadius.circular(8)),
        child: Icon(Icons.lock_rounded,
            size: size * 0.42, color: Colors.white),
      );
    }

    Color bg = C.cell;
    if (focus.contains(i)) {
      bg = c == Cell.rival ? C.rivalSoft : C.line;
    } else if (mineLine.contains(i)) {
      bg = C.line;
    } else if (rivalLine.contains(i)) {
      bg = C.rivalSoft;
    }

    Widget? stone;
    if (c == Cell.mine) {
      stone = StoneView(
          kind: board.kinds[i] ?? StoneKind.basic, size: size * 0.78, cut: bg);
    } else if (c == Cell.rival) {
      stone = StoneView(kind: StoneKind.basic, size: size * 0.78, rival: true);
    }

    final isNew = i == lastPlaced || lastRival.contains(i);
    if (stone != null && isNew) {
      stone = TweenAnimationBuilder<double>(
        key: ValueKey('pop-$i-${c.name}'),
        tween: Tween(begin: 0.3, end: 1),
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutBack,
        builder: (_, t, child) => Transform.scale(scale: t, child: child),
        child: stone,
      );
    }

    final focusScale = focus.contains(i) ? 1.08 : 1.0;
    final canTap = enabled && c == Cell.empty && onTap != null;
    return GestureDetector(
      onTap: canTap ? () => onTap!(i) : null,
      child: AnimatedScale(
        scale: focusScale,
        duration: const Duration(milliseconds: 160),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: i == lastBombed
                ? Border.all(color: C.rival, width: 2)
                : null,
          ),
          alignment: Alignment.center,
          child: stone,
        ),
      ),
    );
  }
}
