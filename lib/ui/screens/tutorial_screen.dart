import 'package:flutter/material.dart';

import '../../core/board.dart';
import '../../core/lang.dart';
import '../../core/scoring.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../../services/sfx.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';
import '../widgets/mok_character.dart';
import '../widgets/stone_view.dart';

/// 한 단계: 목목이 말 + 눌러야 하는 칸 (없으면 '다음' 버튼).
class _Step {
  const _Step(this.text,
      {this.cell,
      this.kind = StoneKind.basic,
      this.mood = MokMood.happy,
      this.rival});
  final String text;
  final (int, int)? cell;
  final StoneKind kind;
  final MokMood mood;

  /// 이 단계를 마치면 라이벌이 두는 칸.
  final (int, int)? rival;
}

/// 첫 판 안내. 5×5 판에 직접 두면서 줄 → 특수 돌 → 라이벌 → 목표를 배운다.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, required this.c});
  final GameController c;

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final Board b = Board.square(5);
  int at = 0;
  int? lastPlaced;
  List<int> lastRival = const [];
  bool busy = false;

  late final steps = [
    _Step(
        L('안녕, 난 목목이야! 반짝이는 칸을 눌러 돌을 놓아 봐.',
            "Hi, I'm Mok! Tap the glowing cell to place a stone."),
        cell: (1, 1),
        rival: (3, 3)),
    _Step(
        L('좋아! 한 줄로 이어 볼까? 옆에 하나 더.',
            'Nice! Now start a row. One more next to it.'),
        cell: (2, 1),
        rival: (2, 3)),
    _Step(
        L('세 개가 이어지면 줄이 돼서 점수가 나. 완성해 봐!',
            'Three in a row makes a line and scores. Finish it!'),
        cell: (3, 1),
        mood: MokMood.joy),
    _Step(
        L('특수 돌은 줄 점수를 키워 줘. ×2 돌로 4목을 만들어 봐.',
            'Special stones boost a line. Make four with the ×2 stone.'),
        cell: (0, 1),
        kind: StoneKind.mult,
        rival: (1, 3)),
    _Step(
        L('앗, 라이벌도 줄을 만들었어. 라이벌 줄은 내 점수에서 빠져. 더 길어지기 전에 막자!',
            "Uh-oh, the rival made a line. It's subtracted from your score. Block it before it grows!"),
        cell: (0, 3),
        mood: MokMood.worry),
    _Step(
        L('잘했어! 판이 가득 차면 정산해서, 목표 점수를 넘기면 통과야. 이제 진짜 판으로 가자!',
            'Great! When the board fills up, scores are tallied. Beat the goal to clear it. Ready for a real board?'),
        mood: MokMood.joy),
  ];

  _Step get step => steps[at];

  Future<void> _tap(int i) async {
    final (x, y) = step.cell!;
    if (busy || i != b.index(x, y)) return;
    final s = step;
    setState(() {
      busy = true;
      b.takeAsMine(i, s.kind, at + 1);
      lastPlaced = i;
      lastRival = const [];
    });
    Fx.I.play(Snd.place);
    if (Scorer.findLines(b, Cell.mine).any((l) => l.cells.contains(i))) {
      Fx.I.play(Snd.line(at));
      Fx.I.buzz(Buzz.light);
    }
    final r = s.rival;
    if (r != null) {
      await Future<void>.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() {
        final j = b.index(r.$1, r.$2);
        b.cells[j] = Cell.rival;
        lastRival = [j];
      });
      Fx.I.play(Snd.rival, volume: 0.8);
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      busy = false;
      at++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = Scorer.score(b, const {});
    final cell = busy ? null : step.cell;
    return LayoutBuilder(builder: (context, box) {
      final boardW =
          (box.maxWidth - 40).clamp(200.0, box.maxHeight * 0.46).toDouble();
      return FillScroll(
        minHeight: 560,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Column(children: [
            Row(children: [
              for (var k = 0; k < steps.length; k++)
                Expanded(
                  child: Container(
                    height: 5,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                        color: k <= at ? C.primary : C.border,
                        borderRadius: BorderRadius.circular(3)),
                  ),
                ),
              TextButton(
                  onPressed: widget.c.finishTutorial,
                  child: Text(L('건너뛰기', 'Skip'), style: ts(14, c: C.muted))),
            ]),
            const Spacer(),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              MokBuddy(size: 92, mood: step.mood),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Container(
                    key: ValueKey(at),
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
                    decoration: const BoxDecoration(
                        color: C.surface,
                        borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(18),
                            topRight: Radius.circular(18),
                            bottomRight: Radius.circular(18),
                            bottomLeft: Radius.circular(4))),
                    child: Text(step.text,
                        style: ts(16, w: FontWeight.w700, h: 1.45)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 18),
            Stack(children: [
              BoardView(
                board: b,
                width: boardW,
                lines: [...r.mine, ...r.rival],
                lastPlaced: lastPlaced,
                lastRival: lastRival,
                markBlocked: false,
                enabled: !busy && cell != null,
                canTapCell: (i) =>
                    cell != null && i == b.index(cell.$1, cell.$2),
                onTap: _tap,
              ),
              if (cell != null)
                _Glow(BoardView.cellGeom(b, boardW, b.index(cell.$1, cell.$2))),
            ]),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(L('점수 ', 'Score '), style: ts(15, c: C.muted)),
              Text('${r.total}',
                  style: ts(28,
                      w: FontWeight.w800,
                      c: r.total > 0 ? C.primaryInk : C.text)),
              if (step.kind != StoneKind.basic) ...[
                const SizedBox(width: 18),
                StoneView(kind: step.kind, size: 34, cut: C.bg),
                const SizedBox(width: 8),
                Text(L('이 돌을 놓아요', 'Place this stone'), style: ts(14)),
              ],
            ]),
            const Spacer(),
            if (step.cell == null)
              BigButton(
                  label: L('시작하기', "Let's play"),
                  icon: Icons.play_arrow_rounded,
                  onTap: widget.c.finishTutorial)
            else
              const SizedBox(height: 56),
          ]),
        ),
      );
    });
  }
}

/// 눌러야 하는 칸 위에서 숨 쉬는 테두리.
class _Glow extends StatefulWidget {
  const _Glow(this.geom);
  final (Offset, double) geom;

  @override
  State<_Glow> createState() => _GlowState();
}

class _GlowState extends State<_Glow> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (c, size) = widget.geom;
    return Positioned(
      left: c.dx - size / 2,
      top: c.dy - size / 2,
      width: size,
      height: size,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _t,
          builder: (_, __) => Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              color: C.primary.withValues(alpha: 0.12 + 0.16 * _t.value),
              border: Border.all(
                  color: C.primary.withValues(alpha: 0.6 + 0.4 * _t.value),
                  width: 3),
            ),
          ),
        ),
      ),
    );
  }
}
