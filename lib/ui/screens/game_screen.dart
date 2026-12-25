import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/board.dart';
import '../../core/hints.dart';
import '../../core/lang.dart';
import '../../core/relics.dart';
import '../../core/run.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../../services/sfx.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';
import '../widgets/mok_character.dart';
import '../widgets/relic_view.dart';
import '../widgets/stone_card.dart';
import '../widgets/stone_view.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.c});
  final GameController c;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

/// 게임 화면이 넘치지 않는 최소 높이. 이보다 작으면 스크롤.
const kGameMinH = 640.0;

class _GameScreenState extends State<GameScreen> {
  final _stackKey = GlobalKey();
  final _boardKey = GlobalKey();

  /// 돌 정보 말풍선을 띄운 칸과 그 위치 (화면 Stack 기준).
  int? _inspect;
  Offset _inspectAt = Offset.zero;
  double _inspectCell = 0;
  int _inspectFor = -1;

  /// 점수 막대를 누르고 있는 동안 판 위 숫자를 모두 보여 준다.
  bool _peek = false;

  GameController get c => widget.c;

  void _openInspect(int i, double boardW) {
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final boardBox = _boardKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || boardBox == null) return;
    final (center, cell) = BoardView.cellGeom(c.stage!.board, boardW, i);
    Fx.I.play(Snd.tap);
    Fx.I.buzz(Buzz.tick);
    setState(() {
      _inspect = i;
      _inspectCell = cell;
      _inspectFor = c.stage!.board.cells.length * 1000 + c.stage!.turn;
      _inspectAt = stackBox.globalToLocal(boardBox.localToGlobal(center));
    });
  }

  void _closeInspect() => setState(() => _inspect = null);

  @override
  Widget build(BuildContext context) {
    final s = c.stage!;
    // 수를 두거나 라이벌 차례가 오면 말풍선은 닫는다.
    if (_inspect != null &&
        (c.busy ||
            _inspectFor != s.board.cells.length * 1000 + s.turn ||
            s.board.cells[_inspect!] == Cell.empty)) {
      _inspect = null;
    }
    return LayoutBuilder(builder: (context, box) {
      final h = max(box.maxHeight, kGameMinH);
      // 판은 좌우 여백을 줄여 화면 폭을 최대한 쓴다. 세로는 위 칩·아래 상점 몫을 뺀 만큼.
      final boardW =
          min(box.maxWidth - 20, h - 396).clamp(220.0, 440.0).toDouble();
      final offer = c.relicOffer;
      return Stack(key: _stackKey, children: [
        Positioned.fill(
          child: FillScroll(
            minHeight: kGameMinH,
            child: _body(boardW),
          ),
        ),
        // 결과 연출 중에 누르면 바로 라이벌 차례로.
        if (c.resolving)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => c.skipResult(),
            ),
          ),
        if (_inspect != null) ...[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeInspect,
            ),
          ),
          _bubble(box.maxWidth, box.maxHeight),
        ],
        if (c.lastRelic != null)
          Positioned(
            left: 0,
            right: 0,
            top: 128,
            child: IgnorePointer(
              child: _RelicToast(
                  key: ValueKey(c.relicPickCount), relic: c.lastRelic!),
            ),
          ),
        if (offer != null)
          Positioned.fill(
            child: RelicPicker(
              key: ValueKey('offer${s.turn}'),
              choices: offer,
              grade: c.relicOfferGrade!,
              turn: s.turn - 1,
              onPick: c.pickRelic,
              isNew: (r) => !c.progress.relicUses.containsKey(r.name),
            ),
          ),
      ]);
    });
  }

  Widget _body(double boardW) {
    final s = c.stage!;
    final live = c.live;
    final mine = !c.busy;
    final i = _inspect;
    final hints = c.placementHints;
    final lit = <int>{
      if (i != null) ...{
        i,
        for (final l in [...live.mine, ...live.rival])
          if (l.line.cells.contains(i)) ...l.line.cells,
      }
    };
    // 판 테두리 = 지금 누구 차례인지.
    const edge = 3.0;
    const side = EdgeInsets.symmetric(horizontal: 6);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
      child: Column(
        children: [
          Padding(padding: side, child: _header(context)),
          const SizedBox(height: 10),
          Padding(
              padding: side,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => setState(() => _peek = true),
                onPointerUp: (_) => setState(() => _peek = false),
                onPointerCancel: (_) => setState(() => _peek = false),
                child: _ScoreBar(
                    total: c.heldTotal ?? live.total,
                    target: s.target,
                    peeking: _peek),
              )),
          const SizedBox(height: 12),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                padding: const EdgeInsets.all(edge),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(19),
                  color: mine ? C.primary : C.rival,
                  boxShadow: [
                    BoxShadow(
                        color: (mine ? C.primary : C.rival)
                            .withValues(alpha: 0.28),
                        spreadRadius: 3),
                  ],
                ),
                child: BoardView(
                  key: _boardKey,
                  board: s.board,
                  width: boardW - edge * 2,
                  lines: [...live.mine, ...live.rival],
                  lastPlaced: s.lastPlaced,
                  lastRival: s.lastRival,
                  lastBombed:
                      s.lastMoss.isNotEmpty ? s.lastMoss.first : s.lastBombed,
                  enabled: !c.busy && !c.resolving,
                  badges: false,
                  showNumbers: _peek,
                  fx: c.moveFx,
                  // 점수 막대의 숫자 자리.
                  scoreAt: const Offset(20, -54),
                  onTap: c.tapCell,
                  onInspect: (k) => _openInspect(k, boardW - edge * 2),
                  highlight: lit,
                  canTapCell: (k) => c.run!.canPlace(s, k),
                  hints: _peek ? const {} : hints,
                  gains: c.effectGains,
                  guarded: {...s.guarded, ...s.board.reserved},
                ),
              ),
              if (c.busy)
                Positioned(
                  bottom: -14,
                  child: IgnorePointer(
                    child: _RivalBanner(
                        key: ValueKey('rb${c.rivalTurnId}'),
                        count: s.def.rivalPerTurn,
                        resting: c.rivalResting),
                  ),
                ),
              if (!c.busy && s.event != null)
                Positioned(
                  top: -18,
                  child: IgnorePointer(
                    child: _EventToast(
                        key: ValueKey('ev${c.rivalTurnId}'), event: s.event!),
                  ),
                ),
            ],
          ),
          const Spacer(),
          Padding(
            padding: side,
            child: Stack(
              children: [
                Column(children: [
                  _shopHeader(hints),
                  const SizedBox(height: 8),
                  _slots(),
                  const SizedBox(height: 10),
                  _reroll(context),
                ]),
                Positioned.fill(
                  child: IgnorePointer(
                    ignoring: !c.busy,
                    child: AnimatedOpacity(
                      opacity: c.busy ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const MokBuddy(
                              size: 44,
                              skin: MokSkin.rival,
                              mood: MokMood.angry,
                              band: null,
                              shadow: false),
                          const SizedBox(width: 8),
                          Text(L('라이벌이 두는 중…', 'Rival is playing…'),
                              style: ts(15, c: C.rivalInk)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 판 위 돌 정보 말풍선.
  Widget _bubble(double screenW, double screenH) {
    final s = c.stage!;
    final i = _inspect!;
    final mine = s.board.cells[i] == Cell.mine;
    final kind = mine ? (s.board.kinds[i] ?? StoneKind.basic) : null;
    final d = kind == null ? null : stoneDefs[kind]!;
    final live = c.live;
    final lines = [
      for (final l in mine ? live.mine : live.rival)
        if (l.line.cells.contains(i)) l
    ];
    // 특수 돌은 돌 아래 칩과 같은 '효과 점수', 기본돌·라이벌 돌은 그 돌의 몫.
    final special = kind != null && kind != StoneKind.basic;
    final gain = special ? (c.effectGains[i] ?? 0) : c.contributionOf(i);
    const w = 250.0;
    final left = (_inspectAt.dx - w / 2).clamp(8.0, screenW - w - 8);
    final below = _inspectAt.dy < screenH * 0.45;
    final tipX = (_inspectAt.dx - left - 7).clamp(14.0, w - 28);
    final gap = _inspectCell / 2 + 10;

    final card = Container(
      width: w,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: C.night,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x4D1B2A4E), blurRadius: 24, offset: Offset(0, 10))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            StoneView(
                kind: kind ?? StoneKind.basic,
                size: 26,
                rival: !mine,
                cut: C.night),
            const SizedBox(width: 8),
            Expanded(
              child: Text(d?.name ?? L('라이벌 돌', 'Rival stone'),
                  style: ts(16, w: FontWeight.w800, c: Colors.white)),
            ),
            if (d != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: C.tier[d.tier]!.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(C.tierName(d.tier), style: ts(11, c: Colors.white)),
              ),
          ]),
          const SizedBox(height: 6),
          Text(
              d?.effect ??
                  L('라이벌 줄에 들어가면 그만큼 감점돼요',
                      'Rival rows are subtracted from your score'),
              style: ts(13, w: FontWeight.w400, c: C.nightText, h: 1.45)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              color: (mine ? C.gold : C.rival).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(children: [
              Expanded(
                child: Text(
                    lines.isEmpty
                        ? L('아직 줄 없음', 'No row yet')
                        : lines
                            .map((l) => L('${l.line.length}목 ${l.total}점',
                                '${l.line.length}-row ${l.total}'))
                            .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(12,
                        w: FontWeight.w400,
                        c: mine
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFFED7AA))),
              ),
              const SizedBox(width: 6),
              if (special)
                Text(L('효과 ', 'Effect '),
                    style: ts(11, w: FontWeight.w400, c: C.nightText)),
              Text(
                  gain == 0
                      ? '±0'
                      : gain > 0
                          ? '+$gain'
                          : '$gain',
                  style: ts(15,
                      w: FontWeight.w800, c: gain >= 0 ? C.gold : C.rival)),
            ]),
          ),
        ],
      ),
    );

    final tip = Padding(
      padding: EdgeInsets.only(left: tipX),
      child: Transform.rotate(
        angle: pi / 4,
        child: Container(width: 14, height: 14, color: C.night),
      ),
    );

    return Positioned(
      left: left,
      top: below ? _inspectAt.dy + gap - 7 : null,
      bottom: below ? null : screenH - (_inspectAt.dy - gap) - 7,
      child: _pop(Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: below
            ? [
                tip,
                Transform.translate(offset: const Offset(0, -7), child: card)
              ]
            : [
                Transform.translate(offset: const Offset(0, 7), child: card),
                tip
              ],
      )),
    );
  }

  Widget _pop(Widget child) => TweenAnimationBuilder<double>(
        key: ValueKey('bubble$_inspect'),
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        builder: (_, v, ch) => Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.85 + 0.15 * v, child: ch),
        ),
        child: IgnorePointer(child: child),
      );

  Widget _header(BuildContext context) {
    final s = c.stage!;
    final left = turnsUntilRelic(s.turn);
    final relicsDone = s.turn > 30;
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          _squareButton(
              Icons.pause_rounded, L('일시정지', 'Paused'), () => _pause(context)),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                    c.isDaily
                        ? L('오늘의 판 #${c.puzzle!.day}',
                            'Daily #${c.puzzle!.day}')
                        : L('스테이지 ${s.def.number}', 'Stage ${s.def.number}'),
                    style: ts(17, w: FontWeight.w800)),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!relicsDone) ...[
                      // 유물까지 남은 수 (5칸 중 채운 만큼)
                      for (var k = 0; k < 5; k++)
                        Container(
                          width: 12,
                          height: 5,
                          margin: const EdgeInsets.only(right: 3),
                          decoration: BoxDecoration(
                            color: k < 5 - left ? C.primary : C.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      const SizedBox(width: 3),
                    ],
                    Flexible(
                      child: Text(
                          [
                            if (!relicsDone) L('유물까지 $left수', 'Relic in $left'),
                            // 특징이 있는 판은 자리가 좁아 남은 칸 대신 특징을.
                            s.def.featureLabel.isNotEmpty
                                ? s.def.rules.length > 2
                                    ? L('규칙 ${s.def.rules.length}개',
                                        '${s.def.rules.length} rules')
                                    : s.def.featureLabel
                                : L('남은 칸 ${c.remainingCells}',
                                    '${c.remainingCells} cells left'),
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(11, w: FontWeight.w400, c: C.muted)),
                    ),
                  ],
                ),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 18, color: Color(0xFFA855F7)),
                  const SizedBox(width: 5),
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

  /// 상점 위 설명 줄: 고른 돌의 이름·효과 전체, 판 위 표시가 뭔지.
  Widget _shopHeader(Map<int, CellHint> hints) {
    final s = c.stage!;
    final lockedDisabled = s.inMultiPlacement || c.busy;
    final d = stoneDefs[s.inMultiPlacement ? s.placing! : s.selectedKind]!;
    final fires = hints.values.any((h) => h.fires);
    final spots = hints.values.any((h) => !h.fires);
    final where = d.kind == StoneKind.basic || d.placements > 1
        ? null
        : hints.isEmpty
            ? L('지금은 바로 효과가 나는 칸이 없어요', 'No cell triggers this right now')
            : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ConstrainedBox(
            // 설명이 한 줄이든 두 줄이든 상점 위치가 덜 흔들리게 최소 높이만 잡는다.
            constraints: const BoxConstraints(minHeight: 72),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: d.name, style: ts(15, w: FontWeight.w800)),
                    TextSpan(
                        text: s.inMultiPlacement
                            ? L('  ${s.pending}개 더 두기',
                                '  ${s.pending} more to place')
                            : '  ${C.tierName(d.tier)}',
                        style: ts(12,
                            c: s.inMultiPlacement
                                ? C.primaryInk
                                : C.tier[d.tier]!)),
                  ]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(d.effect,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, w: FontWeight.w400, c: C.text, h: 1.3)),
                const SizedBox(height: 4),
                if (fires || spots || where != null)
                  Row(children: [
                    if (fires) ...[
                      _legendChip(true),
                      const SizedBox(width: 4),
                      Text(L('바로 붙는 점수', 'Instant points'),
                          style: ts(11, w: FontWeight.w400, c: C.muted)),
                      const SizedBox(width: 10),
                    ],
                    if (spots) ...[
                      _legendChip(false),
                      const SizedBox(width: 4),
                      Text(L('조건 맞는 칸', 'Condition met'),
                          style: ts(11, w: FontWeight.w400, c: C.muted)),
                    ],
                    if (where != null)
                      Text(where,
                          style: ts(11, w: FontWeight.w400, c: C.muted)),
                  ]),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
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
                  Text(
                      s.locked
                          ? L('상점 잠김', 'Shop held')
                          : L('상점 잠금', 'Hold shop'),
                      style: ts(13, c: s.locked ? C.onPrimary : C.text)),
                ]),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendChip(bool fires) => Container(
        width: 12,
        height: 12,
        decoration: fires
            ? BoxDecoration(
                color: C.gold, borderRadius: BorderRadius.circular(3))
            : BoxDecoration(
                shape: BoxShape.circle,
                color: C.primary.withValues(alpha: 0.2),
                border: Border.all(color: C.primary, width: 1.5)),
      );

  Widget _slots() {
    final s = c.stage!;
    final disabled = s.inMultiPlacement || c.busy;
    return Opacity(
      opacity: s.inMultiPlacement ? 0.45 : 1,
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
        onLongPress: () {
          Fx.I.buzz(Buzz.light);
          showStoneCard(context, kind,
              onPick: disabled ? null : () => c.selectSlot(i));
        },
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
              StoneView(kind: kind, size: 36, cut: C.surface),
              const SizedBox(height: 6),
              Text(d.name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14)),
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
      opacity: can || c.busy ? 1 : 0.4,
      child: Material(
        color: C.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: can
              ? () {
                  c.reroll();
                }
              : null,
          child: SizedBox(
            height: 46,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.refresh_rounded,
                    size: 20, color: C.primaryInk),
                const SizedBox(width: 8),
                Text(L('리롤', 'Reroll'), style: ts(16, w: FontWeight.w800)),
                const SizedBox(width: 8),
                Text(
                    s.def.rerolls == 0
                        ? L('이 스테이지는 없음', 'None on this stage')
                        : L('${s.rerollsLeft}회 남음', '${s.rerollsLeft} left'),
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
        title: Text(L('일시정지', 'Paused'), style: ts(18, w: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(L('홈으로 나가면 이번 판은 끝나요.', 'Leaving ends this run.'),
                style: ts(14, w: FontWeight.w400, c: C.muted)),
            const SizedBox(height: 14),
            const FxToggles(),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(L('계속하기', 'Continue'))),
          TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                c.goHome();
              },
              child: Text(L('홈으로', 'Home'))),
        ],
      ),
    );
  }

  void _relics(BuildContext context) {
    final relics = c.run!.relics;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.bg,
      isScrollControlled: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(L('보유 유물', 'My relics'), style: ts(18, w: FontWeight.w800)),
            const SizedBox(height: 12),
            if (relics.isEmpty)
              Text(
                  L('5수마다 유물을 골라요. 5·15·25수는 일반, 10·20·30수는 희귀.',
                      'Pick a relic every 5 moves. Moves 5, 15, 25 are common; 10, 20, 30 are rare.'),
                  style: ts(14, w: FontWeight.w400, c: C.muted, h: 1.4)),
            for (final r in relics)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  RelicIcon(r, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(relicDefs[r]!.name, style: ts(15)),
                        Text(relicDefs[r]!.effect,
                            style: ts(13, w: FontWeight.w400, c: C.muted)),
                      ],
                    ),
                  ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

