import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/relics.dart';
import '../../core/scoring.dart';
import '../../game_controller.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';
import '../widgets/relic_view.dart';

/// 정산 — 밤 무대.
/// 작은 줄부터 빛줄기가 칸을 긋고, 점수 칩이 위 총점으로 날아가 꽂힌다.
/// 15점 이상 줄은 "점수 × 배율" 계산을 칩으로 쌓은 뒤 터지고, 40점 이상은 무지개·번쩍·흔들림.
/// 내 줄이 이어지면 콤보, 라이벌 줄이 나오면 콤보가 끊긴다.
/// 총점이 목표를 넘는 순간 목표선이 깨지며 "목표 돌파!" 띠 + 색종이.
/// 마지막에 아래에서 결과 패널이 올라오고 별이 찍힌다. 화면을 누르면 건너뛴다.
/// 모션 기준: 디자인 캔버스 "▶ 모션 프로토타입".
class SettlementScreen extends StatefulWidget {
  const SettlementScreen({super.key, required this.c});
  final GameController c;

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

enum _Kind { mine, bonus, rival }

enum _Phase { idle, sweep, calc, bonus, land }

class _Step {
  _Step.mine(LineResult this.line)
      : kind = _Kind.mine,
        delta = line.total,
        bonus = null;
  _Step.rival(LineResult this.line)
      : kind = _Kind.rival,
        delta = -line.total,
        bonus = null;
  _Step.bonus(Bonus this.bonus)
      : kind = _Kind.bonus,
        delta = bonus.value,
        line = null;

  final _Kind kind;
  final int delta;
  final LineResult? line;
  final Bonus? bonus;

  Heat get heat => kind == _Kind.mine ? heatFor(delta) : Heat.low;
  bool get big => kind == _Kind.mine && heat.index >= Heat.high.index;
  bool get epic => kind == _Kind.mine && heat == Heat.epic;

  String get head => switch (kind) {
        _Kind.mine => line!.lengthLabel,
        _Kind.rival => '라이벌 ${line!.lengthLabel}',
        _Kind.bonus => '유물 보너스',
      };

  String get sub => switch (kind) {
        _Kind.mine => line!.tags.isEmpty ? '기본 점수' : line!.tags.join(' · '),
        _Kind.rival => line!.tags.join(' · '),
        _Kind.bonus => bonus!.label,
      };

  String get deltaText => delta < 0 ? '−${-delta}' : '+$delta';

