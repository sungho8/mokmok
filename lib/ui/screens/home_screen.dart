import 'package:flutter/material.dart';

import '../../core/run.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/stone_view.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = c.progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Pill('${rankLabel(p.rank)} · ${p.runsCleared}판 클리어',
                bg: C.primarySoft, fg: C.primaryInk),
            const Spacer(),
            const FxToggles(),
          ]),
          const Spacer(flex: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: const [
              StoneView(kind: StoneKind.basic, size: 34, rival: true),
              SizedBox(width: 8),
              StoneView(kind: StoneKind.mult, size: 68),
              SizedBox(width: 8),
              StoneView(kind: StoneKind.basic, size: 34),
            ],
          ),
          const SizedBox(height: 20),
          Text('목목',
              textAlign: TextAlign.center,
              style: ts(56, w: FontWeight.w800, h: 1)),
          const SizedBox(height: 8),
          Text('오목 퍼즐 로그라이크',
              textAlign: TextAlign.center,
              style: ts(15, w: FontWeight.w400, c: C.muted)),
          const SizedBox(height: 36),
          Row(children: [
            Expanded(
                child:
                    _stat('최고 점수', p.bestScore == 0 ? '-' : '${p.bestScore}')),
            const SizedBox(width: 8),
            Expanded(
                child:
                    _stat('해금한 돌', '${p.pool.length} / ${p.totalStoneKinds}')),
          ]),
          const SizedBox(height: 16),
          _howTo(),
          const Spacer(flex: 3),
          Row(children: [
            Text('스테이지 고르기', style: ts(15, w: FontWeight.w800)),
            const Spacer(),
            const Icon(Icons.star_rounded, size: 16, color: C.gold),
            const SizedBox(width: 2),
            Text('${p.totalStars(stageDefs.length)} / ${stageDefs.length * 3}',
                style: ts(13, w: FontWeight.w700)),
            Text(
                ' · ${p.maxCleared.clamp(0, stageDefs.length)} / ${stageDefs.length} 클리어',
                style: ts(13, w: FontWeight.w400, c: C.muted)),
          ]),
          const SizedBox(height: 8),
          for (var row = 0; row < stageDefs.length; row += 5) ...[
            if (row > 0) const SizedBox(height: 6),
            Row(children: [
              for (var i = row; i < row + 5; i++) ...[
                if (i > row) const SizedBox(width: 6),
                Expanded(
                    child: i < stageDefs.length
                        ? _stageTile(i)
                        : const SizedBox.shrink()),
              ],
            ]),
          ],
        ],
      ),
    );
  }

  Widget _stageTile(int i) {
    final def = stageDefs[i];
    final open = c.isStageOpen(i);
    final cleared = i < c.progress.maxCleared;
    final stars = c.progress.starsOf(def.number);
    final current = open && !cleared;
    final bg = current
        ? C.primary
        : cleared
            ? C.primarySoft
            : C.surface;
    final fg = current
        ? C.onPrimary
        : cleared
            ? C.primaryInk
            : C.muted;
    return Opacity(
      opacity: open ? 1 : 0.55,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: open ? () => c.startStage(i) : null,
          child: Container(
            height: 50,
            decoration: def.boss
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: C.rival, width: 2))
                : null,
            child: Stack(children: [
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${def.number}',
                      style: ts(18, w: FontWeight.w800, c: fg, h: 1.15)),
                  if (cleared)
                    Semantics(
                      label: '별 $stars개',
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        for (var k = 0; k < 3; k++)
                          Icon(Icons.star_rounded,
                              size: 14,
                              color: k < stars
                                  ? const Color(0xFFF59E0B)
                                  : C.primaryInk.withValues(alpha: 0.18)),
                      ]),
                    ),
                ]),
              ),
              Positioned(
                right: 4,
                top: 3,
                child: !open
                    ? const Icon(Icons.lock_rounded, size: 11, color: C.muted)
                    : const SizedBox.shrink(),
              ),
              if (def.boss)
                const Positioned(
                  left: 4,
                  top: 3,
                  child: Icon(Icons.local_fire_department_rounded,
                      size: 12, color: C.rival),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, String value) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: C.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: ts(12, w: FontWeight.w400, c: C.muted)),
            const SizedBox(height: 4),
            Text(value, style: ts(19, w: FontWeight.w800)),
          ],
        ),
      );

  Widget _howTo() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            border: Border.all(color: C.border),
            borderRadius: BorderRadius.circular(14)),
        child: Text(
          '매 턴 돌 3개 중 하나를 골라 두세요. 판이 가득 차면 3목 이상 줄마다 점수가 터져요. '
          '3목 3점 · 4목 4점 · 5목 10점. 라이벌 줄은 빼고, 목표 점수를 넘기면 통과! '
          '5수마다 유물을 골라 이번 판을 키워 보세요.',
          style: ts(13, w: FontWeight.w400, c: C.muted, h: 1.5),
        ),
      );
}
