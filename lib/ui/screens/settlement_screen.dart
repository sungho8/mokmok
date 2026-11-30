import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/scoring.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';

enum _Kind { mine, cross, rival }

class _Step {
  _Step(this.kind, this.delta, {this.line, this.label = '', this.formula = ''});
  final _Kind kind;
  final int delta;
  final LineResult? line;
  final String label;
  final String formula;

  bool get big =>
      kind == _Kind.mine && line != null && (line!.mult >= 2 || line!.total >= 10);
}

/// 정산: 작은 줄부터 큰 줄 순서로 하나씩 터뜨린다. 탭하면 건너뛰기.
class SettlementScreen extends StatefulWidget {
  const SettlementScreen({super.key, required this.c});
  final GameController c;

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen>
    with TickerProviderStateMixin {
  late final List<_Step> steps;
  int shown = 0; // 지금까지 보여 준 단계 수
  int total = 0;
  int prevTotal = 0;
  bool done = false;
  Timer? _timer;
  late final AnimationController shake;
  late final AnimationController confetti;
  late final AnimationController counter;

  RoundResult get r => widget.c.result!;
  int get target => widget.c.stage!.target;

  @override
  void initState() {
    super.initState();
    shake = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    confetti = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600));
    counter = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    steps = [
      for (final l in r.mine)
        _Step(_Kind.mine, l.total,
            line: l,
            label: [l.lengthLabel, ...l.tags].join(' · '),
            formula: l.formula),
      if (r.crossBonus > 0)
        _Step(_Kind.cross, r.crossBonus,
            label: '교차로 · 교차한 돌 ${r.crossCount}개',
            formula: '${r.crossCount} × 5'),
      for (final l in r.rival)
        _Step(_Kind.rival, -l.total,
            line: l, label: '라이벌 ${l.lengthLabel}', formula: '${l.total}'),
    ];
    _timer = Timer(const Duration(milliseconds: 600), _next);
  }

  Duration _delayFor(int i) {
    final ms = max(300, (720 * pow(0.9, i)).round());
    final step = steps[i];
    return Duration(milliseconds: step.big ? ms + 280 : ms);
  }

  void _next() {
    if (!mounted) return;
    if (shown >= steps.length) {
      _finish();
      return;
    }
    final st = steps[shown];
    setState(() {
      prevTotal = total;
      total += st.delta;
      shown++;
    });
    counter.forward(from: 0);
    if (st.big) shake.forward(from: 0);
    _timer = Timer(_delayFor(shown - 1), _next);
  }

  void _finish() {
    if (done) return;
    _timer?.cancel();
    setState(() {
      shown = steps.length;
      prevTotal = total;
      total = r.total;
      done = true;
    });
    counter.forward(from: 1);
    if (widget.c.lastPassed) {
      confetti.forward(from: 0);
    } else {
      shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    shake.dispose();
    confetti.dispose();
    counter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.stage!;
    final current = shown > 0 && !done ? steps[shown - 1] : null;
    final revealedMine = <int>{};
    final revealedRival = <int>{};
    for (var i = 0; i < shown; i++) {
      final l = steps[i].line;
      if (l == null) continue;
      (l.line.mine ? revealedMine : revealedRival).addAll(l.line.cells);
    }
    final visible = steps.take(shown).toList().reversed.toList();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: done ? null : _finish,
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('스테이지 ${s.def.number} · 정산',
                    style: ts(14, w: FontWeight.w400, c: C.muted)),
                const SizedBox(height: 2),
                Text(done ? (c.lastPassed ? '통과!' : '아쉬워요') : '판이 가득 찼어요',
                    style: ts(26, w: FontWeight.w800)),
                const SizedBox(height: 12),
                Center(
                  child: BoardView(
                    board: s.board,
                    width: 230,
                    enabled: false,
                    mineLine: revealedMine,
                    rivalLine: revealedRival,
                    focus: current?.line?.line.cells.toSet() ?? const {},
                  ),
                ),
                const SizedBox(height: 14),
                _totalBlock(),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final st in visible)
                        PopIn(
                          key: ValueKey(st),
                          from: st.big ? 0.4 : 0.8,
                          child: _row(st),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedOpacity(
                  opacity: done ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: done
                      ? BigButton(
                          label: c.lastPassed
                              ? (c.run!.isLastStage ? '런 완료' : '유물 고르기')
                              : '결과 보기',
                          dark: true,
                          onTap: c.afterSettlement)
                      : Center(
                          child: Text('화면을 누르면 건너뛰어요',
                              style: ts(12, w: FontWeight.w400, c: C.muted))),
                ),
              ],
            ),
          ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: confetti,
              builder: (_, __) => CustomPaint(
                size: Size.infinite,
                painter: _ConfettiPainter(confetti.value),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalBlock() {
    final passed = total >= target;
    final pct = (total / target).clamp(0.0, 1.0);
    final last = shown > 0 ? steps[shown - 1] : null;
    return AnimatedBuilder(
      animation: Listenable.merge([shake, counter]),
      builder: (_, __) {
        final t = shake.value;
        final dx = sin(t * pi * 7) * 7 * (1 - t);
        final value =
            (prevTotal + (total - prevTotal) * Curves.easeOut.transform(counter.value))
                .round();
        final bump = 1 + 0.18 * sin(counter.value * pi) * (last?.big == true ? 1.6 : 1);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: done
                  ? (widget.c.lastPassed ? C.primary : const Color(0xFFFEE2E2))
                  : (passed ? C.primarySoft : C.surface),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Transform.scale(
                      scale: bump,
                      alignment: Alignment.bottomLeft,
                      child: Text('$value',
                          style: ts(40,
                              w: FontWeight.w800,
                              h: 1,
                              c: done && !widget.c.lastPassed
                                  ? C.danger
                                  : C.text)),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text('/ $target',
                          style: ts(16, c: C.muted)),
                    ),
                    const Spacer(),
                    if (done)
                      PopIn(
                        from: 0.3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: widget.c.lastPassed ? Colors.white : C.danger,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                              widget.c.lastPassed
                                  ? '통과'
                                  : '${target - r.total}점 부족',
                              style: ts(14,
                                  w: FontWeight.w800,
                                  c: widget.c.lastPassed
                                      ? C.primaryInk
                                      : Colors.white)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 6,
                    child: Stack(children: [
                      Container(color: Colors.white),
                      AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOut,
                        widthFactor: pct,
                        child: Container(
                            color: passed ? C.primaryInk : C.primary),
                      ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _row(_Step st) {
    final isRival = st.kind == _Kind.rival;
    final chipBg = isRival
        ? C.rivalSoft
        : (st.line?.line.length == 5 || st.big ? C.line : C.surface);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: st.big ? 12 : 9),
      decoration: BoxDecoration(
        color: st.big ? const Color(0xFFFFFBEB) : Colors.transparent,
        border: Border.all(color: st.big ? C.line : C.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
                color: chipBg, borderRadius: BorderRadius.circular(6)),
            child: Text(
                st.kind == _Kind.cross
                    ? '보너스'
                    : (st.line?.lengthLabel ?? ''),
                style: ts(12, w: FontWeight.w800)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              st.kind == _Kind.mine
                  ? (st.line!.tags.isEmpty ? '기본' : st.line!.tags.join(' · '))
                  : st.label,
              overflow: TextOverflow.ellipsis,
              style: ts(13, w: FontWeight.w400, c: C.muted),
            ),
          ),
          Text(isRival ? '' : '${st.formula} = ',
              style: ts(12, w: FontWeight.w400, c: C.muted)),
          Text(isRival ? '−${-st.delta}' : '+${st.delta}',
              style: ts(st.big ? 20 : 16,
                  w: FontWeight.w800, c: isRival ? C.rivalInk : C.text)),
        ],
      ),
    );
  }
}

/// 플랫한 색종이 조각.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t);
  final double t;
  static final _rng = Random(7);
  static final _parts = List.generate(48, (i) {
    return (
      _rng.nextDouble(), // x
      _rng.nextDouble() * 0.4, // delay
      0.6 + _rng.nextDouble() * 0.8, // speed
      _rng.nextDouble() * pi, // rot
      i % 4,
    );
  });
  static const _colors = [C.primary, C.line, C.rival, Color(0xFF60A5FA)];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (final (x, delay, speed, rot, ci) in _parts) {
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final y = -20 + p * speed * size.height;
      final dx = x * size.width + sin(p * 6 + rot) * 18;
      canvas.save();
      canvas.translate(dx, y);
      canvas.rotate(rot + p * 6);
      final paint = Paint()..color = _colors[ci].withValues(alpha: 1 - p * 0.6);
      if (ci.isEven) {
        canvas.drawRect(const Rect.fromLTWH(-5, -3, 10, 6), paint);
      } else {
        canvas.drawCircle(Offset.zero, 4, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
