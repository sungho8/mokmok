import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/lang.dart';
import '../../core/relics.dart';
import '../../core/run.dart';
import '../../core/scoring.dart';
import '../../core/stones.dart';
import '../../game_controller.dart';
import '../../services/music.dart';
import '../../services/sfx.dart';
import '../theme.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';
import '../widgets/daily_views.dart';
import '../widgets/mok_character.dart';
import '../widgets/relic_view.dart';
import '../widgets/stone_view.dart';

/// 정산 — 밤 무대 (v3: 3단 단순화).
/// 위: 합계 + 목표 막대 하나 / 가운데: 판 / 아래: 지금 계산 중인 줄 카드 하나.
/// 순서: 라이벌 감점 → 내 줄(작은 줄부터) → 보너스(유물·돌).
/// 감점을 먼저 끝내므로 "GOAL CLEAR!" 뒤에 점수가 깎이는 일이 없다.
/// 줄 점수는 판의 줄에서 합계로 날아간다. 내역은 끝 패널 영수증에서만 보여준다.
/// 끝 패널이 결과 화면을 겸한다: 별·영수증·해금 + 다음 스테이지/다시 하기/홈.
/// 색은 남색 배경 + 내 줄 초록·금색, 라이벌 주황만 쓴다 (무지개 없음).
/// 화면을 누르면 건너뛴다.
class SettlementScreen extends StatefulWidget {
  const SettlementScreen({super.key, required this.c});
  final GameController c;

  @override
  State<SettlementScreen> createState() => _SettlementScreenState();
}

enum _Kind { mine, bonus, rival }

enum _Phase { idle, sweep, calc, bonus, land }

class _Step {
  _Step.mine(LineResult this.line, {this.quick = false})
      : kind = _Kind.mine,
        delta = line.total,
        bonus = null;
  _Step.rival(LineResult this.line)
      : quick = true,
        kind = _Kind.rival,
        delta = -line.total,
        bonus = null;
  _Step.bonus(Bonus this.bonus)
      : quick = false,
        kind = _Kind.bonus,
        delta = bonus.value,
        line = null;

  /// 계산식 없이 빠르게 지나가는 줄.
  final bool quick;
  final _Kind kind;
  final int delta;
  final LineResult? line;
  final Bonus? bonus;

  Heat get heat => kind == _Kind.mine ? heatFor(line!.plain) : Heat.low;
  bool get big => kind == _Kind.mine && heat.index >= Heat.high.index;
  bool get epic => kind == _Kind.mine && heat == Heat.epic;

  String get head => switch (kind) {
        _Kind.mine => line!.lengthLabel,
        _Kind.rival => L('라이벌 {0}', 'Rival {0}', [line!.lengthLabel]),
        _Kind.bonus => L('보너스', 'Bonus'),
      };

  String get sub => switch (kind) {
        _Kind.mine => line!.tags.isEmpty
            ? L('기본 점수', 'Base score')
            : line!.tags.join(' · '),
        _Kind.rival => line!.tags.join(' · '),
        _Kind.bonus => bonus!.label,
      };

  String get deltaText => delta < 0 ? '−${-delta}' : '+$delta';

