import '../../core/lang.dart';
import 'package:flutter/material.dart';

import '../../core/relics.dart';
import '../theme.dart';
import 'common.dart';

const _icons = {
  Relic.aesthete: Icons.change_history_rounded,
  Relic.edge: Icons.border_outer_rounded,
  Relic.crossroad: Icons.add_rounded,
  Relic.diagonal: Icons.north_east_rounded,
  Relic.volume: Icons.format_list_bulleted_rounded,
  Relic.wall: Icons.shield_rounded,
  Relic.supply: Icons.refresh_rounded,
  Relic.fourMaster: Icons.crop_square_rounded,
  Relic.purist: Icons.pentagon_rounded,
  Relic.center: Icons.filter_center_focus_rounded,
  Relic.endless: Icons.all_inclusive_rounded,
  Relic.ambush: Icons.flash_on_rounded,
  Relic.luxury: Icons.diamond_rounded,
  Relic.foundation: Icons.foundation_rounded,
  Relic.horizontal: Icons.swap_horiz_rounded,
  Relic.vertical: Icons.swap_vert_rounded,
  Relic.longBreath: Icons.air_rounded,
  Relic.opening: Icons.looks_one_rounded,
  Relic.piggy: Icons.savings_rounded,
  Relic.barricade: Icons.fence_rounded,
  Relic.reinforce: Icons.military_tech_rounded,
  Relic.collector: Icons.collections_bookmark_rounded,
  Relic.mirror: Icons.flip_rounded,
  Relic.fiveFinger: Icons.back_hand_rounded,
  Relic.lucky: Icons.local_florist_rounded,
  Relic.longWelcome: Icons.straighten_rounded,
  Relic.firstStrike: Icons.sports_mma_rounded,
  Relic.prune: Icons.content_cut_rounded,
  Relic.amplifier: Icons.volume_up_rounded,
  Relic.constellation: Icons.auto_awesome_rounded,
  Relic.fortune: Icons.casino_rounded,
  Relic.precision: Icons.gps_fixed_rounded,
  Relic.absorbWard: Icons.cyclone_rounded,
  Relic.golden: Icons.workspace_premium_rounded,
  Relic.timeTravel: Icons.history_rounded,
  Relic.conquest: Icons.flag_rounded,
  Relic.corners: Icons.crop_free_rounded,
  Relic.evenRows: Icons.looks_two_rounded,
  Relic.basics: Icons.circle_rounded,
  Relic.bigFamily: Icons.groups_rounded,
  Relic.bounty: Icons.paid_rounded,
  Relic.pairs: Icons.join_inner_rounded,
  Relic.diversity: Icons.palette_rounded,
  Relic.compass: Icons.explore_rounded,
  Relic.gilded: Icons.touch_app_rounded,
  Relic.encore: Icons.repeat_rounded,
  Relic.finale: Icons.celebration_rounded,
  Relic.alchemy: Icons.science_rounded,
  Relic.truce: Icons.handshake_rounded,
  Relic.allIn: Icons.whatshot_rounded,
};

IconData relicIcon(Relic r) => _icons[r]!;

Color gradeColor(RelicGrade g) => switch (g) {
      RelicGrade.common => C.tier[2]!,
      RelicGrade.rare => C.tier[3]!,
    };

class RelicIcon extends StatelessWidget {
  const RelicIcon(this.relic, {super.key, this.size = 52});
  final Relic relic;
  final double size;

  @override
  Widget build(BuildContext context) {
    final g = relicDefs[relic]!.grade;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: g == RelicGrade.rare ? const Color(0xFFF3E8FF) : C.primarySoft,
        borderRadius: BorderRadius.circular(size * 0.27),
        border: Border.all(color: gradeColor(g), width: 2),
      ),
      child: Icon(_icons[relic],
          color: g == RelicGrade.rare ? gradeColor(g) : C.primaryInk,
          size: size * 0.54),
    );
  }
}

