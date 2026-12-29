import 'package:flutter/material.dart';

import '../../core/lang.dart';
import '../../core/run.dart';
import '../../game_controller.dart';
import '../../services/sfx.dart';
import '../theme.dart';
import '../widgets/board_view.dart';

/// 스테이지 시작 화면: 남색 배너(번호·이름·목표·별) + 판 미리보기·타일 + 규칙 카드 + 시작.
class IntroScreen extends StatelessWidget {
  const IntroScreen({super.key, required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    final run = c.run!;
    final def = run.stageDef;
    final target = targetFor(def, run.rank);
    final notes = _notes(def);
    // 시작 버튼은 늘 아래에 보이고, 내용이 넘치면 위쪽만 스크롤.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _banner(def, run.rank, target),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Rise(
                        delay: 160,
                        child: Row(
                          children: [
                            BoardView(
                                board: def.build(), width: 140, enabled: false),
                            const SizedBox(width: 12),
                            Expanded(child: _tiles(def)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (var k = 0; k < notes.length; k++) ...[
                        _Rise(delay: 260 + k * 90, child: _note(notes[k])),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child:
              _StartButton(boss: def.boss && !c.isDaily, onTap: c.beginStage),
        ),
      ],
    );
  }

  List<StageNote> _notes(StageDef def) => !c.isDaily
      ? stageNotes(def)
      : [
          c.mode == PlayMode.practice
              ? StageNote(
                  L('연습', 'Practice'),
                  L('오늘 기록은 이미 남았어요. 마음껏 두세요',
                      "Today's result is already saved"))
              : StageNote(
                  L('모두 같은 판', 'Same board for everyone'),
                  L('돌과 라이벌까지 모두 같아요. 첫 판만 기록돼요',
                      'Same stones, same rival. Only your first run counts')),
          for (final n in stageNotes(def)) StageNote(n.title, n.desc),
        ];

  Widget _banner(StageDef def, int rank, int target) {
    final daily = c.isDaily;
    final stars = daily ? 0 : c.progress.starsOf(def.number);
    final best = daily ? null : c.progress.bestScores[def.number];
    return Container(
      color: C.night,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Semantics(
              label: L('뒤로', 'Back'),
              button: true,
              child: Material(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: c.goHome,
                  child: const SizedBox.square(
                      dimension: 44,
                      child: Icon(Icons.arrow_back_rounded,
                          size: 20, color: Colors.white)),
                ),
              ),
            ),
            const Spacer(),
            if (!daily)
              _chip(rankLabel(rank), const Color(0xFFA7F3D0),
                  C.primary.withValues(alpha: 0.16)),
            if (def.boss && !daily) ...[
              const SizedBox(width: 6),
              _chip('BOSS', Colors.white, C.rivalInk),
            ],
          ]),
          const SizedBox(height: 14),
          _Rise(
            delay: 40,
            child: Row(children: [
              _Medal(
                  label: daily ? 'DAILY' : 'STAGE',
                  number: daily ? c.puzzle!.day : def.number,
                  boss: def.boss && !daily),
              const SizedBox(width: 16),
              Expanded(
                child: Text(def.shapeLabel,
                    maxLines: 2,
                    style: ts(27, w: FontWeight.w800, c: Colors.white, h: 1.2)),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          _Rise(
            delay: 100,
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(L('목표 점수', 'Goal'),
                        style: ts(12, w: FontWeight.w400, c: C.nightText)),
                    Text('$target',
                        style: ts(32,
                            w: FontWeight.w800, c: Colors.white, h: 1.1)),
                    if (best != null) ...[
                      const SizedBox(height: 2),
                      Text(L('내 최고 {0}점', 'My best {0}', [best]),
                          style: ts(12, c: const Color(0xFFFDE68A))),
                    ],
                  ],
                ),
                const Spacer(),
                for (var k = 1; k <= 3; k++) ...[
                  const SizedBox(width: 12),
                  Column(children: [
                    Row(children: [
                      for (var j = 0; j < k; j++)
                        Icon(
                            k <= stars
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 15,
                            color: k <= stars ? C.gold : C.nightText),
                    ]),
                    const SizedBox(height: 2),
                    Text('${starNeed(target, k)}',
                        style: ts(12,
                            c: k <= stars
                                ? const Color(0xFFFDE68A)
                                : C.nightText)),
                  ]),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String t, Color fg, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(t, style: ts(13, c: fg)),
      );

  Widget _tiles(StageDef def) {
    final b = def.build();
    Widget tile(String k, String v, {bool rival = false}) => Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            color: rival ? const Color(0xFFFFEDD5) : C.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(k,
                  style: ts(11,
                      w: FontWeight.w400,
                      c: rival ? const Color(0xFF9A3412) : C.muted)),
              const SizedBox(height: 2),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child:
                      Text(v, style: ts(15, c: rival ? C.rivalInk : C.text))),
            ],
          ),
        );
    return Column(children: [
      Row(children: [
        Expanded(child: tile(L('판', 'Board'), '${b.width}×${b.height}')),
        const SizedBox(width: 8),
        Expanded(
            child: tile(
                L('라이벌', 'Rival'),
                L('{0}명 · {1}', '{0} {1}',
                    [def.rivalPerTurn, def.strengthLabel]),
                rival: true)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
            child: tile(L('상점', 'Shop'), L('{0}칸', '{0}', [def.shopSize]))),
        const SizedBox(width: 8),
        Expanded(
            child: tile(
                L('리롤', 'Reroll'),
                def.rerolls == 0
                    ? L('없음', 'None')
                    : L('{0}회', '{0}', [def.rerolls]))),
      ]),
    ]);
  }