/// 라이벌 차례가 시작될 때 판 아래 테두리에 뜨는 표시 (내 결과를 가리지 않게).
class _RivalBanner extends StatelessWidget {
  const _RivalBanner({super.key, required this.count, this.resting = false});
  final int count;

  /// 휴전으로 쉬는 중.
  final bool resting;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (_, t, child) {
        // 0~0.25 들어옴 · ~0.7 머묾 · ~1 나감
        final inT = Curves.easeOutCubic.transform((t / 0.25).clamp(0.0, 1.0));
        final outT =
            Curves.easeInCubic.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
        return Opacity(
          opacity: (inT * (1 - outT)).clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(-50 * (1 - inT) + 50 * outT, 0),
            child: child,
          ),
        );
      },
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          decoration: BoxDecoration(
            color: C.rivalInk,
            borderRadius: BorderRadius.circular(999),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x59C2410C),
                  blurRadius: 18,
                  offset: Offset(0, 6))
            ],
          ),
          child: Text(
              resting
                  ? L('라이벌 휴식', 'Rival rests')
                  : count > 1
                      ? L('라이벌 차례 ×$count', 'Rival turn ×$count')
                      : L('라이벌 차례', 'Rival turn'),
              style: ts(15, w: FontWeight.w800, c: Colors.white)),
        ),
      ),
    );
  }
}

