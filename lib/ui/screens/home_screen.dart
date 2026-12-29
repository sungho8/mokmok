import '../../core/lang.dart';
import 'dart:async';
import 'dart:math';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/run.dart';
import '../../game_controller.dart';
import '../../services/sfx.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/daily_views.dart';
import '../widgets/mok_character.dart';
import '../widgets/stage_map.dart';
import 'plays_screen.dart';

/// 홈 = 스테이지 지도. 아래에서 위로 이어진 길을 따라 한 스테이지씩 올라간다.
/// 지도만 스크롤되고 기록·설정·도전 버튼은 위에 떠 있다.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.c});
  final GameController c;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const _ink = Color(0xFF064E3B);

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  GameController get c => widget.c;
  int get _last => stageDefs.length - 1;

  /// 지금 도전할 스테이지 (다 깼으면 마지막).
  late final int _current = min(c.progress.maxCleared, _last);

  /// 새로 깨고 돌아왔으면 예전 자리에서부터 걸어온다.
  late final int _from;
  late bool _arrived;

  late final AnimationController _idle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();
  late final AnimationController _cloud =
      AnimationController(vsync: this, duration: const Duration(seconds: 24))
        ..repeat(reverse: true);
  late final AnimationController _walk = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 620 * min(3, max(1, _current - _from))));

  ScrollController? _scroll;
  MapLayout? _map;
  double _view = 0;
  bool _dark = false;

  /// 현재 스테이지가 화면 위(-1) / 안(0) / 아래(1).
  int _away = 0;

  String? _toast;
  Timer? _toastTimer;
  Timer? _walkTimer;

  @override
  void initState() {
    super.initState();
    _from = c.mapSeen.clamp(0, _current);
    _arrived = _from == _current;
    c.mapSeen = _current;
    if (c.plays.shouldAsk && !c.testMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) askPlayConsent(context, c.plays);
      });
    }
    if (!_arrived) {
      _walkTimer = Timer(const Duration(milliseconds: 520), () async {
        if (!mounted) return;
        Fx.I.play(Snd.pick);
        _scrollTo(_current);
        try {
          await _walk.forward().orCancel;
        } on TickerCanceled {
          return;
        }
        if (!mounted) return;
        setState(() => _arrived = true);
        Fx.I.play(Snd.place);
        Fx.I.buzz(Buzz.medium);
      });
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _walkTimer?.cancel();
    _idle.dispose();
    _cloud.dispose();
    _walk.dispose();
    _scroll?.dispose();
    super.dispose();
  }

  // 스테이지가 화면의 위에서 55%쯤에 오도록.
  double _offsetFor(int i) => (_map!.node(i).dy - _view * 0.5)
      .clamp(0.0, max(0.0, _map!.height - _view));

  void _scrollTo(int i) => _scroll?.animateTo(_offsetFor(i),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeInOutCubic);

  void _onScroll() {
    final map = _map!;
    final off = _scroll!.offset;
    // 상태 표시줄이 밤 지역 위에 있으면 흰 글자.
    final dark = off + 20 < map.zoneBottom(map.zones - 1);
    final y = map.node(_current).dy - off;
    final away = y < 70 ? -1 : (y > _view - 180 ? 1 : 0);
    if (dark != _dark || away != _away) {
      setState(() {
        _dark = dark;
        _away = away;
      });
    }
  }

  /// 처음 하는 사람은 안내부터 보고 고른 판으로 간다.
  void _afterTutorial(VoidCallback go) =>
      c.progress.tutorialDone || c.testMode ? go() : c.openTutorial(then: go);

  void _tapStage(int i) {
    if (c.isStageOpen(i)) {
      Fx.I.play(Snd.tap);
      Fx.I.buzz(Buzz.tick);
      _afterTutorial(() => c.startStage(i));
      return;
    }
    Fx.I.play(Snd.deny, volume: 0.7);
    Fx.I.buzz(Buzz.light);
    _toastTimer?.cancel();
    final eul = const {2, 4, 5, 9}.contains(i % 10) ? '를' : '을';
    setState(() => _toast =
        L('스테이지 {0}{1} 깨면 열려요', 'Clear stage {0} to unlock', [i, eul]));
    _toastTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: LayoutBuilder(builder: (context, box) {
        if (_map?.width != box.maxWidth || _view != box.maxHeight) {
          _view = box.maxHeight;
          _map = MapLayout(box.maxWidth, stageDefs.length,
              top: 250 + pad.top, bottom: 370 + pad.bottom);
          _scroll ??= ScrollController(
              initialScrollOffset: _offsetFor(_arrived
                  ? (c.run?.stageIndex ?? _current).clamp(0, _last)
                  : _from))
            ..addListener(_onScroll);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _scroll!.hasClients) _onScroll();
          });
        }
        return Stack(children: [
          Positioned.fill(
            child: ScrollConfiguration(
              // 웹에서 마우스로도 끌 수 있게.
              behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: PointerDeviceKind.values.toSet()),
              child: SingleChildScrollView(
                controller: _scroll,
                physics: const ClampingScrollPhysics(),
                child: SizedBox(height: _map!.height, child: _world(_map!)),
              ),
            ),
          ),
          Positioned(left: 14, right: 14, top: pad.top + 10, child: _hud()),
          Positioned(
            left: 16,
            right: 16,
            bottom: max(pad.bottom, 8) + 12,
            child: _bottom(),
          ),
        ]);
      }),
    );
  }

  // ── 지도 ─────────────────────────────────────────────

  Widget _world(MapLayout map) {
    return Stack(clipBehavior: Clip.hardEdge, children: [
      for (var z = map.zones - 1; z >= 0; z--)
        Positioned(
          left: 0,
          right: 0,
          top: map.zoneTop(z) - (z == map.zones - 1 ? 0 : ZonePainter.lip),
          height: map.zoneBottom(z) -
              map.zoneTop(z) +
              (z == map.zones - 1 ? 0 : ZonePainter.lip),
          child:
              RepaintBoundary(child: CustomPaint(painter: ZonePainter(map, z))),
        ),
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(
              painter:
                  RoadPainter(map, (_arrived ? _current : _from).toDouble())),
        ),
      ),
      _title(map),
      _summit(map),
      for (var z = 0; z < map.zones; z++) _cloudAt(map, z),
      for (var z = 1; z < map.zones; z++) _sign(map, z),
      for (var i = _last; i >= 0; i--) _node(map, i),
      _hero(map),
    ]);
  }

  Widget _title(MapLayout map) => Positioned(
        left: 0,
        right: 0,
        top: map.node(0).dy + 78,
        child: Column(children: [
          Text(L('목목', 'MokMok'),
              style:
                  ts(46, w: FontWeight.w800, h: 1, c: const Color(0xFF1F7A56))
                      .copyWith(shadows: const [
                Shadow(color: Colors.white, offset: Offset(0, 4))
              ])),
          const SizedBox(height: 8),
          Pill(L('오목 퍼즐 로그라이크', 'Five-in-a-row roguelike'),
              bg: Color(0xFF2F9E6E), fg: Colors.white),
        ]),
      );

  /// 꼭대기 깃발.
  Widget _summit(MapLayout map) {
    final p = map.node(_last);
    final done = c.progress.maxCleared > _last;
    return Positioned(
      left: p.dx - 24,
      top: p.dy - 112,
      child: Icon(Icons.flag_rounded,
          size: 52, color: done ? C.gold : Colors.white30),
    );
  }

  Widget _cloudAt(MapLayout map, int z) {
    final left = z.isEven;
    final y = map.zoneTop(z) + 190 + (z * 53) % 90;
    final size = 92.0 + (z * 31) % 40;
    return Positioned(
      left: left ? -30 : null,
      right: left ? null : -30,
      top: y,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _cloud,
          builder: (_, child) => Transform.translate(
              offset: Offset(
                  (left ? 1 : -1) *
                      70 *
                      Curves.easeInOut.transform(_cloud.value),
                  0),
              child: child),
          child: CustomPaint(
            size: Size(size, size * 0.5),
            painter: CloudPainter(
                color: Colors.white
                    .withValues(alpha: z == map.zones - 1 ? 0.16 : 0.6)),
          ),
        ),
      ),
    );
  }

  /// 지역 입구 표지판: 이름 + 그 지역에서 모은 별.
  Widget _sign(MapLayout map, int z) {
    const n = MapLayout.perZone;
    final s = zoneStyles[z % zoneStyles.length];
    final open = c.isStageOpen(z * n);
    final got = [
      for (var i = z * n; i < (z + 1) * n && i <= _last; i++)
        c.progress.starsOf(i + 1)
    ].fold(0, (a, b) => a + b);
    return Positioned(
      left: (map.roadX(map.gateY(z)) - 100).clamp(0.0, map.width - 200),
      width: 200,
      top: map.gateY(z) - 22,
      child: Center(
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: open ? const Color(0xFFFFF8E7) : const Color(0xFFE5E7EB),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                  color:
                      open ? const Color(0xFFD9B678) : const Color(0xFFB6BCC8),
                  offset: const Offset(0, 4))
            ],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (!open) ...[
              const Icon(Icons.lock_rounded, size: 14, color: C.muted),
              const SizedBox(width: 6),
            ],
            Text(s.name,
                style: ts(14,
                    w: FontWeight.w800,
                    c: open ? const Color(0xFF5B3A1A) : C.muted)),
            if (open) ...[
              const SizedBox(width: 10),
              const Icon(Icons.star_rounded, size: 15, color: C.gold),
              Text('$got/${n * 3}', style: ts(13, c: const Color(0xFF8A6231))),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _node(MapLayout map, int i) {
    final def = stageDefs[i];
    final p = map.node(i);
    final cleared = i < c.progress.maxCleared;
    final open = c.isStageOpen(i);
    final current = i == _current;
    // 걸어오는 중에는 도착할 때까지 잠긴 모습.
    final lit = open && (!current || _arrived);
    final size = def.boss ? 78.0 : 64.0;
    final (face, edge, fg) = !lit
        ? (const Color(0xFFE5E9F0), const Color(0xFFB4BDCB), C.muted)
        : def.boss
            ? (C.rival, C.rivalInk, Colors.white)
            : cleared
                ? (C.primary, C.primaryInk, Colors.white)
                : (Colors.white, const Color(0xFFD9B678), _ink);
    final stars = c.progress.starsOf(def.number);
    const boxW = 104.0, boxH = 112.0;

    Widget disc = Container(
      width: size,
      height: size * 0.88,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: face,
        borderRadius:
            BorderRadius.all(Radius.elliptical(size / 2, size * 0.44)),
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 7))],
      ),
      child: lit
          ? Text('${def.number}',
              style: ts(def.boss ? 27 : 23, w: FontWeight.w800, c: fg, h: 1))
          : Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.lock_rounded,
                  size: 16,
                  color: def.boss ? C.rival : const Color(0xFF94A3B8)),
              Text('${def.number}', style: ts(14, c: fg, h: 1.1)),
            ]),
    );
    if (current && lit) {
      disc = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.7, end: 1),
        duration: const Duration(milliseconds: 520),
        curve: Curves.elasticOut,
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: disc,
      );
    }

    return Positioned(
      left: p.dx - boxW / 2,
      top: p.dy - boxH / 2,
      width: boxW,
      height: boxH,
      child: Semantics(
        key: ValueKey('stage-${def.number}'),
        button: true,
        label: L('스테이지 {0} {1}', 'Stage {0} {1}', [def.number, def.name]) +
            (!open
                ? L(', 잠김', ', locked')
                : cleared
                    ? L(', 별 {0}개', ', stars: {0}', [stars])
                    : ''),
        excludeSemantics: true,
        onTap: () => _tapStage(i),
        child: _Press(
          onTap: () => _tapStage(i),
          child: Stack(alignment: Alignment.center, children: [
            if (current && lit) _pulse(size),
            disc,
            if (def.boss && !(current && lit))
              Positioned(
                top: 0,
                child: cleared
                    ? const Icon(Icons.emoji_events_rounded,
                        size: 28, color: C.gold)
                    : CustomPaint(
                        size: const Size.square(44),
                        painter: MokPainter(
                            skin: lit ? MokSkin.rival : MokSkin.locked,
                            mood: MokMood.angry,
                            shadow: false)),
              ),
            if (cleared)
              Positioned(
                bottom: 3,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: _ink.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(999)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var k = 0; k < 3; k++)
                      Icon(Icons.star_rounded,
                          size: 15, color: k < stars ? C.gold : Colors.white24),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _pulse(double size) => AnimatedBuilder(
        animation: _idle,
        builder: (_, __) {
          final v = _idle.value;
          return Container(
            width: size + 8 + 30 * v,
            height: (size + 8 + 30 * v) * 0.9,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(80),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 1 - v), width: 4),
            ),
          );
        },
      );

  /// 길 위의 내 돌 (목목이). 제자리에서 통통, 새 스테이지가 열리면 깡충깡충.
  Widget _hero(MapLayout map) {
    const r = 72.0;
    return AnimatedBuilder(
      animation: Listenable.merge([_idle, _walk]),
      builder: (_, __) {
        final steps = max(1, _current - _from);
        final walking = !_arrived;
        final t = walking
            ? _from + steps * Curves.easeInOut.transform(_walk.value)
            : _current.toDouble();
        final p = map.along(t);
        final k = t - t.floor();
        final hop = walking ? 56 * 4 * k * (1 - k) : 0.0;
        // 제자리에서는 숨 쉬듯, 걸을 때는 뛰어오르며 늘어났다 착지하며 눌린다.
        final squash = walking
            ? 0.9 - 2.0 * sin(k * pi)
            : 0.24 * sin(_idle.value * 2 * pi);
        final boss = stageDefs[t.round().clamp(0, _last)].boss;
        final base = p.dy - (boss ? 42 : 36);
        return Positioned(
          left: p.dx - r / 2,
          top: base - r - hop + 16,
          child: IgnorePointer(
            child: CustomPaint(
              size: const Size.square(r),
              painter: MokPainter(
                  band: bandColorFor(c.progress.rank),
                  mood: walking ? MokMood.joy : MokMood.happy,
                  squash: squash.clamp(-1.0, 1.0),
                  sway: _idle.value,
                  shadow: !walking,
                  blink: _idle.value > 0.94),
            ),
          ),
        );
      },
    );
  }

  // ── 떠 있는 UI ────────────────────────────────────────

  Widget _hud() {
    final p = c.progress;
    Widget chip(Widget icon, String text, {VoidCallback? onTap}) => _Press(
          onTap: onTap ?? _showRecord,
          child: Container(
            height: 40,
            padding: const EdgeInsets.fromLTRB(9, 0, 12, 0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(color: Color(0x33111827), offset: Offset(0, 3))
              ],
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              icon,
              const SizedBox(width: 5),
              Text(text, style: ts(14, w: FontWeight.w800)),
            ]),
          ),
        );
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Align(
          alignment: Alignment.topLeft,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topLeft,
            child: Row(children: [
              chip(
                  const Icon(Icons.workspace_premium_rounded,
                      size: 20, color: C.primaryInk),
                  rankLabel(p.rank)),
              const SizedBox(width: 8),
              chip(const Icon(Icons.star_rounded, size: 21, color: C.gold),
                  '${p.totalStars(stageDefs.length)} / ${stageDefs.length * 3}'),
              const SizedBox(width: 8),
              chip(const Icon(Icons.circle, size: 18, color: C.primary),
                  '${p.pool.length} / ${p.totalStoneKinds}',
                  onTap: _openCollection),
            ]),
          ),
        ),
      ),
      const SizedBox(width: 8),
      ListenableBuilder(
        listenable: Fx.I,
        builder: (context, _) => Column(children: [
          _round(
              Fx.I.sound ? Icons.volume_up_rounded : Icons.volume_off_rounded,
              Fx.I.sound ? L('소리 끄기', 'Sound off') : L('소리 켜기', 'Sound on'),
              Fx.I.toggleSound,
              on: Fx.I.sound),
          const SizedBox(height: 10),
          _round(
              Fx.I.music ? Icons.music_note_rounded : Icons.music_off_rounded,
              Fx.I.music ? L('음악 끄기', 'Music off') : L('음악 켜기', 'Music on'),
              Fx.I.toggleMusic,
              on: Fx.I.music),
          const SizedBox(height: 10),
          _round(
              Fx.I.haptics ? Icons.vibration_rounded : Icons.mobile_off_rounded,
              Fx.I.haptics
                  ? L('진동 끄기', 'Vibration off')
                  : L('진동 켜기', 'Vibration on'),
              Fx.I.toggleHaptics,
              on: Fx.I.haptics),
          const SizedBox(height: 10),
          Stack(clipBehavior: Clip.none, children: [
            _round(Icons.collections_bookmark_rounded, L('컬렉션', 'Collection'),
                _openCollection),
            // 새로 열린 돌·유물이 있으면 금색 점.
            if (p.newItems.isNotEmpty)
              Positioned(
                top: -3,
                right: -3,
                child: IgnorePointer(
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                        color: C.gold,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 10),
          _round(Icons.question_mark_rounded, L('게임 방법', 'How to play'),
              _showHowTo),
        ]),
      ),
    ]);
  }

  Widget _round(IconData icon, String label, VoidCallback onTap,
          {bool on = true}) =>
      Semantics(
        label: label,
        button: true,
        excludeSemantics: true,
        onTap: onTap,
        child: _Press(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(color: Color(0x33111827), offset: Offset(0, 3))
              ],
            ),
            child: Icon(icon, size: 21, color: on ? C.text : C.muted),
          ),
        ),
      );

  Widget _bottom() {
    final def = stageDefs[_current];
    final target = targetFor(def, c.progress.rank);
    final done = _current < c.progress.maxCleared;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_away != 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _round(
                _away < 0
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                L('내 위치로', 'Back to my stage'),
                () => _scrollTo(_current)),
          ),
        Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: _toast == null
                ? const SizedBox.shrink()
                : Padding(
                    key: ValueKey(_toast),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                          color: C.text,
                          borderRadius: BorderRadius.circular(999)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.lock_rounded, size: 15, color: C.gold),
                        const SizedBox(width: 6),
                        Text(_toast!, style: ts(14, c: Colors.white)),
                      ]),
                    ),
                  ),
          ),
        ),
        _Press(
          key: const ValueKey('daily'),
          onTap: () {
            Fx.I.play(Snd.tap);
            c.dailyDone
                ? showDailyResult(context, c)
                : _afterTutorial(c.openDaily);
          },
          child: DailyCard(c: c),
        ),
        const SizedBox(height: 10),
        _Press(
          key: const ValueKey('play'),
          onTap: () => _tapStage(_current),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 10, 10, 10),
            decoration: BoxDecoration(
              color: C.night,
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(color: Color(0xFF101B36), offset: Offset(0, 5))
              ],
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Text('STAGE ${def.number}',
                          style: ts(12,
                              w: FontWeight.w800, c: const Color(0xFF6EE7B7))),
                      if (def.boss) ...[
                        const SizedBox(width: 6),
                        Text('BOSS',
                            style: ts(12, w: FontWeight.w800, c: C.rival)),
                      ],
                    ]),
                    const SizedBox(height: 1),
                    Text(def.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(18, w: FontWeight.w800, c: Colors.white)),
                    Text(L('목표 {0}점', 'Goal {0}', [target]),
                        style: ts(12, w: FontWeight.w400, c: C.nightText)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 54,
                padding: const EdgeInsets.fromLTRB(16, 0, 20, 0),
                decoration: BoxDecoration(
                  color: def.boss ? C.rival : C.primary,
                  borderRadius: BorderRadius.circular(17),
                  boxShadow: [
                    BoxShadow(
                        color: def.boss ? C.rivalInk : C.primaryInk,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: Row(children: [
                  Icon(Icons.play_arrow_rounded,
                      size: 25,
                      color: def.boss ? const Color(0xFF431407) : _ink),
                  const SizedBox(width: 3),
                  Text(done ? L('다시 도전', 'Replay') : L('도전', 'Play'),
                      style: ts(18,
                          w: FontWeight.w800,
                          c: def.boss ? const Color(0xFF431407) : _ink)),
                ]),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  // ── 팝업 ─────────────────────────────────────────────

  void _popup(String title, List<Widget> body) {
    Fx.I.play(Snd.tap);
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(28),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title,
                    textAlign: TextAlign.center,
                    style: ts(20, w: FontWeight.w800)),
                const SizedBox(height: 14),
                ...body,
                const SizedBox(height: 16),
                BigButton(
                    label: L('확인', 'OK'),
                    height: 50,
                    onTap: () => Navigator.of(context).pop()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, Color color, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          Icon(icon, size: 21, color: color),
          const SizedBox(width: 10),
          Expanded(
              child: Text(label,
                  style: ts(15, w: FontWeight.w400, c: C.muted, h: 1.4))),
          if (value.isNotEmpty) ...[
            const SizedBox(width: 10),
            Text(value, style: ts(16, w: FontWeight.w800)),
          ],
        ]),
      );

  void _showRecord() {
    final p = c.progress;
    final n = stageDefs.length;
    _popup(L('내 기록', 'My record'), [
      _row(Icons.workspace_premium_rounded, C.primaryInk, L('급수', 'Rank'),
          rankLabel(p.rank)),
      _row(Icons.flag_rounded, C.rival, L('깬 스테이지', 'Stages cleared'),
          '${p.maxCleared.clamp(0, n)} / $n'),
      _row(Icons.star_rounded, C.gold, L('모은 별', 'Stars'),
          '${p.totalStars(n)} / ${n * 3}'),
      _row(Icons.bolt_rounded, const Color(0xFF0EA5E9),
          L('최고 점수', 'Best score'), p.bestScore == 0 ? '-' : '${p.bestScore}'),
      _row(Icons.circle, C.primary, L('해금한 돌', 'Stones unlocked'),
          '${p.pool.length} / ${p.totalStoneKinds}'),
      _row(Icons.replay_rounded, C.muted, L('통과한 판', 'Runs cleared'),
          '${p.runsCleared} / ${p.runsFinished}'),
      const SizedBox(height: 6),
      TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            Fx.I.play(Snd.tap);
            c.openPlays();
          },
          child: Text(L('플레이 기록 보기', 'Play history'),
              style: ts(15, w: FontWeight.w800, c: C.primaryInk))),
    ]);
  }

  void _openCollection() {
    Fx.I.play(Snd.tap);
    c.openCollection();
  }

  void _showHowTo() {
    Fx.I.play(Snd.tap);
    c.openTutorial();
  }
}

/// 누르면 살짝 눌리는 버튼.
class _Press extends StatefulWidget {
  const _Press({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_Press> createState() => _PressState();
}

class _PressState extends State<_Press> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && v != _down) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? 0.94 : 1,
          duration: const Duration(milliseconds: 90),
          child: widget.child,
        ),
      );
}