  /// 이 단계에서 발동하는 유물과 꼬리표.
  Map<Relic, String> get relicHits {
    if (kind == _Kind.bonus) {
      return {if (bonus!.relic != null) bonus!.relic!: 'Fire!'};
    }
    final out = <Relic, String>{};
    for (final p in line!.parts) {
      if (p.relic == null) continue;
      out[p.relic!] = p.value == 0 ? 'Block!' : p.valueText;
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

  // 점수 내역: 내 줄 / 유물 / 감점(양수로 저장)
  int sumMine = 0;
  int sumBonus = 0;
  int sumMinus = 0;
  int partK = 0;

  /// 지금 계산 중인 장 (라이벌 감점 / 내 줄 / 보너스).
  _Kind? section;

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
    // 감점 먼저 → 내 줄(작은 줄부터) → 유물 보너스.
    steps = [
      for (final l in r.rival) _Step.rival(l),
      for (final (i, l) in r.mine.indexed)
        _Step.mine(l, quick: i < r.mine.length - _spotlight),
      for (final b in r.bonuses) _Step.bonus(b),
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

  static const _sweepMs = [240, 280, 360, 480];
  static const _holdMs = [380, 420, 560, 800];

  /// 계산식까지 보여 줄 내 줄의 수 (점수가 큰 순). 나머지는 빠르게 훑는다.
  static const _spotlight = 3;

  Future<bool> _wait(int g, int ms) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    return mounted && g == _gen && !done;
  }

  Future<void> _run() async {
    final g = ++_gen;
    if (!await _wait(g, 400)) return;
    _Kind? chapter;
    for (var i = 0; i < steps.length; i++) {
      final st = steps[i];
      if (st.kind != chapter) {
        if (chapter != null && !await _wait(g, 300)) return;
        chapter = st.kind;
        setState(() {
          section = st.kind;
          cur = -1;
          relicTags = {};
        });
        Fx.I.play(Snd.chip, volume: 0.4);
        if (!await _wait(g, 320)) return;
      }
      relicTags = {};

      // 작은 줄: 선만 긋고 바로 더한다. 뒤로 갈수록 빨라진다.
      if (st.quick) {
        final ms = max(70, 150 - 8 * combo);
        setState(() {
          cur = i;
          phase = _Phase.sweep;
          calcN = 0;
        });
        sweep.duration = Duration(milliseconds: ms);
        sweep.forward(from: 0);
        Fx.I.play(st.kind == _Kind.rival ? Snd.rival : Snd.line(combo),
            volume: 0.8);
        if (!await _wait(g, ms)) return;
        final crossed = _land(i);
        if (crossed && !await _goal(g)) return;
        final last = i + 1 >= steps.length ||
            !steps[i + 1].quick ||
            steps[i + 1].kind != st.kind;
        if (!await _wait(g, last ? 520 : 45)) return;
        continue;
      }

      if (st.kind == _Kind.bonus) {
        _fireRelics(st);
        setState(() {
          cur = i;
          phase = _Phase.bonus;
          calcN = 0;
        });
        Fx.I.play(Snd.bonus);
        Fx.I.buzz(Buzz.tick);
        if (!await _wait(g, 420)) return;
        final crossed = _land(i);
        if (crossed && !await _goal(g)) return;
        if (!await _wait(g, 620)) return;
        continue;
      }

      final h = st.heat.index;
      final sweepMs = _sweepMs[h];
      setState(() {
        cur = i;
        phase = _Phase.sweep;
        calcN = 0;
      });
      sweep.duration = Duration(milliseconds: sweepMs);
      sweep.forward(from: 0);
      // 콤보가 이어질수록 한 음씩 올라감.
      Fx.I.play(Snd.line(combo + (st.big ? 2 : 0)));
      if (!await _wait(g, sweepMs)) return;

      setState(() => phase = _Phase.calc);
      final items = _calcItems(st);
      final n = items.length;
      for (var k = 1; k <= n; k++) {
        if (!await _wait(g, k == 1 ? 80 : (st.big ? 130 : 90))) {
          return;
        }
        setState(() => calcN = k);
        switch (items[k - 1].$2) {
          case 2: // 빨간 배율 칩
            Fx.I.play(Snd.mult, volume: st.big ? 1 : 0.6);
            Fx.I.buzz(Buzz.light);
          case 3: // 연산 기호
            break;
          default:
            Fx.I.play(Snd.chip, volume: st.big ? 1 : 0.5);
            if (st.big) Fx.I.buzz(Buzz.tick);
        }
      }
      if (!await _wait(g, st.epic ? 300 : (st.big ? 240 : 180))) return;

      final crossed = _land(i);
      if (crossed) {
        if (!await _goal(g)) return;
      } else {
        if (!await _wait(g, _holdMs[h])) return;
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
      switch (st.kind) {
        case _Kind.mine:
          sumMine += st.delta;
        case _Kind.bonus:
          sumBonus += st.delta;
        case _Kind.rival:
          sumMinus -= st.delta;
      }
      partK++;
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
    if (!st.quick) _startFly();
    if (st.kind == _Kind.rival) {
      Fx.I.play(Snd.minus, volume: 0.6);
      Fx.I.buzz(Buzz.tick);
    } else if (st.quick) {
      Fx.I.buzz(Buzz.tick);
    } else if (st.big) {
      shake.forward(from: 0);
      if (st.epic) flash.forward(from: 0);
      Fx.I.play(st.epic ? Snd.epic : Snd.big);
      Fx.I.buzz(Buzz.heavy);
    } else {
      Fx.I.play(Snd.chip, volume: 0.6);
      Fx.I.buzz(Buzz.tick);
    }
    return !goalHit && before < target && total >= target;
  }

  void _startFly() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
      final big = _bigKey.currentContext?.findRenderObject() as RenderBox?;
      final st = landed > 0 ? steps[landed - 1] : null;
      // 점수 칩은 판의 줄에서 합계로 날아간다.
      final tot = _totalKey.currentContext?.findRenderObject() as RenderBox?;
      final brd = _boardKey.currentContext?.findRenderObject() as RenderBox?;
      if (root == null || tot == null) return;
      final to =
          tot.localToGlobal(tot.size.center(Offset.zero), ancestor: root);
      Offset from;
      if (st?.line != null && brd != null) {
        // 줄 가운데 칸에서 출발.
        final cells = st!.line!.line.cells;
        final (local, _) = BoardView.cellGeom(
            widget.c.stage!.board, brd.size.width, cells[cells.length ~/ 2]);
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
    if (!await _wait(g, 200)) return false;
    setState(() => goalHit = true);
    goalFx.forward(from: 0);
    confetti.forward(from: 0);
    flash.forward(from: 0);
    shake.forward(from: 0);
    Fx.I.play(Snd.goal);
    Fx.I.buzz(Buzz.heavy);
    return _wait(g, 1250);
  }

  void _finish({bool skipped = false}) {
    widget.c.plays.settled(skipped: skipped);
    _gen++;
    sweep.stop();
    setState(() {
      done = true;
      phase = _Phase.idle;
      cur = -1;
      section = null;
      relicTags = {};
      if (landed < steps.length || total != r.total) {
        // 건너뛰기
        prevTotal = total;
        total = r.total;
        sumMine = r.mine.fold(0, (s, l) => s + l.total);
        sumBonus = r.bonusTotal;
        sumMinus = r.rivalTotal;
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
      if (!passed) {
        Fx.I.play(Snd.fail);
        Fx.I.buzz(Buzz.medium);
        await _news(g, 700);
        return;
      }
      Fx.I.buzz(Buzz.heavy);
      const gaps = [520, 380, 380];
      for (var k = 0; k < 3; k++) {
        await Future<void>.delayed(Duration(milliseconds: gaps[k]));
        if (!mounted || g != _gen) return;
        setState(() => starN = k + 1);
        if (total >= _starNeed(k)) {
          Fx.I.play(Snd.star(k));
          Fx.I.buzz(Buzz.medium);
        }
      }
      await _news(g, 550);
    }();
  }

  /// 별(또는 실패 소리) 다음: 승급·해금 소리, 그리고 홈 음악이 돌아온다.
  Future<void> _news(int g, int wait) async {
    await Future<void>.delayed(Duration(milliseconds: wait));
    if (!mounted || g != _gen) return;
    if (widget.c.rankedUp) {
      Fx.I.play(Snd.rankup);
      Fx.I.buzz(Buzz.heavy);
    } else if (widget.c.newlyUnlocked.isNotEmpty) {
      Fx.I.play(Snd.unlock, volume: 0.8);
    }
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (!mounted || g != _gen) return;
    Music.I.play(Track.home);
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

  void _replay() {
    _gen++;
    Music.I.play(null);
    for (final a in [sweep, counter, shake, flash, fly, goalFx, confetti]) {
      a.value = 0;
    }
    panel.value = 0;
    setState(() {
      phase = _Phase.idle;
      cur = -1;
      calcN = 0;
      landed = 0;
      total = 0;
      prevTotal = 0;
      sumMine = 0;
      sumBonus = 0;
      sumMinus = 0;
      section = null;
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

  int _starNeed(int k) => starNeed(target, k + 1);

  // ── 계산 칩 ──────────────────────────────────────────

  List<(String, int)> _calcItems(_Step st) {
    // (글자, 종류) 종류: 0 파랑, 1 진한 파랑(합), 2 빨강(배율), 3 연산자, 4 주황(라이벌)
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
      items.add(('×${p.value} ${p.label}', 2));
    }
    if (l.scale > 1)
      items.add((L('×{0} 판 배율', '×{0} Board bonus', [l.scale]), 2));
    return items;
  }

  // ── 화면 ─────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: done ? null : () => _finish(skipped: true),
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
            : st.kind == _Kind.rival
                ? const Color(0xFF2E1F1A)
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
      final boardW = min(box.maxWidth - 32, h * 0.46).clamp(200.0, 380.0);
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
                  child: Text(
                      widget.c.isDaily
                          ? L('오늘의 판 · 정산', 'Daily · Scoring')
                          : L('스테이지 {0} · 정산', 'Stage {0} · Scoring',
                              [s.def.number]),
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
                  // 지금 계산하는 줄만 밝게.
                  dimOthers: focus != null,
                  lines: landedLines,
                  focusLine: focus,
                  focusProgress: Curves.easeOutCubic.transform(sweep.value),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Align(
                  alignment: const Alignment(0, -0.35),
                  child: SizedBox(height: 150, child: _stage()),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 18,
                child: Center(
                  child: done
                      ? null
                      : Text(L('화면을 누르면 건너뛰어요', 'Tap to skip'),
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
    final border =
        hit ? _gold : Colors.white.withValues(alpha: rare ? 0.3 : 0.14);
    final glow = hit ? _gold : (rare ? const Color(0xFFE2E8F0) : _D.soft);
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
                      color: const Color(0xFF151E33),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border, width: 2),
                      boxShadow: hit
                          ? [
                              BoxShadow(
                                  color: _gold.withValues(alpha: 0.35),
                                  blurRadius: 10)
                            ]
                          : null,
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
                          color: _gold,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(relicTags[rl]!,
                            style: ts(11,
                                w: FontWeight.w800,
                                c: const Color(0xFF3B2A0A))),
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

  // 위: 내역 + 합계 + 콤보 + 목표 막대
  Widget _totalBlock() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 62,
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
                  final neg = v < 0;
                  return Transform.scale(
                    key: _totalKey,
                    scale: bump,
                    alignment: Alignment.bottomLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: L('합계  ', 'Total  '),
                            style: ts(13, w: FontWeight.w700, c: _D.muted)),
                        TextSpan(
                          text: neg ? '−${-v}' : '$v',
                          style: ts(56,
                                  w: FontWeight.w800,
                                  h: 0.95,
                                  c: neg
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
                            text: L('  / 목표 {0}', '  / {0}', [target]),
                            style: ts(18, w: FontWeight.w700, c: _D.faint)),
                      ]),
                    ),
                  );
                },
              ),
              const Spacer(),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _goalBar(),
      ],
    );
  }

  Widget _goalBar() {
    return AnimatedBuilder(
      animation: counter,
      builder: (context, _) {
        final e = Curves.easeOut.transform(counter.value);
        final v = prevTotal + (total - prevTotal) * e;
        final neg = v < 0;
        final pct = (v.abs() / target).clamp(0.0, 1.0);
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
                    // 합계가 0 아래면 주황 막대 (감점 구간).
                    gradient: LinearGradient(
                        colors: neg
                            ? const [Color(0xFFC2410C), C.rival]
                            : [
                                const Color(0xFF10B981),
                                C.primary,
                                if (goalHit) const Color(0xFFFDE047),
                              ]),
                    boxShadow: [
                      BoxShadow(
                          color: (neg
                                  ? C.rival
                                  : goalHit
                                      ? const Color(0xFFFDE047)
                                      : C.primary)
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
  static const _gold = Color(0xFFFCD34D);

  (String, Color) _sectionOf(_Kind k) => switch (k) {
        _Kind.rival => (L('라이벌 감점', 'Rival rows'), C.rival),
        _Kind.mine => (L('내 줄', 'My rows'), C.primary),
        _Kind.bonus => (L('보너스', 'Bonus'), _gold),
      };

  /// 아래: 지금 계산 중인 줄 카드 하나.
  Widget _stage() {
    final sec = section;
    final st = step;
    if (done || sec == null) return const SizedBox.shrink();
    final (label, color) = _sectionOf(sec);
    final showCalc = st?.line != null &&
        !st!.quick &&
        (phase == _Phase.calc || phase == _Phase.land);
    final quick = st?.quick ?? false;
    final showBig =
        !quick && st != null && (phase == _Phase.land || phase == _Phase.bonus);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 7),
            Text(label, style: ts(14, w: FontWeight.w800, c: color)),
            if (st != null && !quick) ...[
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    st.kind == _Kind.bonus ? st.sub : '${st.head} · ${st.sub}',
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, w: FontWeight.w400, c: _D.muted)),
              ),
            ] else
              const Spacer(),
            if (sec == _Kind.mine && combo >= 2)
              Text(L('콤보 {0}', 'Combo {0}', [combo]),
                  style: ts(12, w: FontWeight.w800, c: _gold)),
          ]),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (quick) _running(st!),
                if (showCalc) _formula(st),
                if (showCalc && showBig) const SizedBox(height: 6),
                if (showBig)
                  Flexible(
                      child: FittedBox(
                          fit: BoxFit.scaleDown, child: _bigScore(st))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 빠르게 훑는 동안: 이 장에서 지금까지 모인 점수.
  Widget _running(_Step st) {
    final rival = st.kind == _Kind.rival;
    final v = rival ? -sumMinus : sumMine;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(v < 0 ? '−${-v}' : '+$v',
            style: ts(44,
                w: FontWeight.w800,
                h: 1,
                c: rival ? C.rival : const Color(0xFFE2E8F0))),
        const SizedBox(width: 10),
        Text(L('{0}줄', 'Rows: {0}', [_sectionLines]),
            style: ts(15, w: FontWeight.w400, c: _D.muted)),
      ]),
    );
  }

  /// 이 장에서 지금까지 더한 줄 수.
  int get _sectionLines =>
      steps.take(landed).where((s) => s.kind == section).length;

  /// 계산식 한 줄: "3목 3 + 가장자리 3 = 6  배율돌 ×2". 숫자만 굵게, 이름은 흐리게.
  Widget _formula(_Step st) {
    final items = _calcItems(st);
    final n = phase == _Phase.land ? items.length : calcN;
    final spans = <InlineSpan>[];
    final rival = st.kind == _Kind.rival;
    for (var k = 0; k < n; k++) {
      final (text, kind) = items[k];
      if (kind == 3) {
        spans.add(TextSpan(
            text: '  $text  ', style: ts(16, w: FontWeight.w700, c: _D.faint)));
        continue;
      }
      if (kind == 2) {
        // "×2 배율돌" → 배율돌 ×2 (금색)
        final sp = text.indexOf(' ');
        final v = sp < 0 ? text : text.substring(0, sp);
        final name = sp < 0 ? '' : text.substring(sp + 1);
        if (spans.isNotEmpty) spans.add(const TextSpan(text: '   '));
        if (name.isNotEmpty) {
          spans.add(TextSpan(
              text: '$name ', style: ts(13, w: FontWeight.w400, c: _D.muted)));
        }
        spans.add(
            TextSpan(text: v, style: ts(20, w: FontWeight.w800, c: _gold)));
        continue;
      }
      final sp = text.lastIndexOf(' ');
      final name = sp < 0 ? '' : text.substring(0, sp);
      final v = sp < 0 ? text : text.substring(sp + 1);
      if (name.isNotEmpty) {
        spans.add(TextSpan(
            text: '$name ', style: ts(13, w: FontWeight.w400, c: _D.muted)));
      }
      spans.add(TextSpan(
          text: v,
          style:
              ts(20, w: FontWeight.w800, c: rival ? C.rival : Colors.white)));
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(TextSpan(children: spans), maxLines: 1),
    );
  }

  Widget _bigScore(_Step st) {
    final h = st.heat;
    final isMine = st.kind == _Kind.mine;
    String text;
    TextStyle style;
    if (st.kind == _Kind.rival) {
      text = st.line!.total == 0 ? '0' : st.deltaText;
      style = ts(40, w: FontWeight.w800, h: 1, c: C.rival);
    } else if (st.kind == _Kind.bonus) {
      final f = st.bonus!.formula;
      text = phase == _Phase.bonus ? f : '$f = ${st.deltaText}';
      style = ts(phase == _Phase.bonus ? 26 : 36,
          w: FontWeight.w800, h: 1, c: _gold);
    } else {
      text = st.deltaText;
      const sizes = [40.0, 46.0, 56.0, 68.0];
      const colors = [
        Color(0xFFE2E8F0),
        Colors.white,
        Color(0xFFFDE68A),
        Color(0xFFFCD34D),
      ];
      style =
          ts(sizes[h.index], w: FontWeight.w800, h: 0.95, c: colors[h.index])
              .copyWith(
        letterSpacing: -1,
        shadows: h.index < 2
            ? null
            : [
                Shadow(
                    color: C.gold.withValues(alpha: 0.45),
                    blurRadius: 6.0 * h.index)
              ],
      );
    }
    final Widget score = Text(text, key: _bigKey, style: style);
    final ouch = st.kind == _Kind.rival && st.line!.total > 0;
    final word = isMine ? heatWord(h) : (ouch ? 'Ouch!' : '');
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
              scale: big ? 1.25 - 0.25 * t : 0.92 + 0.08 * t, child: child),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          score,
          if (word.isNotEmpty)
            Transform.rotate(
              angle: -0.1,
              child: Builder(builder: (context) {
                final wc = ouch ? const Color(0xFFFDBA74) : _gold;
                return Text(word,
                    style: ts(isMine && h == Heat.epic ? 20 : 15,
                        w: FontWeight.w800, c: wc));
              }),
            ),
        ],
      ),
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
      _Kind.bonus => (_gold, const Color(0xFF3B2A0A)),
      _Kind.mine => st.big
          ? (_gold, const Color(0xFF3B2A0A))
          : (Colors.white, const Color(0xFF0B1220)),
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
                  boxShadow: [
                    BoxShadow(color: bg.withValues(alpha: 0.35), blurRadius: 10)
                  ],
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
    final a = (epicFlash ? 0.35 : 0.5) * (1 - flash.value);
    return Positioned.fill(
      child: IgnorePointer(
        child: ColoredBox(color: Colors.white.withValues(alpha: a)),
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
      x = 1.3 *
          Curves.easeInCubic.transform(((t - 0.84) / 0.16).clamp(0.0, 1.0));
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
              child: Text('GOAL CLEAR!',
                  style: ts(46, w: FontWeight.w800, c: const Color(0xFF052E25))
                      .copyWith(letterSpacing: 1)),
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
              child: widget.c.isDaily
                  ? _dailyPanel()
                  : passed
                      ? _clearPanel()
                      : _failPanel(),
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
    final toThree = _starNeed(2) - r.total;
    return _panelShell(
      colors: const [Color(0xFF3A2C0B), Color(0xFF12100A), Color(0xFF0A0C14)],
      edge: const Color(0xFF5B4614),
      children: [
        Text(L('스테이지 {0} 클리어', 'Stage {0} clear', [s.def.number]),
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
        if (toThree > 0) ...[
          const SizedBox(height: 4),
          Text(L('★★★까지 {0}점', '{0} to ★★★', [toThree]),
              textAlign: TextAlign.center,
              style: ts(14, w: FontWeight.w800, c: const Color(0xFF6EE7B7))),
        ],
        if (_newsText() case final news?) ...[
          const SizedBox(height: 8),
          Center(child: _newsChip(news)),
        ],
        const SizedBox(height: 12),
        _receipt(),
        if (widget.c.newlyUnlocked.isNotEmpty) ...[
          const SizedBox(height: 10),
          _unlockCard(),
        ],
        const SizedBox(height: 14),
        ..._actions(),
      ],
    );
  }

  /// 오늘의 판: 별·점수·연속 기록 → 공유 → 랭킹.
  Widget _dailyPanel() {
    final c = widget.c;
    return _panelShell(
      colors: const [Color(0xFF13402F), Color(0xFF0C1A1A), Color(0xFF0A0C14)],
      edge: const Color(0xFF1F6B4C),
      children: [
        Text(
            c.mode == PlayMode.practice
                ? L('오늘의 판 연습 · 기록되지 않아요', 'Daily practice · not recorded')
                : L('오늘의 판 #{0}', 'Daily #{0}', [c.puzzle!.day]),
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w700, c: const Color(0xFF6EE7B7))),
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
        const SizedBox(height: 4),
        Text('${r.total}',
            textAlign: TextAlign.center,
            style: ts(60, w: FontWeight.w800, h: 1, c: Colors.white)
                .copyWith(letterSpacing: -2)),
        const SizedBox(height: 12),
        _receipt(),
        if (c.mode == PlayMode.daily) ...[
          const SizedBox(height: 12),
          DailyShareRow(progress: c.progress, day: c.puzzle!.day),
          const SizedBox(height: 12),
          RankPanel(
              day: c.puzzle!.day,
              score: c.progress.dailyScore,
              stars: c.progress.dailyStars,
              dark: true),
        ],
        const SizedBox(height: 14),
        BigButton(
            label: c.mode == PlayMode.practice
                ? L('한 번 더 연습', 'Practice again')
                : L('홈으로', 'Home'),
            icon: c.mode == PlayMode.practice
                ? Icons.replay_rounded
                : Icons.home_rounded,
            onTap: c.mode == PlayMode.practice ? c.retry : c.goHome),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
              child: c.mode == PlayMode.practice
                  ? _ghostButton(L('홈으로', 'Home'), c.goHome)
                  : _ghostButton(L('연습으로 다시', 'Practice'), c.retry)),
          const SizedBox(width: 8),
          Expanded(child: _ghostButton(L('정산 다시 보기', 'Replay score'), _replay)),
        ]),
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
        Text(L('스테이지 {0}', 'Stage {0}', [s.def.number]),
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w700, c: const Color(0xFFFDBA74))),
        const SizedBox(height: 6),
        Center(
            child: MokBuddy(
                size: 84,
                mood: short <= target * 0.2 ? MokMood.worry : MokMood.sad,
                band: bandColorFor(widget.c.progress.rank),
                shadow: false)),
        Transform.rotate(
          angle: -0.05,
          child: Text(
              short <= target * 0.2
                  ? L('아깝다!', 'So close!')
                  : L('아쉬워요', 'Not quite'),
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
            Text(L('점 차', 'short'),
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
          Text(L('{0} 내 점수', 'Mine {0}', [r.total]),
              style: ts(13, w: FontWeight.w400, c: _D.muted)),
          const Spacer(),
          Text(L('목표 {0}', 'Goal {0}', [target]),
              style: ts(13, w: FontWeight.w400, c: _D.muted)),
        ]),
        if (worst != null &&
            (worst.total >= short || worst.total >= target * 0.1)) ...[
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
                  L('가장 크게 깎은 라이벌 {0}', 'Biggest hit: rival {0}',
                          [worst.lengthLabel]) +
                      (worst.total >= short
                          ? L('\n이것만 막았어도 통과',
                              '\nBlocking it would have cleared')
                          : ''),
                  style: ts(13,
                      w: FontWeight.w700, c: const Color(0xFFFDBA74), h: 1.35),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: 12),
        _receipt(),
        if (widget.c.newlyUnlocked.isNotEmpty) ...[
          const SizedBox(height: 10),
          _unlockCard(),
        ],
        const SizedBox(height: 14),
        ..._actions(),
      ],
    );
  }

  /// 승급 / 다음 스테이지 열림 알림 (없으면 null).
  String? _newsText() {
    final c = widget.c;
    if (c.rankedUp) {
      final rank = c.progress.rank;
      return L('{0} → {1} 승급! 목표 점수가 올라가요', '{0} → {1}! Goals are higher now',
          [rankLabel(rank + 1), rankLabel(rank)]);
    }
    if (c.stageUnlocked)
      return L(
          '스테이지 {0}이 열렸어요', 'Stage {0} unlocked', [c.stage!.def.number + 1]);
    if (c.lastPassed && c.lastStars > c.starsBefore) {
      return L('별 기록 갱신! {0}개 → {1}개', 'New star record! {0} → {1}',
          [c.starsBefore, c.lastStars]);
    }
    return null;
  }

  Widget _newsChip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _gold.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _gold.withValues(alpha: 0.4)),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: ts(13, w: FontWeight.w700, c: const Color(0xFFFDE68A))),
      );

  /// 이번 판으로 해금된 돌.
  Widget _unlockCard() {
    final kinds = widget.c.newlyUnlocked;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: C.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: C.primary.withValues(alpha: 0.45)),
      ),
      child: Row(children: [
        Opacity(
          opacity: 1,
          child: Row(children: [
            for (final k in kinds) ...[
              Container(
                width: 32,
                height: 32,
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8)),
                alignment: Alignment.center,
                child: StoneView(kind: k, size: 22),
              ),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(L('새 돌 {0}종 해금!', '{0} new stones!', [kinds.length]),
                  style:
                      ts(14, w: FontWeight.w800, c: const Color(0xFF6EE7B7))),
              const SizedBox(height: 2),
              Text(kinds.map((k) => stoneDefs[k]!.name).join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(12, w: FontWeight.w400, c: _D.soft)),
            ],
          ),
        ),
      ]),
    );
  }

  /// 끝 패널 버튼: 다음 스테이지(또는 다시 하기) / 홈 · 정산 다시 보기.
  List<Widget> _actions() {
    final c = widget.c;
    final s = c.stage!;
    return [
      if (c.hasNextStage)
        BigButton(
            label: L('스테이지 {0} 도전', 'Play stage {0}', [s.def.number + 1]),
            icon: Icons.arrow_forward_rounded,
            onTap: c.nextStage)
      else
        BigButton(
            label: c.rankedUp
                ? L('{0}로 다시 도전', 'Play again at {0}',
                    [rankLabel(c.progress.rank)])
                : L('바로 다시 하기', 'Try again'),
            icon: Icons.replay_rounded,
            onTap: c.retry),
      if (c.hasNextStage && c.lastStars < 3) ...[
        const SizedBox(height: 6),
        SizedBox(
            width: double.infinity,
            child: _ghostButton(
                L('다시 하고 별 더 모으기', 'Replay for more stars'), c.retry)),
      ],
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: _ghostButton(L('홈으로', 'Home'), c.goHome)),
        const SizedBox(width: 8),
        Expanded(child: _ghostButton(L('정산 다시 보기', 'Replay score'), _replay)),
      ]),
    ];
  }

  Widget _ghostButton(String label, VoidCallback onTap) => SizedBox(
        height: 46,
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.06),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: () {
            Fx.I.play(Snd.tap);
            onTap();
          },
          child: Text(label, style: ts(14, w: FontWeight.w700, c: _D.soft)),
        ),
      );

  /// 영수증: 내 줄 + 유물 − 감점 = 합계.
  Widget _receipt() {
    final lineSum = r.mine.fold(0, (s, l) => s + l.total);
    final bonusNames = {
      for (final b in r.bonuses)
        b.relic != null
            ? relicDefs[b.relic!]!.name
            : b.label.split(' · ').first,
    }.join(' · ');
    Widget row(String label, String val, Color dot, Color fg,
        {bool total = false}) {
      return Container(
        padding: EdgeInsets.only(top: total ? 7 : 0),
        margin: EdgeInsets.only(top: total ? 2 : 0),
        decoration: total
            ? BoxDecoration(
                border: Border(
                    top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.12))))
            : null,
        child: Row(children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
              child:
                  Text(label, style: ts(14, w: FontWeight.w400, c: _D.soft))),
          Text(val, style: ts(total ? 18 : 15, w: FontWeight.w800, c: fg)),
        ]),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        row(L('내 줄 {0}개', 'My rows: {0}', [r.mine.length]), '+$lineSum',
            C.primary, Colors.white),
        const SizedBox(height: 6),
        if (r.bonuses.isNotEmpty) ...[
          row(
              L('보너스 · {0}', 'Bonus · {0}', [bonusNames]),
              r.bonusTotal < 0 ? '−${-r.bonusTotal}' : '+${r.bonusTotal}',
              _gold,
              const Color(0xFFFDE68A)),
          const SizedBox(height: 6),
        ],
        if (r.rival.isNotEmpty) ...[
          row(L('라이벌 줄 {0}개 감점', 'Rival rows: {0}', [r.rival.length]),
              '−${r.rivalTotal}', C.rival, const Color(0xFFFDBA74)),
          const SizedBox(height: 6),
        ],
        row(L('합계', 'Total'), r.total < 0 ? '−${-r.total}' : '${r.total}',
            Colors.transparent, Colors.white,
            total: true),
      ]),
    );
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
    Color(0xFFFCD34D),
    Colors.white,
    Color(0xFFA7F3D0),
    Color(0xFFFDE68A),
    C.primary,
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