/// 물살·얼음·습격처럼 판에서 저절로 일어난 일을 알리는 띠.
class _EventToast extends StatelessWidget {
  const _EventToast({super.key, required this.event});
  final StageRule event;

  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = switch (event) {
      StageRule.tide => (
          Icons.waves_rounded,
          L('물살에 돌이 밀렸어요', 'The tide moved the stones'),
          const Color(0xFF0369A1)
        ),
      StageRule.melt => (
          Icons.ac_unit_rounded,
          L('얼음이 하나 녹았어요', 'An ice cell melted'),
          const Color(0xFF0369A1)
        ),
      StageRule.raid => (
          Icons.local_fire_department_rounded,
          L('내 돌 하나를 빼앗겼어요', 'You lost a stone'),
          C.rivalInk
        ),
      _ => (
          Icons.lock_rounded,
          L('이끼가 번졌어요', 'The moss spread'),
          const Color(0xFF475569)
        ),
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1900),
      builder: (_, t, child) => Opacity(
        opacity: (t / 0.12).clamp(0.0, 1.0) *
            (1 - ((t - 0.8) / 0.2).clamp(0.0, 1.0)),
        child: child,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 6),
          Text(text, style: ts(14, c: Colors.white)),
        ]),
      ),
    );
  }
}

/// 유물을 고른 직후 잠깐 떠오르는 알림.
class _RelicToast extends StatelessWidget {
  const _RelicToast({super.key, required this.relic});
  final Relic relic;

