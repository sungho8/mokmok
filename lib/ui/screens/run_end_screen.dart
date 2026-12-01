import 'package:flutter/material.dart';

import '../../core/run.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/stone_view.dart';

/// 판 결과. "한 판만 더"를 위해 다시 하기(또는 다음 스테이지)를 가장 크게,
/// 아쉬움(부족한 점수)과 다음 해금을 같이 보여 준다.
class RunEndScreen extends StatelessWidget {
  const RunEndScreen({super.key, required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final p = c.progress;
    final r = c.result!;
    final s = c.stage!;
    final cleared = c.lastPassed;
    final hasNext = cleared && !c.run!.isLastStage;
    final next = p.nextUnlocks;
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
            cleared
                ? '스테이지 ${s.def.number} 클리어!'
                : '스테이지 ${s.def.number}에서 멈췄어요',
            textAlign: TextAlign.center,
            style: ts(26, w: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            c.rankedUp
                ? '${rankLabel(p.rank + 1)} → ${rankLabel(p.rank)} 승급! 목표 점수가 올라가요'
                : c.stageUnlocked
                    ? '스테이지 ${s.def.number + 1}이 열렸어요'
                    : '${s.def.shapeLabel} · ${s.def.boardLabel}',
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w400, c: C.muted),
          ),
          const SizedBox(height: 20),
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
                cleared
                    ? Text('${r.total - s.target}점 초과',
                        style: ts(15, w: FontWeight.w800, c: C.primaryInk))
                    : Text('${c.endShortfall}점 부족',
                        style: ts(15, w: FontWeight.w800, c: C.danger)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _stat('${c.fives}', '만든 5목')),
            const SizedBox(width: 8),
            Expanded(child: _stat('${c.bestLine}', '최고 줄 점수')),
            const SizedBox(width: 8),
            Expanded(child: _stat('${c.run!.relics.length}', '고른 유물')),
          ]),
          const SizedBox(height: 8),
          if (c.newlyUnlocked.isNotEmpty)
            _unlock(c.newlyUnlocked, '새 돌 ${c.newlyUnlocked.length}종 해금!',
                '다음 판부터 상점에 나와요')
          else if (next.isNotEmpty)
            _unlock(next, '다음 판을 끝내면 ${next.length}종 해금',
                next.map((k) => stoneDefs[k]!.name).join(' · '),
                locked: true),
          const Spacer(),
          if (hasNext)
            BigButton(
                label: '스테이지 ${s.def.number + 1} 도전',
                icon: Icons.arrow_forward_rounded,
                onTap: c.nextStage)
          else
            BigButton(
                label: c.rankedUp ? '${rankLabel(p.rank)}로 다시 도전' : '바로 다시 하기',
                icon: Icons.replay_rounded,
                onTap: c.retry),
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

  Widget _unlock(List<StoneKind> kinds, String title, String sub,
          {bool locked = false}) =>
      PopIn(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: locked ? Colors.white : C.primarySoft,
            border: Border.all(color: locked ? C.border : C.primarySoft),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: ts(15,
                      w: FontWeight.w800, c: locked ? C.text : C.primaryInk)),
              const SizedBox(height: 8),
              Opacity(
                opacity: locked ? 0.45 : 1,
                child: Row(children: [
                  for (final k in kinds) ...[
                    Container(
                      width: 40,
                      height: 40,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10)),
                      alignment: Alignment.center,
                      child: StoneView(kind: k, size: 26),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 6),
              Text(sub,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(13, w: FontWeight.w400, c: C.muted)),
            ],
          ),
        ),
      );
}
