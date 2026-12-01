import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

  Heat get heat => kind == _Kind.mine ? heatFor(delta) : Heat.low;
  bool get big => kind == _Kind.mine && heat.index >= Heat.high.index;
}

/// 정산.
/// 1. 작은 줄부터 큰 줄 순서로, 줄마다 빛줄기가 뻗어 나간 뒤 "쾅" 하고 점수가 꽂힌다.
/// 2. 큰 줄일수록 콜아웃·화면 번쩍임·흔들림이 세지고 템포가 느려져 기대감을 만든다.
/// 3. 목표를 넘는 순간 바로 "목표 돌파!" + 색종이. 라이벌 줄이 깎으면 다시 아래로 떨어질 수도 있다.
/// 4. 마지막에 도장(통과/실패)이 찍힌다. 탭하면 건너뛰기.
class SettlementScreen extends StatefulWidget {
  const SettlementScreen({super.key, required this.c});
  final GameController c;

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends State<SettlementScreen>
    with TickerProviderStateMixin {
  late final List<_Step> steps;

  /// 빛줄기가 뻗어 나가는 중인 단계 (없으면 -1).
  int sweeping = -1;

  /// 점수가 꽂힌 단계 수.
  int landed = 0;
  int total = 0;
  int prevTotal = 0;
  bool done = false;
  bool goalShown = false;
  Timer? _timer;

  late final AnimationController shake;
  late final AnimationController counter;
  late final AnimationController sweep;
  late final AnimationController flash;
  late final AnimationController goalFx;
  late final AnimationController stamp;
  late final AnimationController finalFx;

  RoundResult get r => widget.c.result!;
  int get target => widget.c.stage!.target;
  bool get passed => widget.c.lastPassed;

  @override
  void initState() {
    super.initState();
    shake = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 460));
    counter = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    sweep = AnimationController(vsync: this);
    flash = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    goalFx = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    stamp = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 520));
    finalFx = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200));
    steps = [
      for (final l in r.mine)
        _Step(_Kind.mine, l.total,
            line: l,
            label: [l.lengthLabel, ...l.tags].join(' · '),
            formula: l.formula),
      for (final b in r.bonuses)
        _Step(_Kind.cross, b.value, label: b.label, formula: b.formula),
      for (final l in r.rival)
        _Step(_Kind.rival, -l.total,
            line: l, label: '라이벌 ${l.lengthLabel}', formula: '${l.total}'),
    ];
    _timer = Timer(const Duration(milliseconds: 650), _next);
  }

  // ── 타이밍 ─────────────────────────────────────────

  int _sweepMs(_Step st) {
    if (st.line == null) return 120;
    if (st.kind == _Kind.rival) return 200;
    return switch (st.heat) {
      Heat.low => 200,
      Heat.mid => 280,
      Heat.high => 420,
      Heat.epic => 560,
    };
  }

  int _holdMs(int i, _Step st) {
    if (st.kind == _Kind.rival) return max(260, (420 * pow(0.9, i)).round());
    final base = max(260, (560 * pow(0.9, i)).round());
    return base +
        switch (st.heat) {
          Heat.low => 0,
          Heat.mid => 120,
          Heat.high => 420,
          Heat.epic => 700,
        };
  }

  void _next() {
    if (!mounted || done) return;
    if (landed >= steps.length) {
      _finish();
      return;
    }
    final i = landed;
    final st = steps[i];
    setState(() => sweeping = i);
    sweep.duration = Duration(milliseconds: _sweepMs(st));
    sweep.forward(from: 0);
    _timer = Timer(Duration(milliseconds: _sweepMs(st)), () => _land(i));
  }

  void _land(int i) {
    if (!mounted || done) return;
    final st = steps[i];
    setState(() {
      sweeping = -1;
      landed = i + 1;
      prevTotal = total;
      total += st.delta;
    });
    counter.forward(from: 0);
    if (st.kind == _Kind.rival) {
      shake.forward(from: 0.5);
      HapticFeedback.lightImpact();
    } else if (st.big) {
      shake.forward(from: 0);
      flash.forward(from: 0);
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    final crossedUp = prevTotal < target && total >= target;
    if (crossedUp && !goalShown) {
      goalShown = true;
      goalFx.forward(from: 0);
      HapticFeedback.mediumImpact();
    }
    _timer = Timer(Duration(milliseconds: _holdMs(i, st)), _next);
  }

  void _finish() {
    if (done) return;
    _timer?.cancel();
    sweep.stop();
    setState(() {
      sweeping = -1;
      landed = steps.length;
      prevTotal = total;
      total = r.total;
      done = true;
    });
    counter.forward(from: 1);
    stamp.forward(from: 0);
    if (passed) {
      finalFx.forward(from: 0);
      flash.forward(from: 0);
      HapticFeedback.heavyImpact();
    } else {
      shake.forward(from: 0);
      HapticFeedback.mediumImpact();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final a in [shake, counter, sweep, flash, goalFx, stamp, finalFx]) {
      a.dispose();
    }
    super.dispose();
  }

  // ── 화면 ───────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final s = widget.c.stage!;
    final landedLines = [
      for (var i = 0; i < landed; i++)
        if (steps[i].line != null) steps[i].line!,
    ];
    final current = sweeping >= 0 ? steps[sweeping] : null;
    final last = landed > 0 ? steps[landed - 1] : null;
    final mineCount = steps.where((e) => e.kind != _Kind.rival).length;
    final inRival = last?.kind == _Kind.rival || current?.kind == _Kind.rival;

    String title;
    if (done) {
      title = passed ? '통과!' : '아쉬워요';
    } else if (inRival) {
      title = '라이벌 줄 차감';
    } else if (steps.isEmpty) {
      title = '줄이 없어요';
    } else {
      final n = min(mineCount, max(landed, sweeping + 1));
      title = '줄 계산 중 · $n/$mineCount';
    }

    return LayoutBuilder(builder: (context, box) {
      final boardW = min(box.maxWidth - 40, box.maxHeight * 0.42)
          .clamp(200.0, 340.0)
          .toDouble();
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: done ? null : _finish,
        child: AnimatedBuilder(
          animation:
              Listenable.merge([shake, flash, sweep, goalFx, stamp, finalFx]),
          builder: (context, _) {
            final st = shake.value;
            final amp = last?.heat == Heat.epic ? 11.0 : 7.0;
            final dx =
                st == 0 || st == 1 ? 0.0 : sin(st * pi * 8) * amp * (1 - st);
            final dy = st == 0 || st == 1
                ? 0.0
                : cos(st * pi * 6) * amp * 0.4 * (1 - st);
            return Stack(
              children: [
                Transform.translate(
                  offset: Offset(dx, dy),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('스테이지 ${s.def.number} · 정산',
                            style: ts(14, w: FontWeight.w400, c: C.muted)),
                        const SizedBox(height: 2),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Text(title,
                              key: ValueKey(title.split('·').first),
                              style: ts(24,
                                  w: FontWeight.w800,
                                  c: inRival && !done ? C.rivalInk : C.text)),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              BoardView(
                                board: s.board,
                                width: boardW,
                                enabled: false,
                                lines: landedLines,
                                focusLine: current?.line,
                                focusProgress:
                                    Curves.easeOutCubic.transform(sweep.value),
                              ),
                              if (done) _stamp(boardW),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _totalBlock(),
                        const SizedBox(height: 10),
                        Expanded(child: _callout(last)),
                        const SizedBox(height: 8),
                        _ledger(),
                        const SizedBox(height: 10),
                        AnimatedOpacity(
                          opacity: done ? 1 : 0,
                          duration: const Duration(milliseconds: 250),
                          child: done
                              ? BigButton(
                                  label: '결과 보기',
                                  dark: true,
                                  onTap: widget.c.afterSettlement)
                              : Center(
                                  child: Text('화면을 누르면 건너뛰어요',
                                      style: ts(12,
                                          w: FontWeight.w400, c: C.muted))),
                        ),
                      ],
                    ),
                  ),
                ),
                // 화면 번쩍
                IgnorePointer(
                  child: Container(
                    color: (last?.heat == Heat.epic
                            ? rainbow(flash.value, s: 0.4)
                            : Colors.white)
                        .withValues(
                            alpha: flash.isAnimating
                                ? 0.65 * (1 - flash.value)
                                : 0.0),
                  ),
                ),
                // 목표 돌파 / 최종 색종이
                IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _ConfettiPainter(goalFx.value, seed: 3, count: 36),
                  ),
                ),
                IgnorePointer(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _ConfettiPainter(finalFx.value,
                        seed: 9, count: 90, cannon: true),
                  ),
                ),
                if (goalFx.isAnimating) _goalBanner(goalFx.value),
              ],
            );
          },
        ),
      );
    });
  }

  Widget _goalBanner(double t) {
    final inT = Curves.easeOutBack.transform((t / 0.25).clamp(0.0, 1.0));
    final out = t > 0.75 ? (1 - (t - 0.75) / 0.25) : 1.0;
    return Positioned(
      top: 70,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: Opacity(
          opacity: out.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.4 + 0.6 * inT,
            child: Center(
              child: Transform.rotate(
                angle: -0.06,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: C.primary,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                          color: C.primary.withValues(alpha: 0.5),
                          blurRadius: 24,
                          spreadRadius: 2),
                    ],
                  ),
                  child: Text('목표 돌파!',
                      style: ts(22, w: FontWeight.w800, c: C.onPrimary)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _stamp(double boardW) {
    final t = stamp.value;
    final e = Curves.easeOutBack.transform(t);
    final scale = 2.6 - 1.6 * e;
    final color = passed ? C.primaryInk : C.danger;
    final excess = r.total - target;
    final size = boardW * 0.52;
    return IgnorePointer(
      child: Opacity(
        opacity: (t * 3).clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: -0.32 + 0.18 * e,
          child: Transform.scale(
            scale: scale,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.88),
                border: Border.all(color: color, width: 5),
                boxShadow: [
                  BoxShadow(
                      color: color.withValues(alpha: 0.25), blurRadius: 18),
                ],
              ),
              child: Container(
                margin: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 1.5),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(passed ? '통과' : '실패',
                        style: ts(size * 0.26,
                            w: FontWeight.w800, c: color, h: 1)),
                    const SizedBox(height: 4),
                    Text(
                        passed
                            ? (excess > 0 ? '+$excess 초과' : '딱 맞춤!')
                            : '${-excess}점 부족',
                        style: ts(size * 0.1, w: FontWeight.w800, c: color)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _totalBlock() {
    final reached = total >= target;
    final pct = (total / target).clamp(0.0, 1.0);
    final last = landed > 0 ? steps[landed - 1] : null;
    return AnimatedBuilder(
      animation: counter,
      builder: (_, __) {
        final value = (prevTotal +
                (total - prevTotal) * Curves.easeOut.transform(counter.value))
            .round();
        final heatBoost = last == null ? 1.0 : 1.0 + last.heat.index * 0.5;
        final bump = 1 + 0.16 * sin(counter.value * pi) * heatBoost;
        final hot = last != null && last.big && counter.isAnimating;
        final drop = last?.kind == _Kind.rival && counter.isAnimating;
        Color bg;
        if (done) {
          bg = passed ? C.primary : const Color(0xFFFEE2E2);
        } else if (hot) {
          bg = last.heat == Heat.epic
              ? rainbow(counter.value, s: 0.35)
              : const Color(0xFFFEF3C7);
        } else if (drop) {
          bg = const Color(0xFFFFEDD5);
        } else {
          bg = reached ? C.primarySoft : C.surface;
        }
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            boxShadow: hot
                ? [
                    BoxShadow(
                        color:
                            C.gold.withValues(alpha: 0.5 * (1 - counter.value)),
                        blurRadius: 22,
                        spreadRadius: 2)
                  ]
                : null,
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
                        style: ts(42,
                            w: FontWeight.w800,
                            h: 1,
                            c: done && !passed
                                ? C.danger
                                : (drop ? C.rivalInk : C.text))),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('/ $target', style: ts(16, c: C.muted)),
                  ),
                  const Spacer(),
                  if (!done && reached)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                          color: C.primaryInk,
                          borderRadius: BorderRadius.circular(999)),
                      child: Text('목표 달성 중',
                          style: ts(12, w: FontWeight.w800, c: Colors.white)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Stack(children: [
                    Container(color: Colors.white),
                    AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 380),
                      curve: Curves.easeOutBack,
                      widthFactor: pct,
                      child:
                          Container(color: reached ? C.primaryInk : C.primary),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 방금 꽂힌 줄을 크게 보여 준다. 큰 줄일수록 크게, 세게.
  Widget _callout(_Step? st) {
    if (done) {
      final mine = steps.where((e) => e.kind != _Kind.rival);
      final riv = steps.where((e) => e.kind == _Kind.rival);
      final lines = mine.where((e) => e.kind == _Kind.mine);
      final best = lines.isEmpty ? 0 : lines.map((e) => e.delta).reduce(max);
      return Center(
        child: PopIn(
          child: Text(
            '내 줄 ${lines.length}개 +${mine.fold(0, (a, e) => a + e.delta)}'
            '  ·  라이벌 ${riv.length}개 −${riv.fold(0, (a, e) => a - e.delta)}'
            '${best > 0 ? '\n최고 한 줄 $best점' : ''}',
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w400, c: C.muted, h: 1.5),
          ),
        ),
      );
    }
    if (st == null) return const SizedBox.shrink();

    final isRival = st.kind == _Kind.rival;
    final h = st.heat;
    final big = st.big;
    final scoreText = isRival ? '−${-st.delta}' : '+${st.delta}';
    final scoreColor = isRival
        ? C.rivalInk
        : switch (h) {
            Heat.low => C.text,
            Heat.mid => const Color(0xFFB45309),
            Heat.high => const Color(0xFFB45309),
            Heat.epic => const Color(0xFF7C3AED),
          };
    final scoreSize = isRival ? 30.0 : 28.0 + h.index * 10.0;
    final word = isRival ? '' : heatWord(h);
    final sub = st.kind == _Kind.mine
        ? (st.line!.tags.isEmpty ? '기본 점수' : st.line!.tags.join(' · '))
        : st.label;
    final chip = st.kind == _Kind.cross
        ? '보너스'
        : (isRival ? '라이벌 ${st.line!.lengthLabel}' : st.line!.lengthLabel);

    return Center(
      child: TweenAnimationBuilder<double>(
        key: ValueKey('callout-$landed'),
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: big ? 520 : 320),
        curve: Curves.easeOutBack,
        builder: (_, t, child) => Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.scale(
              scale: big ? 1.7 - 0.7 * t : 0.85 + 0.15 * t, child: child),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isRival
                        ? C.rivalSoft
                        : (h.index >= Heat.mid.index ? C.line : C.surface),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(chip, style: ts(13, w: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(sub,
                      overflow: TextOverflow.ellipsis,
                      style: ts(13, w: FontWeight.w400, c: C.muted)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!isRival && st.formula != '${st.delta}')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6, right: 8),
                        child: Text('${st.formula} =',
                            style: ts(16, w: FontWeight.w400, c: C.muted)),
                      ),
                    h == Heat.epic && !isRival
                        ? ShaderMask(
                            shaderCallback: (rect) => LinearGradient(colors: [
                              for (var k = 0; k < 5; k++)
                                rainbow(k / 5 + flash.value)
                            ]).createShader(rect),
                            child: Text(scoreText,
                                style: ts(scoreSize,
                                    w: FontWeight.w800, h: 1, c: Colors.white)),
                          )
                        : Text(scoreText,
                            style: ts(scoreSize,
                                w: FontWeight.w800, h: 1, c: scoreColor)),
                  ],
                ),
                if (word.isNotEmpty)
                  Positioned(
                    right: -18,
                    top: -16,
                    child: Transform.rotate(
                      angle: 0.18,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color:
                              h == Heat.epic ? const Color(0xFF7C3AED) : C.gold,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(word,
                            style: ts(12,
                                w: FontWeight.w800,
                                c: h == Heat.epic
                                    ? Colors.white
                                    : const Color(0xFF78350F))),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 지금까지 꽂힌 점수를 작은 칩으로 쌓는다.
  Widget _ledger() {
    return SizedBox(
      height: 26,
      child: ListView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        children: [
          for (var i = landed - 1; i >= 0; i--)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: PopIn(
                  key: ValueKey('ledger-$i'),
                  from: 0.3,
                  child: _mini(steps[i])),
            ),
        ],
      ),
    );
  }

  Widget _mini(_Step st) {
    final isRival = st.kind == _Kind.rival;
    final (bg, fg) = isRival
        ? (C.rivalSoft, C.rivalInk)
        : switch (st.heat) {
            Heat.low => (C.surface, C.text),
            Heat.mid => (C.line, const Color(0xFF78350F)),
            Heat.high => (C.gold, const Color(0xFF78350F)),
            Heat.epic => (const Color(0xFF7C3AED), Colors.white),
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(isRival ? '−${-st.delta}' : '+${st.delta}',
          style: ts(12, w: FontWeight.w800, c: fg)),
    );
  }
}

/// 플랫한 색종이. cannon 이면 아래 양쪽에서 터져 올라왔다가 떨어진다.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t,
      {required int seed, required int count, this.cannon = false})
      : _parts = _make(seed, count);
  final double t;
  final bool cannon;
  final List<(double, double, double, double, int)> _parts;

  static final Map<int, List<(double, double, double, double, int)>> _cache =
      {};
  static List<(double, double, double, double, int)> _make(
          int seed, int count) =>
      _cache.putIfAbsent(seed * 1000 + count, () {
        final rng = Random(seed);
        return List.generate(count, (i) {
          return (
            rng.nextDouble(), // x / 각도
            rng.nextDouble() * 0.3, // delay
            0.6 + rng.nextDouble() * 0.8, // speed
            rng.nextDouble() * pi, // rot
            i % 5,
          );
        });
      });

  static const _colors = [
    C.primary,
    C.line,
    C.rival,
    Color(0xFF60A5FA),
    Color(0xFFA855F7),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (var k = 0; k < _parts.length; k++) {
      final (x, delay, speed, rot, ci) = _parts[k];
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      double px, py;
      if (cannon) {
        final left = k.isEven;
        final ang = (-pi / 2) + (left ? 1 : -1) * (0.25 + x * 0.55);
        final v = size.height * (0.9 + speed * 0.5);
        px = (left ? 0 : size.width) + cos(ang) * v * p;
        py = size.height + sin(ang) * v * p + 0.5 * size.height * 2.2 * p * p;
      } else {
        py = -20 + p * speed * size.height;
        px = x * size.width + sin(p * 6 + rot) * 18;
      }
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(rot + p * 8);
      final paint = Paint()..color = _colors[ci].withValues(alpha: 1 - p * 0.5);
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
