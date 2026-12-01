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
          Text('스테이지 고르기', style: ts(15, w: FontWeight.w800)),
          const SizedBox(height: 8),
          Row(children: [
            for (var i = 0; i < stageDefs.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: _stageTile(i)),
            ],
          ]),
        ],
      ),
    );
  }

  Widget _stageTile(int i) {
    final def = stageDefs[i];
    final open = c.isStageOpen(i);
    final cleared = i < c.progress.maxCleared;
    final target = targetFor(def, c.progress.rank);
    return Opacity(
      opacity: open ? 1 : 0.5,
      child: Material(
        color: open ? C.primary : C.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: open ? () => c.startStage(i) : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text('${def.number}',
                      style: ts(24,
                          w: FontWeight.w800, c: open ? C.onPrimary : C.muted)),
                  const Spacer(),
                  if (!open)
                    const Icon(Icons.lock_rounded, size: 18, color: C.muted)
                  else if (cleared)
                    const Icon(Icons.check_circle_rounded,
                        size: 18, color: C.onPrimary),
                ]),
                const SizedBox(height: 6),
                Text(def.shapeLabel,
                    style: ts(14, c: open ? C.onPrimary : C.muted)),
                const SizedBox(height: 2),
                Text(open ? '목표 $target' : '${def.number - 1} 클리어 시',
                    style: ts(12,
                        w: FontWeight.w400, c: open ? C.onPrimary : C.muted)),
              ],
            ),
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