  /// 이 단계에서 발동하는 유물과 꼬리표.
  Map<Relic, String> get relicHits {
    if (kind == _Kind.bonus) {
      return {if (bonus!.relic != null) bonus!.relic!: '발동!'};
    }
    final out = <Relic, String>{};
    for (final p in line!.parts) {
      if (p.relic == null) continue;
      out[p.relic!] = p.value == 0 ? '막음!' : p.valueText;
    }
    return out;
  }
}

/// 정산 화면이 넘치지 않는 최소 높이. 이보다 작으면 스크롤.
const kSettleMinH = 640.0;

class _SettlementScreenState extends State<SettlementScreen>
    with TickerProviderStateMixin {
  late final List<_Step> steps;
  late final List<Relic> relics;

  // 진행 상태
  int _gen = 0;
  double speed = 1;
  _Phase phase = _Phase.idle;
  int cur = -1;
  int calcN = 0;
  int landed = 0;
  int total = 0;
  int prevTotal = 0;
  int combo = 0;
  int maxCombo = 0;
  int comboK = 0;
  bool goalHit = false;
  bool done = false;
  int starN = 0;
  final List<int> ledger = [];
  Map<Relic, String> relicTags = {};
  final Map<Relic, int> relicK = {};
  int landK = 0;
  int flyK = 0;
  Offset flyFrom = Offset.zero;
  Offset flyTo = Offset.zero;

  final _rootKey = GlobalKey();
  final _totalKey = GlobalKey();
  final _bigKey = GlobalKey();
  final _boardKey = GlobalKey();

  late final AnimationController loop; // 계속 도는 연출 (무지개, 빛살, 콤보 불꽃)
  late final AnimationController sweep;
  late final AnimationController counter;
  late final AnimationController shake;
  late final AnimationController flash;
  late final AnimationController fly;
  late final AnimationController goalFx;
  late final AnimationController confetti;
  late final AnimationController panel;

  bool epicFlash = false;

  RoundResult get r => widget.c.result!;
  int get target => widget.c.stage!.target;
  bool get passed => widget.c.lastPassed;
  _Step? get step => cur >= 0 && cur < steps.length ? steps[cur] : null;

  @override
  void initState() {
    super.initState();
    loop = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat();
    sweep = AnimationController(vsync: this);
    counter = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    shake = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 420));
    flash = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 520));
    fly = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 560));
    goalFx = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    confetti = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600));
    panel = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 520));
    relics = widget.c.run!.relics.toList();
    steps = [
      for (final l in r.mine) _Step.mine(l),
      for (final b in r.bonuses) _Step.bonus(b),
      for (final l in r.rival) _Step.rival(l),
    ];
    _run();
  }

  @override
  void dispose() {
    _gen++;
    for (final a in [
      loop,
      sweep,
      counter,
      shake,
      flash,
      fly,
      goalFx,
      confetti,
      panel
    ]) {
      a.dispose();
    }
    super.dispose();
  }

  // ── 타임라인 ─────────────────────────────────────────

  static const _sweepMs = [260, 340, 480, 720];
  static const _holdMs = [500, 650, 1000, 1500];

  Future<bool> _wait(int g, int ms) async {
    await Future<void>.delayed(Duration(milliseconds: (ms / speed).round()));
    return mounted && g == _gen && !done;
  }

  Future<void> _run() async {
    final g = ++_gen;
    if (!await _wait(g, 500)) return;
    for (var i = 0; i < steps.length; i++) {
      final st = steps[i];
      // 작은 줄이 많으면 점점 빨라진다.
      final quick = max(0.55, pow(0.9, i).toDouble());
      relicTags = {};

      if (st.kind == _Kind.bonus) {
        _fireRelics(st);
        setState(() {
          cur = i;
          phase = _Phase.bonus;
          calcN = 0;
        });
        HapticFeedback.selectionClick();
        if (!await _wait(g, 650)) return;
        final crossed = _land(i);
        if (crossed && !await _goal(g)) return;
        if (!await _wait(g, 1100)) return;
        continue;
      }

      final h = st.heat.index;
      final sweepMs = st.kind == _Kind.rival ? 300 : _sweepMs[h];
      setState(() {
        cur = i;
        phase = _Phase.sweep;
        calcN = 0;
      });
      sweep.duration = Duration(milliseconds: (sweepMs / speed).round());
      sweep.forward(from: 0);
      if (!await _wait(g, sweepMs)) return;

      if (st.big) {
        setState(() => phase = _Phase.calc);
        final n = _calcItems(st).length;
        for (var k = 1; k <= n; k++) {
          if (!await _wait(g, k == 1 ? 120 : 230)) return;
          setState(() => calcN = k);
          HapticFeedback.selectionClick();
        }
        if (!await _wait(g, st.epic ? 520 : 360)) return;
      }

      final crossed = _land(i);
      if (crossed) {
        if (!await _goal(g)) return;
      } else {
        final hold = st.kind == _Kind.rival
            ? 650 * quick
            : _holdMs[h] * (h <= 1 ? quick : 1.0);
        if (!await _wait(g, hold.round())) return;
      }
    }
    if (!await _wait(g, 300)) return;
    _finish();
  }

  void _fireRelics(_Step st) {
    final hits = st.relicHits;
    if (hits.isEmpty) return;
    relicTags = hits;
    for (final rl in hits.keys) {
      relicK[rl] = (relicK[rl] ?? 0) + 1;
    }
  }

  /// 점수가 꽂힌다. 목표를 처음 넘으면 true.
  bool _land(int i) {
    final st = steps[i];
    if (st.kind != _Kind.bonus) _fireRelics(st);
    final before = total;
    setState(() {
      phase = _Phase.land;
      landed = i + 1;
      prevTotal = total;
      total += st.delta;
      ledger.add(i);
      landK++;
      if (st.kind == _Kind.mine) {
        combo++;
        comboK++;
        maxCombo = max(maxCombo, combo);
      } else if (st.kind == _Kind.rival) {
        combo = 0;
      }
      epicFlash = st.epic;
    });
    counter.forward(from: 0);
    _startFly();
    if (st.kind == _Kind.rival) {
      shake.forward(from: 0.4);
      HapticFeedback.lightImpact();
    } else if (st.big) {
      shake.forward(from: 0);
      if (st.epic) flash.forward(from: 0);
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    return !goalHit && before < target && total >= target;
  }

  void _startFly() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
      final big = _bigKey.currentContext?.findRenderObject() as RenderBox?;
      final tot = _totalKey.currentContext?.findRenderObject() as RenderBox?;
      final brd = _boardKey.currentContext?.findRenderObject() as RenderBox?;
      if (root == null || tot == null) return;
      final to =
          tot.localToGlobal(tot.size.centerLeft(Offset.zero), ancestor: root) +
              const Offset(36, 0);
      final st = landed > 0 ? steps[landed - 1] : null;
      Offset from;
      if (st?.line != null && brd != null) {
        // 줄 가운데 칸에서 출발 (BoardView 와 같은 칸 계산).
        final b = widget.c.stage!.board;
        const pad = 10.0;
        final gap = b.width >= 8 ? 3.0 : (b.width >= 7 ? 4.0 : 6.0);
        final cell = (brd.size.width - pad * 2 - gap * (b.width - 1)) / b.width;
        final cells = st!.line!.line.cells;
        final mid = cells[cells.length ~/ 2];
        final local = Offset(pad + b.xOf(mid) * (cell + gap) + cell / 2,
            pad + b.yOf(mid) * (cell + gap) + cell / 2);
        from = brd.localToGlobal(local, ancestor: root);
      } else if (big != null && big.attached) {
        from = big.localToGlobal(big.size.center(Offset.zero), ancestor: root);
      } else {
        from = to + const Offset(0, 300);
      }
      setState(() {
        flyFrom = from;
        flyTo = to;
        flyK++;
      });
      fly.forward(from: 0);
    });
  }

  /// 목표 돌파: 0.26초 멈춤 → 목표선 파편 + 띠 + 색종이.
  Future<bool> _goal(int g) async {
    if (!await _wait(g, 260)) return false;
    setState(() => goalHit = true);
    goalFx.forward(from: 0);
    confetti.forward(from: 0);
    flash.forward(from: 0);
    shake.forward(from: 0);
    HapticFeedback.mediumImpact();
    return _wait(g, 2000);
  }

  void _finish() {
    _gen++;
    sweep.stop();
    setState(() {
      done = true;
      phase = _Phase.idle;
      cur = -1;
      relicTags = {};
      if (landed < steps.length || total != r.total) {
        // 건너뛰기
        prevTotal = total;
        total = r.total;
        landed = steps.length;
        ledger
          ..clear()
          ..addAll(List.generate(steps.length, (i) => i));
        maxCombo = _simulateMaxCombo();
        goalHit = total >= target;
        combo = 0;
      }
    });
    counter.forward(from: 0);
    final g = _gen;
    () async {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (!mounted || g != _gen) return;
      panel.forward(from: 0);
      if (passed) HapticFeedback.heavyImpact();
      if (!passed) {
        HapticFeedback.mediumImpact();
        return;
      }
      const gaps = [520, 380, 380];
      for (var k = 0; k < 3; k++) {
        await Future<void>.delayed(Duration(milliseconds: gaps[k]));
        if (!mounted || g != _gen) return;
        setState(() => starN = k + 1);
        if (total >= _starNeed(k)) HapticFeedback.mediumImpact();
      }
    }();
  }

  int _simulateMaxCombo() {
    var c = 0, m = 0;
    for (final s in steps) {
      if (s.kind == _Kind.mine) {
        c++;
        m = max(m, c);
      } else if (s.kind == _Kind.rival) {
        c = 0;
      }
    }
    return m;
  }

  void _replay({double? newSpeed}) {
    _gen++;
    for (final a in [sweep, counter, shake, flash, fly, goalFx, confetti]) {
      a.value = 0;
    }
    panel.value = 0;
    setState(() {
      if (newSpeed != null) speed = newSpeed;
      phase = _Phase.idle;
      cur = -1;
      calcN = 0;
      landed = 0;
      total = 0;
      prevTotal = 0;
      combo = 0;
      maxCombo = 0;
      goalHit = false;
      done = false;
      starN = 0;
      ledger.clear();
      relicTags = {};
      epicFlash = false;
    });
    _run();
  }

  int _starNeed(int k) => switch (k) {
        0 => target,
        1 => (target * 1.5).round(),
        _ => target * 2,
      };

  // ── 계산 칩 ──────────────────────────────────────────

  List<(String, int)> _calcItems(_Step st) {
    // (글자, 종류) 종류: 0 파랑, 1 진한 파랑(합), 2 빨강(배율), 3 연산자
    final l = st.line!;
    final items = <(String, int)>[('${l.lengthLabel} ${l.base}', 0)];
    final adds = l.parts.where((p) => p.kind == PartKind.add).toList();
    final mults = l.parts.where((p) => p.kind == PartKind.mult).toList();
    for (final p in adds) {
      items
        ..add(('+', 3))
        ..add(('${p.label} ${p.value}', 0));
    }
    if (adds.isNotEmpty) {
      items
        ..add(('=', 3))
        ..add(('${l.base + l.add}', 1));
    }
    for (final p in mults) {
      items
        ..add(('×', 3))
        ..add(('×${p.value} ${p.label}', 2));
    }
    return items;
  }

  // ── 화면 ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: done ? null : _finish,
      child: AnimatedBuilder(
        animation: Listenable.merge(
            [loop, sweep, shake, flash, fly, goalFx, confetti, panel]),
        builder: (context, _) => Stack(
          key: _rootKey,
          children: [
            Positioned.fill(child: _background()),
            Positioned.fill(child: _shaken(_content())),
            if (fly.isAnimating) _flyChip(),
            if (flash.isAnimating) _flash(),
            if (goalFx.isAnimating) _ribbon(),
            if (confetti.isAnimating)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                      painter:
                          _ConfettiPainter(confetti.value, seed: 3, count: 46)),
                ),
              ),
            if (panel.value > 0) ..._endPanel(),
          ],
        ),
      ),
    );
  }

  Widget _background() {
    final st = step;
    final tint = goalHit
        ? const Color(0xFF0F5A45)
        : st == null
            ? const Color(0xFF1B2A4E)
            : st.epic
                ? const Color(0xFF2A1B4E)
                : st.kind == _Kind.rival
                    ? const Color(0xFF3B1A0E)
                    : st.kind == _Kind.bonus
                        ? const Color(0xFF10304A)
                        : const Color(0xFF1B2A4E);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -1),
          radius: 1.4,
          colors: [tint, const Color(0xFF0A1020), const Color(0xFF060912)],
          stops: const [0, 0.55, 1],
        ),
      ),
    );
  }

  Widget _shaken(Widget child) {
    final t = shake.value;
    if (t == 0 || t == 1) return child;
    final amp = (step?.epic ?? false) ? 11.0 : 8.0;
    return Transform.translate(
      offset: Offset(sin(t * pi * 8) * amp * (1 - t),
          cos(t * pi * 6) * amp * 0.35 * (1 - t)),
      child: child,
    );
  }

  Widget _content() {
    final s = widget.c.stage!;
    return LayoutBuilder(builder: (context, box) {
      final h = max(box.maxHeight, kSettleMinH);
      final boardW = min(box.maxWidth - 32, h * 0.4).clamp(200.0, 360.0);
      final st = step;
      final landedLines = [
        for (var i = 0; i < landed; i++)
          if (steps[i].line != null) steps[i].line!,
      ];
      final focus = st?.line != null && phase != _Phase.idle ? st!.line : null;
      return FillScroll(
        minHeight: kSettleMinH,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: Text('스테이지 ${s.def.number} · 정산',
                      style: ts(13, w: FontWeight.w400, c: _D.muted)),
                ),
                for (final rl in relics) ...[
                  const SizedBox(width: 6),
                  _relicChip(rl),
                ],
              ]),
              const SizedBox(height: 10),
              _totalBlock(),
              const SizedBox(height: 14),
              Center(
                child: BoardView(
                  key: _boardKey,
                  board: s.board,
                  width: boardW.toDouble(),
                  enabled: false,
                  dark: true,
                  badges: false,
                  dimOthers: st?.epic ?? false,
                  lines: landedLines,
                  focusLine: focus,
                  focusProgress: Curves.easeOutCubic.transform(sweep.value),
                ),
              ),
              Expanded(child: _stage()),
              _ledger(),
              const SizedBox(height: 8),
              SizedBox(
                height: 18,
                child: Center(
                  child: done
                      ? null
                      : Text('화면을 누르면 건너뛰어요',
                          style: ts(12, w: FontWeight.w400, c: _D.faint)),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // 위: 유물 트레이
  Widget _relicChip(Relic rl) {
    final def = relicDefs[rl]!;
    final rare = def.grade == RelicGrade.rare;
    final hit = relicTags.containsKey(rl) && !done;
    final k = relicK[rl] ?? 0;
    final border = hit ? Colors.white : gradeColor(def.grade);
    final glow = rare ? const Color(0xFFD8B4FE) : const Color(0xFF7DD3FC);
    return TweenAnimationBuilder<double>(
      key: ValueKey('relic-$rl-$k'),
      tween: Tween(begin: k == 0 ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 900),
      builder: (context, t, _) {
        final b = (t / 0.58).clamp(0.0, 1.0);
        final lift = sin(b * pi) * 14;
        final scale = 1 + sin(b * pi) * 0.2;
        return SizedBox(
          width: 34,
          height: 34,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Transform.translate(
                offset: Offset(0, -lift),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    decoration: BoxDecoration(
                      color: rare
                          ? const Color(0xFF1D1638)
                          : const Color(0xFF12203A),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border, width: 2),
                      boxShadow:
                          hit ? [BoxShadow(color: glow, blurRadius: 16)] : null,
                    ),
                    alignment: Alignment.center,
                    child: Icon(relicIcon(rl), size: 18, color: glow),
                  ),
                ),
              ),
              if (hit && t < 1)
                Positioned(
                  top: 36 - 30 * t,
                  left: -20,
                  right: -20,
                  child: Opacity(
                    opacity: t < 0.2 ? t / 0.2 : (1 - t) / 0.8,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: gradeColor(def.grade),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(relicTags[rl]!,
                            style: ts(11, w: FontWeight.w800, c: Colors.white)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // 위: 총점 + 콤보 + 목표 막대
  Widget _totalBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 70,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AnimatedBuilder(
                animation: counter,
                builder: (context, _) {
                  final e = Curves.easeOut.transform(counter.value);
                  final v = (prevTotal + (total - prevTotal) * e).round();
                  final bump = counter.isAnimating
                      ? 1 + 0.28 * (1 - Curves.easeOut.transform(counter.value))
                      : 1.0;
                  final drop = step?.kind == _Kind.rival && counter.isAnimating;
                  return Transform.scale(
                    key: _totalKey,
                    scale: bump,
                    alignment: Alignment.bottomLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: '$v',
                          style: ts(60,
                                  w: FontWeight.w800,
                                  h: 0.95,
                                  c: drop
                                      ? C.rival
                                      : goalHit
                                          ? const Color(0xFFFDE68A)
                                          : Colors.white)
                              .copyWith(
                            letterSpacing: -1,
                            shadows: goalHit
                                ? [
                                    Shadow(
                                        color: const Color(0xFFFDE047)
                                            .withValues(alpha: 0.7),
                                        blurRadius: 24)
                                  ]
                                : null,
                          ),
                        ),
                        TextSpan(
                            text: '  / $target',
                            style: ts(18, w: FontWeight.w700, c: _D.faint)),
                      ]),
                    ),
                  );
                },
              ),
              const Spacer(),
              if (combo >= 2 && !done) _comboBadge(),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _goalBar(),
      ],
    );
  }

  Widget _comboBadge() {
    final hot = combo >= 5;
    final pulse = hot ? (sin(loop.value * pi * 2 * 2.6) + 1) / 2 : 0.0;
    return TweenAnimationBuilder<double>(
      key: ValueKey('combo-$comboK'),
      tween: Tween(begin: 1.3, end: 1),
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOut,
      builder: (context, sc, child) => Transform.scale(scale: sc, child: child),
      child: Container(
        width: 66,
        height: 66,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: C.gold, width: 3),
          gradient: RadialGradient(colors: [
            hot ? const Color(0xFF5A3A06) : const Color(0xFF3B2A0A),
            const Color(0xFF1A1406),
          ]),
          boxShadow: hot
              ? [
                  BoxShadow(
                      color: C.gold.withValues(alpha: 0.5 + 0.45 * pulse),
                      blurRadius: 18 + 16 * pulse,
                      spreadRadius: 2 + 3 * pulse)
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('콤보',
                style: ts(10, w: FontWeight.w700, c: const Color(0xFFFCD34D))),
            Text('×$combo',
                style: ts(22,
                    w: FontWeight.w800, h: 1, c: const Color(0xFFFDE68A))),
          ],
        ),
      ),
    );
  }

  Widget _goalBar() {
    return AnimatedBuilder(
      animation: counter,
      builder: (context, _) {
        final e = Curves.easeOut.transform(counter.value);
        final v = prevTotal + (total - prevTotal) * e;
        final pct = (v / target).clamp(0.0, 1.0);
        return SizedBox(
          height: 10,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(999)),
              ),
              FractionallySizedBox(
                widthFactor: pct,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: LinearGradient(colors: [
                      const Color(0xFF10B981),
                      C.primary,
                      if (goalHit) const Color(0xFFFDE047),
                    ]),
                    boxShadow: [
                      BoxShadow(
                          color: (goalHit ? const Color(0xFFFDE047) : C.primary)
                              .withValues(alpha: 0.7),
                          blurRadius: goalHit ? 20 : 12),
                    ],
                  ),
                ),
              ),
              if (!goalHit)
                Positioned(
                  right: 0,
                  top: -6,
                  child: Container(
                    width: 3,
                    height: 22,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(2)),
                  ),
                ),
              if (goalHit && goalFx.value > 0 && goalFx.value < 0.6)
                Positioned(
                  right: 0,
                  top: 5,
                  child:
                      CustomPaint(painter: _ShardPainter(goalFx.value / 0.6)),
                ),
            ],
          ),
        );
      },
    );
  }

  // 가운데: 지금 계산 중인 줄
  Widget _stage() {
    final st = step;
    if (st == null || done) return const SizedBox.shrink();
    final showCalc = st.big && (phase == _Phase.calc || phase == _Phase.land);
    final showBig = phase == _Phase.land || phase == _Phase.bonus;
    final epicNow = st.epic && phase == _Phase.land;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (epicNow)
          Positioned.fill(
            child: IgnorePointer(
              child: OverflowBox(
                maxWidth: 460,
                maxHeight: 460,
                child: CustomPaint(
                  size: const Size(460, 460),
                  painter: _RaysPainter(loop.value),
                ),
              ),
            ),
          ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: switch (st.kind) {
                      _Kind.mine => const Color(0xFFFDE68A),
                      _Kind.rival => C.rival,
                      _Kind.bonus => const Color(0xFF67E8F9),
                    },
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(st.head,
                      style: ts(13,
                          w: FontWeight.w800,
                          c: switch (st.kind) {
                            _Kind.mine => const Color(0xFF3B2A0A),
                            _Kind.rival => const Color(0xFF1A0D05),
                            _Kind.bonus => const Color(0xFF083344),
                          })),
                ),
                if (st.sub.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(st.sub,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13, w: FontWeight.w400, c: _D.muted)),
                  ),
                ],
              ],
            ),
            if (showCalc) ...[
              const SizedBox(height: 10),
              _calcRow(st),
            ],
            if (showBig) ...[
              SizedBox(height: showCalc ? 10 : 8),
              _bigScore(st),
            ],
          ],
        ),
      ],
    );
  }

  Widget _calcRow(_Step st) {
    final items = _calcItems(st);
    final n = phase == _Phase.land ? items.length : calcN;
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var k = 0; k < n; k++)
          _CalcChip(
            key: ValueKey('calc-$cur-$k'),
            text: items[k].$1,
            kind: items[k].$2,
            tilt: items[k].$2 == 2 ? (k.isEven ? -4.0 : 5.0) : 0,
            animate: phase != _Phase.land,
          ),
      ],
    );
  }

  Widget _bigScore(_Step st) {
    final h = st.heat;
    final isMine = st.kind == _Kind.mine;
    String text;
    TextStyle style;
    if (st.kind == _Kind.rival) {
      text = st.line!.total == 0 ? '0' : st.deltaText;
      style = ts(52, w: FontWeight.w800, h: 1, c: C.rival).copyWith(shadows: [
        Shadow(color: C.rival.withValues(alpha: 0.7), blurRadius: 20)
      ]);
    } else if (st.kind == _Kind.bonus) {
      final f = st.bonus!.formula;
      text = phase == _Phase.bonus ? f : '$f = ${st.deltaText}';
      style = ts(phase == _Phase.bonus ? 28 : 42,
              w: FontWeight.w800, h: 1, c: const Color(0xFFA5F3FC))
          .copyWith(shadows: [
        Shadow(
            color: const Color(0xFF67E8F9).withValues(alpha: 0.9),
            blurRadius: 22)
      ]);
    } else {
      text = st.deltaText;
      const sizes = [44.0, 52.0, 68.0, 92.0];
      const colors = [
        Color(0xFFE2E8F0),
        Color(0xFFFDE68A),
        Color(0xFFFBBF24),
        Colors.white,
      ];
      style =
          ts(sizes[h.index], w: FontWeight.w800, h: 0.95, c: colors[h.index])
              .copyWith(
        letterSpacing: -1,
        shadows: h.index == 0
            ? null
            : [
                Shadow(
                    color: C.gold.withValues(alpha: 0.75),
                    blurRadius: h.index * 10.0)
              ],
      );
    }
    Widget score = Text(text, key: _bigKey, style: style);
    if (isMine && h == Heat.epic) {
      score = ShaderMask(
        shaderCallback: (rect) => LinearGradient(colors: [
          for (var k = 0; k < 6; k++) rainbow(k / 5 + loop.value * 1.6)
        ]).createShader(rect),
        child: score,
      );
    }
    final word = isMine ? heatWord(h) : '';
    final big = st.big;
    return TweenAnimationBuilder<double>(
      key: ValueKey('big-$landK-${phase.name}'),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: big ? 520 : 320),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, big ? 0 : 10 * (1 - t)),
          child: Transform.scale(
              scale: big ? 1.7 - 0.7 * t : 0.92 + 0.08 * t, child: child),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          score,
          if (word.isNotEmpty)
            Transform.rotate(
              angle: -0.1,
              child: Text(word,
                  style: ts(h == Heat.epic ? 26 : 18,
                          w: FontWeight.w800,
                          c: h == Heat.epic
                              ? const Color(0xFFF0ABFC)
                              : const Color(0xFFFCD34D))
                      .copyWith(shadows: [
                    Shadow(
                        color: (h == Heat.epic
                                ? const Color(0xFFF0ABFC)
                                : const Color(0xFFFCD34D))
                            .withValues(alpha: 0.7),
                        blurRadius: 14)
                  ])),
            ),
        ],
      ),
    );
  }

  // 아래: 꽂힌 점수 기록
  Widget _ledger() {
    return SizedBox(
      height: 30,
      child: ListView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        children: [
          for (final i in ledger.reversed)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: PopIn(
                  key: ValueKey('ledger-$i'),
                  from: 0.3,
                  child: _ledgerChip(steps[i])),
            ),
        ],
      ),
    );
  }

  Widget _ledgerChip(_Step st) {
    final (bg, fg) = switch (st.kind) {
      _Kind.rival => (const Color(0xFF4A2A17), const Color(0xFFFDBA74)),
      _Kind.bonus => (const Color(0xFF164E63), const Color(0xFFA5F3FC)),
      _Kind.mine => st.heat == Heat.low
          ? (const Color(0xFF1E293B), const Color(0xFFCBD5E1))
          : st.epic
              ? (const Color(0xFF7C3AED), Colors.white)
              : (const Color(0xFFFDE68A), const Color(0xFF3B2A0A)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(st.deltaText, style: ts(13, w: FontWeight.w800, c: fg)),
    );
  }

  // 겹침: 날아가는 점수 칩
  Widget _flyChip() {
    final st = landed > 0 ? steps[landed - 1] : null;
    if (st == null) return const SizedBox.shrink();
    final t = Curves.easeInOutCubic.transform(fly.value);
    final p = Offset.lerp(flyFrom, flyTo, t)!;
    final arc = sin(t * pi) * -40;
    final (bg, fg) = switch (st.kind) {
      _Kind.rival => (C.rival, const Color(0xFF1A0D05)),
      _Kind.bonus => (const Color(0xFF67E8F9), const Color(0xFF083344)),
      _Kind.mine => st.epic
          ? (const Color(0xFFF0ABFC), const Color(0xFF2E1065))
          : (const Color(0xFFFDE68A), const Color(0xFF3B2A0A)),
    };
    final opacity = fly.value < 0.75 ? 1.0 : (1 - fly.value) / 0.25;
    return Positioned(
      left: p.dx - 60,
      top: p.dy + arc - 18,
      width: 120,
      height: 36,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 1.25 - 0.7 * t,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [BoxShadow(color: bg, blurRadius: 18)],
                ),
                child: Text(st.deltaText,
                    style: ts(18, w: FontWeight.w800, c: fg)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _flash() {
    final a = 0.85 * (1 - flash.value);
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: epicFlash && !goalFx.isAnimating
                ? RadialGradient(colors: [
                    Colors.white.withValues(alpha: a),
                    const Color(0xFFF0ABFC).withValues(alpha: a * 0.7),
                    const Color(0x00F0ABFC),
                  ], stops: const [
                    0,
                    0.6,
                    1
                  ])
                : null,
            color: epicFlash && !goalFx.isAnimating
                ? null
                : Colors.white.withValues(alpha: a * 0.8),
          ),
        ),
      ),
    );
  }

  Widget _ribbon() {
    final t = goalFx.value;
    double x;
    if (t < 0.16) {
      x = -1.3 * (1 - Curves.easeOutCubic.transform(t / 0.16));
    } else if (t < 0.84) {
      x = 0;
    } else {
      x = 1.3 * Curves.easeInCubic.transform((t - 0.84) / 0.16);
    }
    return Positioned(
      left: -40,
      right: -40,
      top: 330,
      height: 92,
      child: IgnorePointer(
        child: FractionalTranslation(
          translation: Offset(x, 0),
          child: Transform.rotate(
            angle: -8 * pi / 180,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [
                  Color(0xFF059669),
                  Color(0xFF34D399),
                  Color(0xFFA7F3D0),
                  Color(0xFF34D399),
                  Color(0xFF059669),
                ], stops: [
                  0,
                  0.3,
                  0.5,
                  0.7,
                  1
                ]),
                boxShadow: [
                  BoxShadow(color: Colors.white, spreadRadius: 4),
                  BoxShadow(
                      color: Color(0xE634D399),
                      blurRadius: 40,
                      spreadRadius: 4),
                ],
              ),
              alignment: Alignment.center,
              child: Text('목표 돌파!',
                  style: ts(48, w: FontWeight.w800, c: const Color(0xFF052E25))
                      .copyWith(letterSpacing: -1)),
            ),
          ),
        ),
      ),
    );
  }

  // 결과 패널
  List<Widget> _endPanel() {
    final t = Curves.easeOutCubic.transform(panel.value);
    return [
      Positioned.fill(
        child: IgnorePointer(
          child: ColoredBox(
              color: const Color(0xFF03060E).withValues(alpha: 0.62 * t)),
        ),
      ),
      // 화면이 작으면 패널 안에서 스크롤 (버튼까지 닿게).
      Positioned.fill(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FractionalTranslation(
            translation: Offset(0, 1 - t),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: passed ? _clearPanel() : _failPanel(),
            ),
          ),
        ),
      ),
    ];
  }

  Widget _panelShell(
      {required List<Color> colors,
      required Color edge,
      required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        gradient: RadialGradient(
          center: const Alignment(0, -1),
          radius: 1.3,
          colors: colors,
          stops: const [0, 0.6, 1],
        ),
        border: Border(top: BorderSide(color: edge)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _clearPanel() {
    final s = widget.c.stage!;
    final excess = r.total - target;
    final toThree = _starNeed(2) - r.total;
    return _panelShell(
      colors: const [Color(0xFF3A2C0B), Color(0xFF12100A), Color(0xFF0A0C14)],
      edge: const Color(0xFF5B4614),
      children: [
        Text('스테이지 ${s.def.number} 클리어',
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w700, c: const Color(0xFFFCD34D))),
        const SizedBox(height: 10),
        SizedBox(
          height: 112,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var k = 0; k < 3; k++) ...[
                if (k > 0) const SizedBox(width: 10),
                _star(k),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('${r.total}',
                style: ts(60, w: FontWeight.w800, h: 1, c: Colors.white)
                    .copyWith(letterSpacing: -2)),
            const SizedBox(width: 6),
            Text('/ $target', style: ts(18, c: _D.muted)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          toThree > 0
              ? '+$excess 초과 · ★★★까지 $toThree점'
              : '+$excess 초과 · ★★★ 달성!',
          textAlign: TextAlign.center,
          style: ts(14, w: FontWeight.w800, c: const Color(0xFF6EE7B7)),
        ),
        const SizedBox(height: 14),
        _stats(),
        const SizedBox(height: 14),
        BigButton(
            label: '다음',
            icon: Icons.arrow_forward_rounded,
            onTap: widget.c.afterSettlement),
        const SizedBox(height: 6),
        _replayButton(),
      ],
    );
  }

  Widget _failPanel() {
    final s = widget.c.stage!;
    final short = target - r.total;
    final pct = (r.total / target).clamp(0.0, 1.0);
    final worst = r.rival.isEmpty
        ? null
        : r.rival.reduce((a, b) => a.total >= b.total ? a : b);
    return _panelShell(
      colors: const [Color(0xFF3B1A0E), Color(0xFF140C0A), Color(0xFF0A0C14)],
      edge: const Color(0xFF4A2A17),
      children: [
        Text('스테이지 ${s.def.number}',
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w700, c: const Color(0xFFFDBA74))),
        const SizedBox(height: 6),
        Transform.rotate(
          angle: -0.05,
          child: Text(short <= target * 0.2 ? '아깝다!' : '아쉬워요',
              textAlign: TextAlign.center,
              style: ts(36, w: FontWeight.w800, c: Colors.white)),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('$short',
                style: ts(72, w: FontWeight.w800, h: 1, c: C.rival)
                    .copyWith(letterSpacing: -2, shadows: [
                  Shadow(color: C.rival.withValues(alpha: 0.7), blurRadius: 24)
                ])),
            const SizedBox(width: 8),
            Text('점 차',
                style: ts(24, w: FontWeight.w800, c: const Color(0xFFFDBA74))),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 14,
          child: LayoutBuilder(builder: (context, box) {
            final w = box.maxWidth;
            return Stack(clipBehavior: Clip.none, children: [
              Container(
                decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(999)),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: w * pct,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(
                        colors: [Color(0xFF10B981), C.primary]),
                  ),
                ),
              ),
              Positioned(
                left: w * pct,
                right: 0,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(999)),
                    color: C.rival.withValues(alpha: 0.45),
                    boxShadow: [
                      BoxShadow(
                          color: C.rival.withValues(alpha: 0.6), blurRadius: 12)
                    ],
                  ),
                ),
              ),
            ]);
          }),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Text('${r.total} 내 점수',
              style: ts(13, w: FontWeight.w400, c: _D.muted)),
          const Spacer(),
          Text('목표 $target', style: ts(13, w: FontWeight.w400, c: _D.muted)),
        ]),
        if (worst != null && worst.total > 0) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1210),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFF4A2A17)),
            ),
            child: Row(children: [
              Text('−${worst.total}',
                  style: ts(28, w: FontWeight.w800, h: 1, c: C.rival)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '가장 크게 깎은 라이벌 ${worst.lengthLabel}'
                  '${worst.total >= short ? '\n이것만 막았어도 통과' : ''}',
                  style: ts(13,
                      w: FontWeight.w700, c: const Color(0xFFFDBA74), h: 1.35),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        _stats(),
        const SizedBox(height: 14),
        BigButton(
            label: '다음',
            icon: Icons.arrow_forward_rounded,
            onTap: widget.c.afterSettlement),
        const SizedBox(height: 6),
        _replayButton(),
      ],
    );
  }

  Widget _replayButton() => SizedBox(
        height: 44,
        child: TextButton(
          onPressed: () => _replay(),
          child:
              Text('정산 다시 보기', style: ts(14, w: FontWeight.w700, c: _D.muted)),
        ),
      );

  Widget _stats() {
    final best = r.mine.isEmpty ? 0 : r.mine.map((l) => l.total).reduce(max);
    Widget cell(Widget v, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              v,
              const SizedBox(height: 2),
              Text(label, style: ts(12, w: FontWeight.w400, c: _D.soft)),
            ]),
          ),
        );
    Widget bestText =
        Text('+$best', style: ts(20, w: FontWeight.w800, c: Colors.white));
    if (heatFor(best) == Heat.epic) {
      bestText = ShaderMask(
        shaderCallback: (rect) => LinearGradient(colors: [
          for (var k = 0; k < 5; k++) rainbow(k / 5 + loop.value)
        ]).createShader(rect),
        child: bestText,
      );
    }
    return Row(children: [
      cell(bestText, '최고 한 줄'),
      const SizedBox(width: 8),
      cell(
          Text('×$maxCombo',
              style: ts(20, w: FontWeight.w800, c: const Color(0xFFFDE68A))),
          '최대 콤보'),
      const SizedBox(width: 8),
      cell(
          Text('${relics.length}',
              style: ts(20, w: FontWeight.w800, c: Colors.white)),
          '고른 유물'),
    ]);
  }

  Widget _star(int k) {
    final need = _starNeed(k);
    final earned = r.total >= need;
    final size = k == 1 ? 88.0 : 66.0;
    final rot = (k - 1) * 10 * pi / 180;
    final shown = starN > k;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        SizedBox.square(
          dimension: size,
          child: shown
              ? TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (context, t, child) => Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: rot - 0.42 * (1 - t),
                      child:
                          Transform.scale(scale: 2.6 - 1.6 * t, child: child),
                    ),
                  ),
                  child: Icon(
                    earned ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: size,
                    color: earned ? C.gold : const Color(0xFF475569),
                    shadows: earned
                        ? [
                            Shadow(
                                color: C.gold.withValues(alpha: 0.9),
                                blurRadius: 16)
                          ]
                        : null,
                  ),
                )
              : null,
        ),
        const SizedBox(height: 2),
        Text('$need',
            style: ts(11,
                w: FontWeight.w400,
                c: earned ? const Color(0xFFFCD34D) : _D.muted)),
      ],
    );
  }
}

