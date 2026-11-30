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
            Pill('${rankLabel(p.rank)} · ${p.runsCleared}회 클리어',
                bg: C.primarySoft, fg: C.primaryInk),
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
                child: _stat('최고 기록',
                    p.bestStage == 0 ? '-' : '스테이지 ${p.bestStage}')),
            const SizedBox(width: 8),
            Expanded(
                child: _stat('해금한 돌',
                    '${p.pool.length} / ${p.totalStoneKinds}')),
          ]),
          const SizedBox(height: 16),
          _howTo(),
          const Spacer(flex: 3),
          BigButton(label: '새 런 시작', onTap: c.startRun),
        ],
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
          '3목 3점 · 4목 4점 · 5목 10점. 라이벌 줄은 빼고, 목표 점수를 넘기면 통과!',
          style: ts(13, w: FontWeight.w400, c: C.muted, h: 1.5),
        ),
      );
}