/// 컬렉션에서 유물을 누르면 뜨는 카드 (돌 카드와 같은 모양).
class RelicCard extends StatelessWidget {
  const RelicCard({super.key, required this.relic, this.note});
  final Relic relic;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final d = relicDefs[relic]!;
    final color = gradeColor(d.grade);
    Widget chip(String t, Color bg) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
              color: bg, borderRadius: BorderRadius.circular(999)),
          child: Text(t, style: ts(12, c: Colors.white)),
        );
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 26, 18, 20),
      decoration: BoxDecoration(
        color: C.night,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: color, width: 5),
        boxShadow: const [
          BoxShadow(
              color: Color(0x59000000), blurRadius: 40, offset: Offset(0, 20))
        ],
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 28)
            ],
          ),
          child: RelicIcon(relic, size: 84),
        ),
        const SizedBox(height: 18),
        Text(d.name,
            textAlign: TextAlign.center,
            style: ts(26, w: FontWeight.w800, c: Colors.white)),
        const SizedBox(height: 6),
        Text(d.effect,
            textAlign: TextAlign.center,
            style:
                ts(16, w: FontWeight.w400, c: const Color(0xFFE5E7EB), h: 1.5)),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          chip(d.grade.label, color.withValues(alpha: 0.4)),
          chip(d.tag, Colors.white.withValues(alpha: 0.1)),
        ]),
        if (note != null) ...[
          const SizedBox(height: 12),
          Text(note!, style: ts(13, c: C.nightText)),
        ],
      ]),
    );
  }
}

/// 판 위에 뜨는 유물 고르기 시트.
class RelicPicker extends StatefulWidget {
  const RelicPicker({
    super.key,
    required this.choices,
    required this.grade,
    required this.turn,
    required this.onPick,
    this.isNew,
  });

  final List<Relic> choices;
  final RelicGrade grade;
  final int turn;
  final ValueChanged<Relic> onPick;

  /// 아직 컬렉션에 없는 유물인지.
  final bool Function(Relic)? isNew;

  @override
  State<RelicPicker> createState() => _RelicPickerState();
}

class _RelicPickerState extends State<RelicPicker> {
  int picked = 0;

  @override
  Widget build(BuildContext context) {
    final gc = gradeColor(widget.grade);
    return Stack(children: [
      Positioned.fill(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 220),
          builder: (_, t, __) =>
              ColoredBox(color: Colors.black.withValues(alpha: 0.42 * t)),
        ),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 1, end: 0),
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          builder: (_, t, child) =>
              Transform.translate(offset: Offset(0, 360 * t), child: child),
          // 화면이 작으면 시트 안에서 스크롤.
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              decoration: const BoxDecoration(
                color: C.bg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Pill(
                        L('${widget.grade.label} 유물',
                            '${widget.grade.label} relic'),
                        bg: gc.withValues(alpha: 0.14),
                        fg: gc,
                        size: 12),
                    const SizedBox(width: 8),
                    Text(L('${widget.turn}수 달성', 'Move ${widget.turn}'),
                        style: ts(13, w: FontWeight.w400, c: C.muted)),
                  ]),
                  const SizedBox(height: 8),
                  Text(L('유물을 하나 고르세요', 'Choose a relic'),
                      style: ts(22, w: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text(L('이번 판이 끝날 때까지 적용돼요.', 'Lasts until this run ends.'),
                      style: ts(13, w: FontWeight.w400, c: C.muted)),
                  const SizedBox(height: 14),
                  for (var i = 0; i < widget.choices.length; i++)
                    PopIn(
                      delayMs: 120 + i * 90,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _card(i, widget.choices[i]),
                      ),
                    ),
                  const SizedBox(height: 6),
                  BigButton(
                    label: L('선택', 'Pick'),
                    dark: true,
                    onTap: () => widget.onPick(widget.choices[picked]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ]);
  }

  Widget _card(int i, Relic r) {
    final d = relicDefs[r]!;
    final on = i == picked;
    return GestureDetector(
      onTap: () => setState(() => picked = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: on ? C.primaryInk : Colors.transparent, width: 2),
        ),
        child: Row(
          children: [
            RelicIcon(r, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Flexible(
                        child: Text(d.name, style: ts(16, w: FontWeight.w800))),
                    const SizedBox(width: 6),
                    Pill(d.tag, bg: Colors.white, fg: C.muted, size: 11),
                    if (widget.isNew?.call(r) ?? false) ...[
                      const SizedBox(width: 4),
                      Pill(L('새 유물', 'New'),
                          bg: C.line, fg: const Color(0xFF92400E), size: 11),
                    ],
                  ]),
                  const SizedBox(height: 3),
                  Text(d.effect,
                      style: ts(13,
                          w: FontWeight.w400, c: const Color(0xFF374151))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
