import 'package:flutter/material.dart';

import '../../core/run.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/stone_view.dart';

/// 런 종료. "한 판만 더"를 위해 다시 하기를 가장 크게, 아쉬움(부족한 점수)과
/// 다음 해금을 같이 보여 준다.
class RunEndScreen extends StatelessWidget {
  const RunEndScreen({super.key, required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = c.progress;
    final r = c.result!;
    final s = c.stage!;
    final cleared = c.runCleared;
    final next = p.nextUnlock;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Center(
            child: PopIn(
              from: 0.3,
              child: StoneView(
                  kind: cleared ? StoneKind.mult : StoneKind.basic, size: 64),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            cleared ? '런 클리어!' : '스테이지 ${s.def.number}에서 멈췄어요',
            textAlign: TextAlign.center,
            style: ts(26, w: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            cleared
                ? (c.rankedUp
                    ? '${rankLabel(p.rank + 1)} → ${rankLabel(p.rank)} 승급! 목표 점수가 올라가요'
                    : '최고 급수예요')
                : '${s.def.shapeLabel} · ${s.def.boardLabel}',
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w400, c: C.muted),
          ),
          const SizedBox(height: 20),
          if (!cleared)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: C.surface, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('라운드 점수',
                          style: ts(12, w: FontWeight.w400, c: C.muted)),
                      const SizedBox(height: 2),
                      Text.rich(TextSpan(children: [
                        TextSpan(
                            text: '${r.total}',
                            style: ts(30, w: FontWeight.w800)),
                        TextSpan(
                            text: ' / ${s.target}', style: ts(17, c: C.muted)),
                      ])),
                    ],
                  ),
                  const Spacer(),
                  Text('${c.endShortfall}점 부족',
                      style: ts(15, w: FontWeight.w800, c: C.danger)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _stat('${c.runFives}', '만든 5목')),
            const SizedBox(width: 8),
            Expanded(child: _stat('${c.runBestLine}', '최고 줄 점수')),
            const SizedBox(width: 8),
            Expanded(child: _stat('${c.run!.relics.length}', '모은 유물')),
          ]),
          const SizedBox(height: 8),
          if (c.newlyUnlocked != null)
            _unlock(c.newlyUnlocked!, '새 돌 해금!', '다음 런부터 상점에 나와요')
          else if (next != null)
            _unlock(next, '다음 런을 끝내면 해금', stoneDefs[next]!.effect,
                locked: true),
          const Spacer(),
          BigButton(
              label: cleared ? '다음 급수 도전' : '바로 다시 하기',
              icon: Icons.replay_rounded,
              onTap: c.startRun),
          const SizedBox(height: 8),
          BigButton(label: '홈으로', primary: false, height: 52, onTap: c.goHome),
        ],
      ),
    );
  }

  Widget _stat(String v, String label) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
            color: C.surface, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Text(v, style: ts(20, w: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: ts(12, w: FontWeight.w400, c: C.muted)),
        ]),
      );

  Widget _unlock(StoneKind kind, String title, String sub,
          {bool locked = false}) =>
      PopIn(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: locked ? Colors.white : C.primarySoft,
            border: Border.all(color: locked ? C.border : C.primarySoft),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            Opacity(
              opacity: locked ? 0.45 : 1,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: StoneView(kind: kind, size: 30),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$title · ${stoneDefs[kind]!.name}',
                      style: ts(15,
                          w: FontWeight.w800,
                          c: locked ? C.text : C.primaryInk)),
                  const SizedBox(height: 2),
                  Text(sub, style: ts(13, w: FontWeight.w400, c: C.muted)),
                ],
              ),
            ),
          ]),
        ),
      );
}
