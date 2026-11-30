import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/relics.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/stone_view.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.c});
  final GameController c;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _toldAboutAd = false;

  GameController get c => widget.c;

  @override
  Widget build(BuildContext context) {
    final s = c.stage!;
    final live = c.live;
    return LayoutBuilder(builder: (context, box) {
      final boardW = min(box.maxWidth - 32, box.maxHeight - 400)
          .clamp(220.0, 400.0)
          .toDouble();
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          children: [
            _header(context),
            const SizedBox(height: 10),
            _chips(live.total),
            const SizedBox(height: 12),
            BoardView(
              board: s.board,
              width: boardW,
              mineLine: live.mineCells,
              rivalLine: live.rivalCells,
              lastPlaced: s.lastPlaced,
              lastRival: s.lastRival,
              lastBombed: s.lastBombed,
              enabled: !c.busy,
              onTap: c.tapCell,
            ),
            const Spacer(),
            _shopHeader(),
            const SizedBox(height: 8),
            _slots(),
            const SizedBox(height: 10),
            _reroll(context),
          ],
        ),
      );
    });
  }

  Widget _header(BuildContext context) {
    final s = c.stage!;
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          _squareButton(Icons.pause_rounded, '일시정지', () => _pause(context)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('스테이지 ${s.def.number}', style: ts(17, w: FontWeight.w800)),
                Text('${s.def.shapeLabel} · ${s.def.number}/3',
                    style: ts(12, w: FontWeight.w400, c: C.muted)),
              ],
            ),
          ),
          Material(
            color: C.surface,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _relics(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(children: [
                  const Icon(Icons.star_rounded, size: 20, color: C.gold),
                  const SizedBox(width: 4),
                  Text('${c.run!.relics.length}', style: ts(14)),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _squareButton(IconData icon, String label, VoidCallback onTap) =>
      Semantics(
        label: label,
        button: true,
        child: Material(
          color: C.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox.square(
                dimension: 44, child: Icon(icon, size: 20, color: C.text)),
          ),
        ),
      );

  Widget _chips(int total) {
    final s = c.stage!;
    final String turnText;
    if (c.busy) {
      turnText = '라이벌 차례';
    } else if (s.inMultiPlacement) {
      turnText = '${s.pending}개 더 두기';
    } else {
      turnText = '내 차례';
    }
    final mine = !c.busy;
    return SizedBox(
      height: 54,
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: mine ? C.primarySoft : const Color(0xFFFFEDD5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(turnText,
                      style: ts(12,
                          w: FontWeight.w800,
                          c: mine ? C.primaryInk : C.rivalInk)),
                  const SizedBox(height: 2),
                  Row(children: [
                    Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                            color: C.rival, shape: BoxShape.circle)),
                    const SizedBox(width: 4),
                    Text('상대 ${s.def.rivalPerTurn}개씩',
                        style: ts(11,
                            c: mine ? C.primaryInk : C.rivalInk)),
                  ]),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            flex: 3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                  color: C.surface, borderRadius: BorderRadius.circular(12)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('남은 칸', style: ts(11, w: FontWeight.w400, c: C.muted)),
                  Text('${c.remainingCells}', style: ts(17, w: FontWeight.w800)),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(flex: 6, child: _ScoreChip(total: total, target: s.target)),
        ],
      ),
    );
  }

  Widget _shopHeader() {
    final s = c.stage!;
    final lockedDisabled = s.inMultiPlacement || c.busy;
    return Row(
      children: [
        Text('돌 고르기', style: ts(15, w: FontWeight.w800)),
        const SizedBox(width: 8),
        if (s.inMultiPlacement)
          Text('${stoneDefs[s.placing]!.name}: ${s.pending}개 더',
              style: ts(12, c: C.primaryInk)),
        const Spacer(),
        Opacity(
          opacity: lockedDisabled ? 0.4 : 1,
          child: Material(
            color: s.locked ? C.primary : C.surface,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: lockedDisabled ? null : c.toggleLock,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(children: [
                  Icon(s.locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                      size: 15, color: s.locked ? C.onPrimary : C.text),
                  const SizedBox(width: 5),
                  Text(s.locked ? '상점 잠김' : '상점 잠금',
                      style: ts(13, c: s.locked ? C.onPrimary : C.text)),
                ]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _slots() {
    final s = c.stage!;
    final disabled = s.inMultiPlacement || c.busy;
    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: Row(
        children: [
          for (var i = 0; i < s.shop.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: _slot(i, s.shop[i], i == s.selected, disabled)),
          ],
        ],
      ),
    );
  }

  Widget _slot(int i, StoneKind kind, bool selected, bool disabled) {
    final d = stoneDefs[kind]!;
    return AnimatedScale(
      scale: selected && !disabled ? 1.03 : 1,
      duration: const Duration(milliseconds: 140),
      child: GestureDetector(
        onTap: disabled ? null : () => c.selectSlot(i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
          decoration: BoxDecoration(
            color: C.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? C.primaryInk : Colors.transparent, width: 2),
          ),
          child: Column(
            children: [
              Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: TierDots(d.tier),
                  )),
              const SizedBox(height: 4),
              StoneView(kind: kind, size: 34, cut: C.surface),
              const SizedBox(height: 6),
              Text(d.name, style: ts(14)),
              const SizedBox(height: 2),
              SizedBox(
                height: 30,
                child: Text(d.effect,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(11, w: FontWeight.w400, c: C.muted, h: 1.35)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reroll(BuildContext context) {
    final s = c.stage!;
    final can = s.rerollsLeft > 0 && !s.inMultiPlacement && !c.busy;
    return Opacity(
      opacity: can ? 1 : 0.4,
      child: Material(
        color: C.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: can
              ? () {
                  c.reroll();
                  if (!_toldAboutAd) {
                    _toldAboutAd = true;
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      duration: Duration(seconds: 2),
                      content: Text('프로토타입이라 광고 없이 바로 리롤했어요'),
                    ));
                  }
                }
              : null,
          child: SizedBox(
            height: 50,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.refresh_rounded, size: 20, color: C.primaryInk),
                const SizedBox(width: 8),
                Text('리롤', style: ts(16, w: FontWeight.w800)),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: C.primarySoft,
                      borderRadius: BorderRadius.circular(6)),
                  child: Row(children: [
                    const Icon(Icons.play_arrow_rounded,
                        size: 12, color: C.primaryInk),
                    Text('광고', style: ts(11, c: C.primaryInk)),
                  ]),
                ),
                const SizedBox(width: 8),
                Text('이번 스테이지 ${s.rerollsLeft}/3',
                    style: ts(12, w: FontWeight.w400, c: C.muted)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _pause(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('일시정지', style: ts(18, w: FontWeight.w800)),
        content: Text('홈으로 나가면 이번 런은 끝나요.',
            style: ts(14, w: FontWeight.w400, c: C.muted)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('계속하기')),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                c.goHome();
              },
              child: const Text('홈으로')),
        ],
      ),
    );
  }

  void _relics(BuildContext context) {
    final relics = c.run!.relics;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.bg,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('보유 유물', style: ts(18, w: FontWeight.w800)),
            const SizedBox(height: 12),
            if (relics.isEmpty)
              Text('스테이지를 깨면 유물을 고를 수 있어요.',
                  style: ts(14, w: FontWeight.w400, c: C.muted)),
            for (final r in relics)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Text(relicDefs[r]!.name, style: ts(15)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(relicDefs[r]!.effect,
                          style: ts(13, w: FontWeight.w400, c: C.muted))),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

/// 점수 칩. 점수가 오르면 숫자가 튀고 "+N"이 떠오른다.
class _ScoreChip extends StatefulWidget {
  const _ScoreChip({required this.total, required this.target});
  final int total;
  final int target;

  @override
  State<_ScoreChip> createState() => _ScoreChipState();
}

class _ScoreChipState extends State<_ScoreChip> {
  int _gain = 0;
  int _gainKey = 0;

  @override
  void didUpdateWidget(covariant _ScoreChip old) {
    super.didUpdateWidget(old);
    final diff = widget.total - old.total;
    if (diff != 0) {
      _gain = diff;
      _gainKey++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pct = (widget.total / widget.target).clamp(0.0, 1.0);
    final reached = widget.total >= widget.target;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: reached ? C.primarySoft : C.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('예상 점수', style: ts(11, w: FontWeight.w400, c: C.muted)),
                  const Spacer(),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_gainKey),
                    tween: Tween(begin: 1.35, end: 1),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutBack,
                    builder: (_, t, child) =>
                        Transform.scale(scale: _gainKey == 0 ? 1 : t, child: child),
                    child: Text('${widget.total}',
                        style: ts(18,
                            w: FontWeight.w800,
                            c: reached ? C.primaryInk : C.text)),
                  ),
                  Text(' / ${widget.target}',
                      style: ts(12, c: C.muted)),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 5,
                  child: Stack(children: [
                    Container(color: C.cell),
                    AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 300),
                      widthFactor: pct,
                      child: Container(color: C.primary),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
        if (_gainKey > 0 && _gain != 0)
          Positioned(
            right: 6,
            top: -6,
            child: TweenAnimationBuilder<double>(
              key: ValueKey('g$_gainKey'),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              builder: (_, t, child) => Opacity(
                opacity: (1 - t).clamp(0.0, 1.0),
                child: Transform.translate(
                    offset: Offset(0, -18 * t), child: child),
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _gain > 0 ? C.text : C.rivalInk,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(_gain > 0 ? '+$_gain' : '$_gain',
                    style: ts(12, w: FontWeight.w800, c: Colors.white)),
              ),
            ),
          ),
      ],
    );
  }
}
