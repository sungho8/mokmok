import 'package:flutter/material.dart';

import '../../core/run.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';

class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key, required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final run = c.run!;
    final def = run.stageDef;
    final target = targetFor(def, run.rank);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Material(
              color: C.surface,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: c.goHome,
                child: const SizedBox.square(
                    dimension: 40,
                    child: Icon(Icons.arrow_back_rounded, size: 20)),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Text(rankLabel(run.rank), style: ts(14, c: C.primaryInk)),
            if (def.boss) ...[
              const SizedBox(width: 8),
              const Pill('보스', bg: C.rivalSoft, fg: C.rivalInk),
            ],
          ]),
          const SizedBox(height: 6),
          Text('스테이지 ${def.number}\n${def.shapeLabel}',
              style: ts(32, w: FontWeight.w800, h: 1.15)),
          const SizedBox(height: 20),
          Center(
              child: BoardView(board: def.build(), width: 200, enabled: false)),
          const SizedBox(height: 16),
          _row('목표 점수', '$target', big: true),
          _row('판', def.boardLabel),
          _row('라이벌',
              '한 턴에 ${def.rivalPerTurn}개 · ${def.strengthLabel} · ${def.scaleLabel}'),
          _row('상점',
              '${def.shopSize}칸 · ${def.rerolls == 0 ? '리롤 없음' : '리롤 ${def.rerolls}회'}'),
          for (final r in def.rules) _row(r.label, r.desc(def)),
          _row('유물', '5·15·25수 일반 · 10·20·30수 희귀'),
          const Spacer(),
          BigButton(label: '시작', onTap: c.beginStage),
        ],
      ),
    );
  }

  Widget _row(String k, String v, {bool big = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: C.border))),
        child: Row(
          children: [
            Text(k, style: ts(15, w: FontWeight.w400, c: C.muted)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: big
                      ? ts(22, w: FontWeight.w800, c: C.primaryInk)
                      : ts(15)),
            ),
          ],
        ),
      );
}