/// 밤 무대 글자색.
class _D {
  static const muted = Color(0xFF94A3B8);
  static const soft = Color(0xFFCBD5E1);
  static const faint = Color(0xFF64748B);
}

/// "점수 × 배율" 칩. 0 파랑, 1 합(진한 파랑), 2 배율(빨강), 3 연산자.
class _CalcChip extends StatelessWidget {
  const _CalcChip({
    super.key,
    required this.text,
    required this.kind,
    this.tilt = 0,
    this.animate = true,
  });
  final String text;
  final int kind;
  final double tilt;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    Widget chip;
    if (kind == 3) {
      chip = Text(text,
          style: ts(16, w: FontWeight.w800, c: const Color(0xFF94A3B8)));
    } else {
      final red = kind == 2;
      final strong = kind == 1;
      final bg = red
          ? const Color(0xFFDC2626)
          : strong
              ? const Color(0xFF2563EB)
              : const Color(0xFF1D4ED8);
      final glow = red ? const Color(0xFFF87171) : const Color(0xFF60A5FA);
      chip = Transform.rotate(
        angle: tilt * pi / 180,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: red ? 12 : 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                  color: glow.withValues(alpha: red || strong ? 0.85 : 0.55),
                  blurRadius: red || strong ? 18 : 10),
            ],
          ),
          child: Text(text,
              style: ts(red || strong ? 18 : 15,
                  w: FontWeight.w800, c: Colors.white)),
        ),
      );
    }
    if (!animate) return chip;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: kind == 3 ? 200 : 300),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -16 * (1 - t)),
          child: Transform.scale(scale: 1.6 - 0.6 * t, child: child),
        ),
      ),
      child: chip,
    );
  }
}