  Widget _note(StageNote n) {
    final fresh = n.isNew;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fresh ? const Color(0xFFFFF7ED) : C.surface,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: fresh ? C.rival : Colors.transparent, width: 2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: fresh ? C.rivalInk : C.border,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(fresh ? 'NEW' : L('규칙', 'Rule'),
                style: ts(11,
                    w: FontWeight.w800, c: fresh ? Colors.white : C.muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.title, style: ts(16)),
                const SizedBox(height: 3),
                Text(n.desc,
                    style: ts(14, w: FontWeight.w400, c: C.muted, h: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 스테이지 번호 배지.
class _Medal extends StatelessWidget {
  const _Medal({required this.label, required this.number, required this.boss});
  final String label;
  final int number;
  final bool boss;

  @override
  Widget build(BuildContext context) {
    final face = boss ? C.rival : C.primary;
    final edge = boss ? C.rivalInk : C.primaryInk;
    final ink = boss ? Colors.white : const Color(0xFF064E3B);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutBack,
      builder: (_, v, child) =>
          Transform.scale(scale: 0.4 + 0.6 * v, child: child),
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: face,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 5))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label,
                style:
                    ts(10, w: FontWeight.w800, c: ink.withValues(alpha: 0.75))),
            Text('$number',
                style: ts(36, w: FontWeight.w800, c: Colors.white, h: 1.05)),
          ],
        ),
      ),
    );
  }
}

/// 아래에서 살짝 떠오르며 나타남.
class _Rise extends StatelessWidget {
  const _Rise({required this.delay, required this.child});
  final int delay;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const len = 420;
    final total = delay + len;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (_, t, child) {
        final v = Curves.easeOutCubic
            .transform(((t * total - delay) / len).clamp(0.0, 1.0));
        return Opacity(
          opacity: v,
          child: Transform.translate(
              offset: Offset(0, 16 * (1 - v)), child: child),
        );
      },
      child: child,
    );
  }
}

/// 숨 쉬듯 빛나는 시작 버튼.
class _StartButton extends StatefulWidget {
  const _StartButton({required this.onTap, required this.boss});
  final VoidCallback onTap;
  final bool boss;

  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, child) {
        final k = _a.value < 0.5 ? _a.value * 2 : 2 - _a.value * 2;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              const BoxShadow(color: C.primaryInk, offset: Offset(0, 5)),
              BoxShadow(
                  color: C.primary.withValues(alpha: 0.45 * (1 - k)),
                  spreadRadius: 10 * k),
            ],
          ),
          child: child,
        );
      },
      child: Material(
        color: C.primary,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Fx.I.play(widget.boss ? Snd.bossIn : Snd.start);
            Fx.I.buzz(widget.boss ? Buzz.medium : Buzz.tick);
            widget.onTap();
          },
          child: SizedBox(
            height: 60,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.play_arrow_rounded,
                    size: 26, color: Color(0xFF064E3B)),
                const SizedBox(width: 6),
                Text(L('시작', 'Start'),
                    style:
                        ts(20, w: FontWeight.w800, c: const Color(0xFF064E3B))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
