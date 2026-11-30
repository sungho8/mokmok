import 'package:flutter/material.dart';

import '../../core/relics.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/common.dart';

class RelicScreen extends StatefulWidget {
  const RelicScreen({super.key, required this.c});
  final GameController c;

  @override
  State<RelicScreen> createState() => _RelicScreenState();
}

class _RelicScreenState extends State<RelicScreen> {
  int picked = 0;

  static const _icons = {
    Relic.aesthete: Icons.change_history_rounded,
    Relic.fourMaster: Icons.crop_square_rounded,
    Relic.purist: Icons.pentagon_rounded,
    Relic.edge: Icons.border_outer_rounded,
    Relic.crossroad: Icons.add_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final choices = c.relicChoices;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('스테이지 ${c.stage!.def.number} 클리어',
              style: ts(14, c: C.primaryInk)),
          const SizedBox(height: 4),
          Text('유물을 하나 고르세요', style: ts(26, w: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('유물은 이번 런이 끝날 때까지 계속 적용돼요.',
              style: ts(14, w: FontWeight.w400, c: C.muted)),
          const SizedBox(height: 20),
          for (var i = 0; i < choices.length; i++)
            PopIn(
              delayMs: i * 90,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _card(i, choices[i]),
              ),
            ),
          if (c.run!.relics.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('보유 유물', style: ts(13, c: C.muted)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final r in c.run!.relics) Pill(relicDefs[r]!.name),
            ]),
          ],
          const Spacer(),
          BigButton(
            label: '선택하고 다음 스테이지로',
            onTap: () => c.pickRelic(choices[picked]),
          ),
        ],
      ),
    );
  }

  Widget _card(int i, Relic r) {
    final d = relicDefs[r]!;
    final on = i == picked;
    return GestureDetector(
      onTap: () => setState(() => picked = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: on ? C.primaryInk : Colors.transparent, width: 2),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  color: C.primary, borderRadius: BorderRadius.circular(14)),
              child: Icon(_icons[r], color: C.onPrimary, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text(d.name, style: ts(17, w: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Pill(d.tag, bg: Colors.white, fg: C.muted, size: 11),
                  ]),
                  const SizedBox(height: 4),
                  Text(d.effect,
                      style: ts(14, w: FontWeight.w400, c: const Color(0xFF374151))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