/// 40점 이상 줄 뒤에서 도는 빛살.
class _RaysPainter extends CustomPainter {
  _RaysPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final paint = Paint()
      ..shader = ui.Gradient.radial(c, r, const [
        Color(0x55FDE047),
        Color(0x30FDE047),
        Color(0x00FDE047),
      ], const [
        0,
        0.35,
        1
      ]);
    const n = 20;
    final base = t * 2 * pi / 3;
    for (var k = 0; k < n; k++) {
      final a0 = base + k * 2 * pi / n;
      final a1 = a0 + 2 * pi / n * 0.4;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + cos(a0) * r, c.dy + sin(a0) * r)
        ..lineTo(c.dx + cos(a1) * r, c.dy + sin(a1) * r)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => old.t != t;
}

/// 목표선이 깨지는 파편.
class _ShardPainter extends CustomPainter {
  _ShardPainter(this.t);
  final double t;

  static const _dirs = [
    Offset(-40, -36),
    Offset(-10, -48),
    Offset(18, -30),
    Offset(-28, 30),
    Offset(10, 40),
    Offset(34, 12),
    Offset(-50, 4),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final e = Curves.easeOutCubic.transform(t);
    for (var k = 0; k < _dirs.length; k++) {
      final p = _dirs[k] * e;
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(e * 3.8 * (k.isEven ? 1 : -1));
      final w = 8.0 + (k % 3) * 3, h = 10.0 + (k % 2) * 4;
      final path = Path()
        ..moveTo(-w / 2, -h / 2)
        ..lineTo(w / 2, -h / 2 + h * 0.35)
        ..lineTo(-w / 2 + w * 0.4, h / 2)
        ..close();
      canvas.drawPath(
          path,
          Paint()
            ..color = (k.isEven ? Colors.white : const Color(0xFFD1FAE5))
                .withValues(alpha: 1 - t));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ShardPainter old) => old.t != t;
}

/// 위에서 떨어지는 색종이.
class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, {required int seed, required int count})
      : _parts = _make(seed, count);
  final double t;
  final List<(double, double, double, double, int)> _parts;

  static final Map<int, List<(double, double, double, double, int)>> _cache =
      {};
  static List<(double, double, double, double, int)> _make(
          int seed, int count) =>
      _cache.putIfAbsent(seed * 1000 + count, () {
        final rng = Random(seed);
        return List.generate(count, (i) {
          return (
            rng.nextDouble(), // x
            rng.nextDouble() * 0.3, // delay
            0.8 + rng.nextDouble() * 0.6, // speed
            rng.nextDouble() * pi, // rot
            i % 7,
          );
        });
      });

  static const _colors = [
    C.primary,
    Color(0xFFFDE047),
    Color(0xFFF472B6),
    Color(0xFF38BDF8),
    Color(0xFFA78BFA),
    C.rival,
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    for (var k = 0; k < _parts.length; k++) {
      final (x, delay, speed, rot, ci) = _parts[k];
      final p = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (p <= 0) continue;
      final py = -40 + p * speed * (size.height + 80);
      final px = x * size.width + sin(p * 6 + rot) * 18;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(rot + p * 12);
      final paint = Paint()..color = _colors[ci];
      if (k % 5 == 0) {
        canvas.drawCircle(Offset.zero, 4, paint);
      } else {
        canvas.drawRect(
            Rect.fromLTWH(-4, -6, 7 + (k % 3) * 2.0, 10 + (k % 4) * 3.0),
            paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