  @override
  Widget build(BuildContext context) {
    final d = relicDefs[relic]!;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 2200),
      builder: (_, t, child) {
        final inT = (t / 0.15).clamp(0.0, 1.0);
        final outT = ((t - 0.75) / 0.25).clamp(0.0, 1.0);
        return Opacity(
          opacity: inT * (1 - outT),
          child: Transform.scale(
              scale: 0.8 + 0.2 * Curves.easeOutBack.transform(inT),
              child: child),
        );
      },
      child: Center(
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
          decoration: BoxDecoration(
            color: C.text,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            RelicIcon(relic, size: 28),
            const SizedBox(width: 8),
            Text(L('${d.name} 획득', 'Got ${d.name}'),
                style: ts(14, c: Colors.white)),
          ]),
        ),
      ),
    );
  }
}

/// 점수 막대: 지금 예상 점수와 목표, 별 세 칸. 점수가 오르면 숫자가 튀고 '+N'이 떠오른다.
class _ScoreBar extends StatefulWidget {
  const _ScoreBar(
      {required this.total, required this.target, this.peeking = false});
  final bool peeking;
  final int total;
  final int target;

  @override
  State<_ScoreBar> createState() => _ScoreBarState();
}

class _ScoreBarState extends State<_ScoreBar> {
  int _gain = 0;
  int _gainKey = 0;

