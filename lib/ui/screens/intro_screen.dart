import 'package:flutter/material.dart';

import '../../core/relics.dart';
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
            for (var i = 0; i < stageDefs.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: i <= run.stageIndex ? C.primary : C.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 24),
          Text('${def.number} / ${stageDefs.length} · ${rankLabel(run.rank)}',
              style: ts(14, c: C.primaryInk)),
          const SizedBox(height: 6),
          Text('스테이지 ${def.number}\n${def.shapeLabel}',
              style: ts(32, w: FontWeight.w800, h: 1.15)),
          const SizedBox(height: 20),
          Center(child: BoardView(board: def.build(), width: 200, enabled: false)),
          const SizedBox(height: 16),
          _row('목표 점수', '$target', big: true),
          _row('판', def.boardLabel),
          _row('라이벌', '한 턴에 ${def.rivalPerTurn}개 · ${def.strengthLabel}'),
          _row('장애물', def.obstacle),
          if (run.relics.isNotEmpty)
            _row('보유 유물',
                run.relics.map((r) => relicDefs[r]!.name).join(', ')),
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