  @override
  void didUpdateWidget(covariant _ScoreBar old) {
    super.didUpdateWidget(old);
    final diff = widget.total - old.total;
    if (diff != 0) {
      _gain = diff;
      _gainKey++;
    }
  }

  @override
  Widget build(BuildContext context) {
    // 막대 끝 = 별 3개 점수(목표의 2배).
    final full = starNeed(widget.target, 3);
    final pct = (widget.total / full).clamp(0.0, 1.0);
    final reached = widget.total >= widget.target;
    return SizedBox(
      height: 54,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(_gainKey),
              tween: Tween(begin: 1.3, end: 1),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              builder: (_, t, child) => Transform.scale(
                  scale: _gainKey == 0 ? 1 : t,
                  alignment: Alignment.bottomLeft,
                  child: child),
              child: Text('${widget.total}',
                  style: ts(26,
                      w: FontWeight.w800,
                      h: 1,
                      c: reached ? C.primaryInk : C.text)),
            ),
            const SizedBox(width: 8),
            if (_gainKey > 0 && _gain != 0)
              TweenAnimationBuilder<double>(
                key: ValueKey('g$_gainKey'),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                builder: (_, t, child) =>
                    Opacity(opacity: (2 - 2 * t).clamp(0.0, 1.0), child: child),
                child: Text(_gain > 0 ? '+$_gain' : '−${-_gain}',
                    style: ts(15,
                        w: FontWeight.w800,
                        c: _gain > 0 ? const Color(0xFFD97706) : C.rivalInk)),
              ),
            const Spacer(),
            Text(L('목표 ${widget.target}', 'Goal ${widget.target}'),
                style: ts(13, w: FontWeight.w700, c: C.muted)),
            const SizedBox(width: 6),
            // 누르고 있으면 판 위 숫자가 보인다는 표시.
            Icon(Icons.visibility_rounded,
                size: 15,
                color: widget.peeking ? C.primaryInk : const Color(0xFFC3C9D3)),
          ],
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 16,
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            return Stack(clipBehavior: Clip.none, children: [
              Positioned(
                left: 0,
                right: 0,
                top: 4,
                height: 8,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: C.surface,
                        borderRadius: BorderRadius.circular(999))),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                left: 0,
                top: 4,
                height: 8,
                width: w * pct,
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        color: reached ? C.gold : C.primary,
                        borderRadius: BorderRadius.circular(999))),
              ),
              for (var k = 1; k <= 3; k++)
                Positioned(
                  left:
                      w * starNeed(widget.target, k) / full - (k == 3 ? 18 : 9),
                  top: -1,
                  child: Icon(Icons.star_rounded,
                      size: 18,
                      color: widget.total >= starNeed(widget.target, k)
                          ? const Color(0xFFF59E0B)
                          : const Color(0xFFC3C9D3)),
                ),
            ]);
          }),
        ),
      ]),
    );
  }
}
