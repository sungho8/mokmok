import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'core/board.dart';
import 'core/daily.dart';
import 'core/hints.dart';
import 'core/move_fx.dart';
import 'core/relics.dart';
import 'core/rival_ai.dart';
import 'core/run.dart';
import 'core/scoring.dart';
import 'core/stones.dart';
import 'services/music.dart';
import 'services/play_log.dart';
import 'services/sfx.dart';
import 'services/storage.dart';

enum Screen { home, collection, plays, tutorial, intro, game, settlement }

/// 어떤 판인지. practice = 이미 끝낸 오늘의 판을 연습으로 다시 두는 것 (기록 안 함).
enum PlayMode { stage, daily, practice }

/// 화면 흐름과 게임 진행을 묶는 컨트롤러.
/// 스테이지 하나 = 한 판. 유물은 판 안에서 5수마다 고르고 판이 끝나면 사라진다.
/// 라이벌 연출 간격: 차례 표시 → 첫 돌, 돌 사이, 마지막 돌 → 내 차례.
const kRivalFirstMs = 300;
const kRivalNextMs = 620;
const kRivalEndMs = 260;

class GameController extends ChangeNotifier {
  GameController(this.progress, {DateTime Function()? now, PlayLog? plays})
      : _now = now ?? DateTime.now,
        plays = plays ?? PlayLog.I,
        mapSeen = progress.maxCleared {
    // 테스트용: 주소 뒤에 ?stage=2 를 붙이면 모든 스테이지가 열리고 그 스테이지를 바로 고른다.
    // 앱 빌드에서는 --dart-define=STAGE=5.
    const stageDefine = String.fromEnvironment('STAGE');
    final q = int.tryParse(Uri.base.queryParameters['stage'] ?? stageDefine);
    if (q != null) {
      testMode = true;
      startStage((q - 1).clamp(0, stageDefs.length - 1).toInt());
    }
    // 테스트용: 웹 주소 ?settle=1 (통과) / ?settle=fail (실패) 이면 정해진 판으로 정산 화면부터.
    // 앱 빌드에서는 --dart-define=SETTLE=1 (또는 fail).
    const settleDefine = String.fromEnvironment('SETTLE');
    final demo = Uri.base.queryParameters['settle'] ??
        (settleDefine.isEmpty ? null : settleDefine);
    if (demo != null) {
      testMode = true;
      demoSettlement(fail: demo == 'fail');
    }
    // 개발자용: 웹 주소 ?plays=1 (앱은 --dart-define=PLAYS=1) 이면 모두의 플레이 기록부터.
    const playsDefine = String.fromEnvironment('PLAYS');
    if ((Uri.base.queryParameters['plays'] ?? playsDefine).isNotEmpty) {
      playsAdmin = true;
      screen = Screen.plays;
    }
  }

  void demoSettlement({required bool fail}) {
    startStage(0);
    final r = run!;
    if (!fail) r.relics.addAll([Relic.edge, Relic.crossroad, Relic.fourMaster]);
    final s = stage = r.startStage();
    // 실패 판은 배율돌을 빼서 목표에 조금 못 미치게.
    final layout =
        'T M M M R M / M R ${fail ? 'M' : 'X'} S S R / T R M M M M / '
        'R M P M R R / M M M R R M / T M R R R M';
    final rows = layout.split('/').map((e) => e.trim().split(' ')).toList();
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final i = s.board.index(x, y);
        final t = rows[y][x];
        s.board.cells[i] = t == 'R' ? Cell.rival : Cell.mine;
        final kind = switch (t) {
          'T' => StoneKind.three,
          'S' => StoneKind.four,
          'X' => StoneKind.mult,
          'P' => StoneKind.five,
          _ => null,
        };
        if (kind != null) s.board.kinds[i] = kind;
      }
    }
    result = _score(s);
    lastPassed = result!.total >= s.target;
    for (final l in result!.mine) {
      bestLine = max(bestLine, l.total);
      if (l.line.length == 5) fives++;
    }
    // 가짜 판이라 진행도는 저장하지 않는다 (끝 패널 표시용 값만 계산).
    _commitResult(save: false);
    screen = Screen.settlement;
  }

  final Progress progress;
  final DateTime Function() _now;

  /// 플레이 기록. 테스트용으로 연 판(testMode)은 남기지 않는다.
  final PlayLog plays;

  /// 플레이 기록 화면에서 모두의 기록도 보여 줄지.
  bool playsAdmin = false;

  PlayMode mode = PlayMode.stage;

  /// 지금 두는 (또는 방금 끝낸) 오늘의 판.
  DailyPuzzle? puzzle;
  bool get isDaily => mode != PlayMode.stage;

  /// 오늘 회차와 오늘의 판.
  int get today => DailyPuzzle.dayOf(_now());
  DailyPuzzle get todayPuzzle => DailyPuzzle.of(today);
  bool get dailyDone => progress.dailyDay == today;
  bool get dailyStarted =>
      progress.dailyLogDay == today && progress.dailyLog.isNotEmpty;

  /// 다음 오늘의 판까지 남은 시간.
  Duration get untilNextDaily {
    final n = _now();
    return DateTime(n.year, n.month, n.day + 1).difference(n);
  }

  /// 저장된 행동을 다시 두는 중 (소리·연출·기다림 없이).
  bool _replaying = false;

  Screen screen = Screen.home;

  /// 보스 스테이지인지 (오늘의 판은 보스로 치지 않는다).
  bool get isBoss => !isDaily && (stage?.def.boss ?? false);

  /// 지금 화면의 배경음악. 정산은 점수 소리가 주인공이라 조용히.
  Track? get track => switch (screen) {
        Screen.game => isBoss ? Track.boss : Track.game,
        Screen.settlement => null,
        _ => Track.home,
      };
  bool testMode = false;

  /// 홈 지도에서 내 돌이 마지막으로 서 있던 스테이지 (새로 깨면 여기서부터 걸어간다).
  int mapSeen;

  RunState? run;
  StageState? stage;
  RivalAI? _ai;

  /// 라이벌이 두는 중이면 입력을 막는다.
  bool busy = false;

  /// 방금 둔 수의 결과를 보여 주는 중 (라이벌 차례 전). 누르면 건너뛴다.
  bool resolving = false;

  /// 방금 둔 수·고른 유물의 연출. 건너뛰면 null.
  MoveFx? moveFx;
  int _fxId = 0;

  /// 점수가 날아가 닿기 전까지 점수 막대에 붙잡아 두는 옛 합계.
  int? heldTotal;
  Completer<void>? _beatDone;
  bool _skipFx = false;

  /// 라이벌 차례가 시작될 때마다 1씩 (차례 띠 연출 키).
  int rivalTurnId = 0;

  /// 지금 고르고 있는 유물 후보 (없으면 null).
  List<Relic>? relicOffer;
  RelicGrade? relicOfferGrade;

  /// 방금 고른 유물 (게임 화면 알림용).
  Relic? lastRelic;
  int relicPickCount = 0;

  RoundResult? result;
  bool lastPassed = false;

  // 정산 끝 패널용 (정산이 시작될 때 정해짐)
  List<StoneKind> newlyUnlocked = const [];
  bool stageUnlocked = false;
  bool rankedUp = false;

  /// 이번 판의 별, 그리고 그 전까지의 최고 별.
  int lastStars = 0;
  int starsBefore = 0;
  int bestLine = 0;
  int fives = 0;

  /// 실시간 예상 점수.
  RoundResult get live => _score(stage!);

  /// 칸 i 의 돌이 지금 점수에 주는 몫 (그 돌을 뺐을 때와의 차이).
  int contributionOf(int i) {
    final s = stage!;
    final b = s.board.copy()..clear(i);
    final without = Scorer.score(b, run!.relics,
        target: s.target, rerollsLeft: s.rerollsLeft);
    return live.total - without.total;
  }

  int _scoreOf(StageState s, Board b) =>
      Scorer.score(b, run!.relics, target: s.target, rerollsLeft: s.rerollsLeft)
          .total;

  /// 이번 라이벌 차례를 휴전으로 통째로 쉬는지.
  bool rivalResting = false;

  Object? _hintKey;
  Map<int, CellHint> _hints = const {};

  /// 고른 돌을 어디에 두면 효과가 나는지 (칸 → 힌트). 내 차례에만.
  /// 금색 = 지금 두면 이 돌 효과로 바로 붙는 점수 (기본돌을 둘 때와 비교).
  /// 초록 = 자리 조건은 맞음 (줄이 생기면 발동).
  Map<int, CellHint> get placementHints {
    final s = stage;
    if (s == null || _locked || s.inMultiPlacement) return const {};
    final kind = s.selectedKind;
    if (kind == StoneKind.basic || stoneDefs[kind]!.placements > 1) {
      return const {};
    }
    final b = s.board;
    final key = Object.hash(
        kind,
        s.turn,
        s.locked,
        s.selected,
        run!.relics.length,
        Object.hash(Object.hashAll(b.cells), b.gold.length, s.rerollsLeft),
        Object.hashAll(b.kinds.values));
    if (key == _hintKey) return _hints;
    final out = <int, CellHint>{};
    final seen = <int>{};
    for (var k = 0; k < b.cells.length; k++) {
      if (!run!.canPlace(s, k)) continue;
      final t = run!.targetCell(s, k);
      if (!seen.add(t)) continue;
      final gain = _scoreOf(s, run!.previewPlace(s, t, kind)) -
          _scoreOf(s, run!.previewPlace(s, t, StoneKind.basic));
      if (gain > 0) {
        out[t] = CellHint('+$gain', fires: true);
        continue;
      }
      final cond = b.cells[t] == Cell.empty ? spotCondition(b, t, kind) : null;
      if (cond != null) out[t] = CellHint(cond);
    }
    _hintKey = key;
    return _hints = out;
  }

  /// 판 위 특수 돌마다 지금 효과로 더해지는(빠지는) 점수. 0 이면 빠진다.
  /// (그 돌을 기본돌로 바꿨을 때와의 차이)
  Map<int, int> get effectGains {
    final s = stage;
    return s == null ? const {} : _gainsOf(s, s.board);
  }

  Map<int, int> _gainsOf(StageState s, Board b) {
    final now = _scoreOf(s, b);
    final out = <int, int>{};
    for (final e in b.kinds.entries) {
      if (e.value == StoneKind.basic || b.cells[e.key] != Cell.mine) continue;
      final plain = b.copy()..kinds[e.key] = StoneKind.basic;
      final d = now - _scoreOf(s, plain);
      if (d != 0) out[e.key] = d;
    }
    return out;
  }

  RoundResult _score(StageState s) => Scorer.score(s.board, run!.relics,
      target: s.target, rerollsLeft: s.rerollsLeft);

  bool isStageOpen(int index) =>
      testMode || index <= progress.maxCleared.clamp(0, stageDefs.length - 1);

  void startStage(int index) {
    mode = PlayMode.stage;
    puzzle = null;
    final seed = DateTime.now().microsecondsSinceEpoch;
    run = RunState(
        rank: progress.rank,
        pool: progress.pool,
        stageIndex: index,
        seed: seed);
    _ai = RivalAI(Random(seed ^ 0x5f3759df));
    relicOffer = null;
    _clearFx();
    lastRelic = null;
    relicPickCount = 0;
    bestLine = 0;
    fives = 0;
    screen = Screen.intro;
    notifyListeners();
  }

  /// 오늘의 판 시작 화면으로. 이미 끝냈으면 연습으로 둔다.
  void startDaily() {
    startStage(todayPuzzle.stageIndex);
    puzzle = todayPuzzle;
    mode = dailyDone ? PlayMode.practice : PlayMode.daily;
    run = puzzle!.newRun();
    _ai = null;
    notifyListeners();
  }

  /// 홈에서 오늘의 판을 누르면: 두다 만 판은 시작 화면 없이 바로 이어 둔다.
  void openDaily() {
    final resume = dailyStarted;
    startDaily();
    if (resume && mode == PlayMode.daily) beginStage();
  }

  VoidCallback? _afterTutorial;

  /// 첫 판 안내. 끝나면 [then], 없으면 홈으로.
  void openTutorial({VoidCallback? then}) {
    _afterTutorial = then;
    screen = Screen.tutorial;
    notifyListeners();
  }

  /// 첫 판 안내를 끝내거나 건너뛴다.
  void finishTutorial() {
    progress.tutorialDone = true;
    progress.save();
    (_afterTutorial ?? goHome)();
  }

  void retry() {
    plays.leave('retry');
    isDaily ? startDaily() : startStage(run!.stageIndex);
  }

  void nextStage() {
    plays.leave('next');
    startStage(min(run!.stageIndex + 1, stageDefs.length - 1));
  }

  void beginStage() {
    stage = run!.startStage();
    busy = false;
    screen = Screen.game;
    if (!testMode) {
      plays.begin(
          mode: mode.name,
          stage: run!.stageIndex + 1,
          target: stage!.target,
          day: puzzle?.day ?? 0,
          resume: mode == PlayMode.daily && dailyStarted);
    }
    if (mode == PlayMode.daily) {
      if (progress.dailyLogDay == puzzle!.day && progress.dailyLog.isNotEmpty) {
        _resumeDaily();
      } else {
        progress.dailyLogDay = puzzle!.day;
        progress.dailyLog = '';
      }
    }
    notifyListeners();
  }

  // ── 오늘의 판 행동 기록 ──
  // s0 상점 고르기 · p12 칸에 두기 · l 잠금 · r 리롤 · u1 유물 고르기

  void _log(String action) {
    if (_replaying || mode != PlayMode.daily) return;
    final p = progress;
    p.dailyLog = p.dailyLog.isEmpty ? action : '${p.dailyLog}.$action';
    p.saveDailyLog();
  }

  /// 두다 만 판을 처음부터 같은 행동으로 다시 두어 되살린다.
  /// 판·상점·라이벌이 모두 시드로 정해져 있어 결과가 똑같다.
  Future<void> _resumeDaily() async {
    _replaying = true;
    final acts = progress.dailyLog.split('.');
    for (final a in acts) {
      final n = int.tryParse(a.substring(1)) ?? 0;
      switch (a[0]) {
        case 's':
          selectSlot(n);
        case 'p':
          await tapCell(n);
        case 'l':
          toggleLock();
        case 'r':
          reroll();
        case 'u':
          final o = relicOffer;
          if (o != null && n < o.length) pickRelic(o[n]);
      }
      if (screen != Screen.game) break;
    }
    _replaying = false;
    notifyListeners();
  }

  void _play(String s, {double volume = 1}) {
    if (!_replaying) Fx.I.play(s, volume: volume);
  }

  void _buzz(Buzz b) {
    if (!_replaying) Fx.I.buzz(b);
  }

  /// 연출 기다림 배율 (테스트에서 0).
  @visibleForTesting
  static double pace = 1;

  Future<void> _pause(int ms) => _replaying || pace == 0
      ? Future<void>.value()
      : Future<void>.delayed(Duration(milliseconds: (ms * pace).round()));

  /// 내 수의 결과를 보여 주는 동안의 기다림. [skipResult]로 끊긴다.
  Future<void> _beat(int ms) async {
    if (_replaying || pace == 0 || _skipFx || ms <= 0) return;
    final done = _beatDone = Completer<void>();
    final timer = Timer(Duration(milliseconds: (ms * pace).round()), () {
      if (!done.isCompleted) done.complete();
    });
    await done.future;
    timer.cancel();
  }

  /// 결과 연출을 건너뛰고 바로 라이벌 차례로.
  void skipResult() {
    if (!resolving) return;
    _skipFx = true;
    moveFx = null;
    heldTotal = null;
    final d = _beatDone;
    if (d != null && !d.isCompleted) d.complete();
    notifyListeners();
  }

  void _clearFx() {
    moveFx = null;
    heldTotal = null;
    resolving = false;
  }

  void openCollection() {
    screen = Screen.collection;
    notifyListeners();
  }

  void openPlays() {
    screen = Screen.plays;
    notifyListeners();
  }

  void goHome() {
    plays.leave('home');
    relicOffer = null;
    screen = Screen.home;
    notifyListeners();
  }

  bool get _locked => busy || resolving || relicOffer != null;

  void selectSlot(int i) {
    if (_locked) return;
    _play(Snd.tap);
    _buzz(Buzz.tick);
    run!.select(stage!, i);
    _log('s$i');
    notifyListeners();
  }

  void toggleLock() {
    if (_locked) return;
    _play(Snd.tap);
    run!.toggleLock(stage!);
    _log('l');
    notifyListeners();
  }

  bool reroll() {
    if (_locked) return false;
    final ok = run!.reroll(stage!);
    if (ok) {
      _log('r');
      _play(Snd.reroll);
      _buzz(Buzz.light);
    }
    notifyListeners();
    return ok;
  }

  Future<void> tapCell(int i) async {
    final s = stage;
    if (s == null || _locked || screen != Screen.game) return;
    final before = live;
    final boardBefore = s.board.copy();
    final gainsBefore = effectGains;
    final kind = s.placing ?? s.selectedKind;
    // 상점에서 고른 돌을 처음 놓는 순간만 센다 (쌍돌의 두 번째는 빼고).
    final picked = s.inMultiPlacement ? null : s.selectedKind;
    final out = run!.place(s, i);
    if (out == null) return;
    if (picked != null && !_replaying) progress.useStone(picked);
    _log('p$i');
    if (!_replaying) plays.turn(s.turn);
    s.lastRival = [];
    lastRelic = null;
    if (!_replaying) {
      moveFx = MoveFx.of(
          id: ++_fxId,
          cell: out.cell,
          before: boardBefore,
          after: s.board,
          was: before,
          now: live,
          gainsBefore: gainsBefore,
          gainsAfter: effectGains,
          touched: {...out.effectCells, ...out.exploded},
          kind: kind,
          gravity: s.def.has(StageRule.gravity));
    }
    // 돌을 더 둘 차례면 기다리지 않는다.
    final ends = out.turnDone || s.board.isFull;
    if (ends && moveFx != null) {
      await _showResult(before, bomb: out.hasEffect);
    } else {
      _play(Snd.place);
      _impactFx(before, bomb: out.hasEffect);
      notifyListeners();
    }
    if (s.board.isFull) {
      await _finishRound();
      return;
    }
    if (!out.turnDone) return;

    busy = true;
    plays.rival(true);
    rivalTurnId++;
    rivalResting = s.truce >= s.def.rivalPerTurn;
    notifyListeners();
    // '라이벌 차례' 표시가 뜬 뒤 하나씩 떨어진다 (어디에 뒀는지 보이게).
    for (var k = 0; k < s.def.rivalPerTurn; k++) {
      await _pause(k == 0 ? kRivalFirstMs : kRivalNextMs);
      if (run!.restRival(s)) continue;
      final rb = live;
      final rng = run!.rivalRng(s, k);
      final m =
          run!.rivalMove(s, rng == null ? _ai! : RivalAI(rng), extra: k > 0);
      if (m == null) break;
      _rivalFx(rb);
      s.lastRival = [...s.lastRival, m];
      notifyListeners();
    }
    await _pause(kRivalEndMs);
    final finished = s.turn;
    if (run!.endTurn(s).isNotEmpty) {
      await _pause(260);
      _play(switch (s.event) {
        StageRule.moss => Snd.moss,
        StageRule.tide => Snd.tide,
        StageRule.melt => Snd.melt,
        StageRule.raid => Snd.raid,
        _ => Snd.place,
      });
      _buzz(Buzz.light);
      notifyListeners();
    }
    s.turn++;
    busy = false;
    plays.rival(false);
    if (s.board.isFull) {
      notifyListeners();
      await _finishRound();
      return;
    }
    final grade = relicGradeAfterTurn(finished);
    if (grade != null) {
      await _pause(250);
      relicOfferGrade = grade;
      relicOffer = run!.offerRelics(grade);
      _play(Snd.relic);
      _buzz(Buzz.light);
    }
    notifyListeners();
  }

  void pickRelic(Relic r) {
    final s = stage!;
    final before = live;
    final boardBefore = s.board.copy();
    final gainsBefore = effectGains;
    _log('u${relicOffer!.indexOf(r)}');
    final removed = run!.takeRelic(s, r);
    if (!_replaying) progress.useRelic(r);
    _play(removed.isNotEmpty ? Snd.bomb : Snd.pick);
    _buzz(Buzz.medium);
    if (removed.isNotEmpty) {
      s.lastRival = [];
      s.lastBombed = removed.last;
    }
    s.lastPlaced = null;
    relicOffer = null;
    lastRelic = r;
    relicPickCount++;
    if (!_replaying) {
      moveFx = MoveFx.of(
          id: ++_fxId,
          cell: null,
          before: boardBefore,
          after: s.board,
          was: before,
          now: live,
          gainsBefore: gainsBefore,
          gainsAfter: effectGains,
          touched: removed,
          gravity: s.def.has(StageRule.gravity));
    }
    notifyListeners();
  }

  /// 내 수의 결과를 순서대로: 떨어짐 → 터짐·줄 → 유물 하나씩 → 합계.
  Future<void> _showResult(RoundResult before, {required bool bomb}) async {
    final fx = moveFx!;
    resolving = true;
    _skipFx = false;
    if (fx.gain != 0) heldTotal = before.total;
    _play(Snd.place);
    notifyListeners();
    var at = 0;
    Future<void> until(int ms) async {
      await _beat(ms - at);
      at = ms;
    }

    await until(MoveFx.impact);
    _impactFx(before, bomb: bomb);
    for (var k = 0; k < fx.steps.length; k++) {
      await until(fx.stepAt(k));
      if (!_skipFx) _play(Snd.mult, volume: 0.8);
    }
    await until(fx.arriveAt);
    if (heldTotal != null) {
      heldTotal = null;
      if (fx.gain > 0) _play(Snd.chip, volume: 0.8);
      notifyListeners();
    }
    await until(fx.endAt);
    resolving = false;
  }

  /// 돌이 판에 닿는 순간의 소리. 새 줄이 생기면 그 줄 점수만큼 높은 음.
  void _impactFx(RoundResult before, {required bool bomb}) {
    final best = _newLineScore(before.mine, live.mine);
    final fx = moveFx;
    // 효과마다 다른 소리: 빼앗음 · 부숨 · 칸만 바뀜.
    if (bomb && fx != null && fx.struck.isEmpty) {
      _play(fx.flipped.isNotEmpty ? Snd.flip : Snd.pick);
      _buzz(fx.flipped.isNotEmpty ? Buzz.medium : Buzz.light);
    } else if (bomb) {
      _play(Snd.bomb);
      _buzz(Buzz.heavy);
    }
    if (best > 0) {
      // 3점 → 0단계, 40점 이상 → 맨 위 단계
      final step = (best <= 3 ? 0 : (log(best / 3) / log(40 / 3) * 11).round());
      _play(Snd.line(step));
      _buzz(best >= 15 ? Buzz.medium : Buzz.light);
    } else if (!bomb) {
      final blocked = fx?.blocked.isNotEmpty ?? false;
      if (blocked) _play(Snd.guard, volume: 0.8);
      _buzz(blocked ? Buzz.light : Buzz.tick);
    }
  }

  void _rivalFx(RoundResult before) {
    _play(Snd.rival, volume: 0.8);
    final after = live;
    if (_newLineScore(before.rival, after.rival) > 0) {
      _play(Snd.minus, volume: 0.7);
      _buzz(Buzz.light);
    }
  }

  /// 새로 생기거나 점수가 오른 줄 중 가장 큰 점수 (없으면 0).
  int _newLineScore(List<LineResult> before, List<LineResult> after) {
    final old = {for (final l in before) _lineKey(l): l.plain};
    var best = 0;
    for (final l in after) {
      final prev = old[_lineKey(l)];
      if (prev == null || l.plain > prev) best = max(best, l.plain);
    }
    return best;
  }

  String _lineKey(LineResult l) => l.line.cells.join(',');

  Future<void> _finishRound() async {
    busy = true;
    notifyListeners();
    await _pause(450);
    result = _score(stage!);
    lastPassed = result!.total >= stage!.target;
    for (final l in result!.mine) {
      bestLine = max(bestLine, l.total);
      if (l.line.length == 5) fives++;
    }
    busy = false;
    _commitResult();
    plays.finish(score: result!.total, stars: lastStars);
    screen = Screen.settlement;
    notifyListeners();
  }

  /// 판 결과를 진행도에 반영한다. 정산 연출 전에 저장해서
  /// 정산 도중 앱을 꺼도 클리어·해금이 남는다. 끝 패널은 이 값을 보여준다.
  void _commitResult({bool save = true}) {
    if (isDaily) return _commitDaily();
    final p = save ? progress : progress.copy();
    final r = run!;
    final before = p.unlockedCount;
    p.runsFinished++;
    stageUnlocked = false;
    rankedUp = false;
    final number = r.stageIndex + 1;
    final total = result!.total;
    starsBefore = p.starsOf(number);
    lastStars = starsFor(total, stage!.target);
    if (lastStars > (p.stars[number] ?? 0)) p.stars[number] = lastStars;
    final prevBest = p.bestScores[number];
    if (prevBest == null || total > prevBest) p.bestScores[number] = total;
    if (lastPassed) {
      p.runsCleared++;
      if (r.stageIndex + 1 > p.maxCleared) {
        p.maxCleared = r.stageIndex + 1;
        stageUnlocked = !r.isLastStage;
      }
      if (r.ranksUp && p.rank > 1) {
        p.rank--;
        rankedUp = true;
      }
    }
    if (r.stageIndex + 1 > p.bestStage) p.bestStage = r.stageIndex + 1;
    if (result!.total > p.bestScore) p.bestScore = result!.total;
    newlyUnlocked = unlockOrder.sublist(before, p.unlockedCount);
    p.newItems.addAll(newlyUnlocked.map((k) => k.name));
    if (save) p.save();
  }

  void _commitDaily() {
    final s = stage!, p = progress;
    newlyUnlocked = const [];
    stageUnlocked = rankedUp = false;
    lastStars = starsFor(result!.total, s.target);
    starsBefore = 0;
    if (mode != PlayMode.daily) return;
    p.finishDaily(
        day: puzzle!.day,
        score: result!.total,
        stars: lastStars,
        bestLine: bestLine,
        board: encodeBoard(s.board, result!),
        boardWidth: s.board.width);
    p.save();
  }

  /// 끝 패널의 큰 버튼: 통과했고 다음 스테이지가 있으면 다음 스테이지로.
  bool get hasNextStage => !isDaily && lastPassed && !run!.isLastStage;

  int get remainingCells => stage?.board.empties.length ?? 0;

  bool isMine(int i) => stage!.board.cells[i] == Cell.mine;
}

/// 끝난 판을 칸마다 한 글자로. m 내 돌 · M 가장 큰 줄 · r 라이벌 · x 잠김 · - 구멍.
String encodeBoard(Board b, RoundResult r) {
  final best = r.mine.isEmpty ? const <int>{} : r.mine.last.line.cells.toSet();
  return [
    for (var i = 0; i < b.cells.length; i++)
      switch (b.cells[i]) {
        Cell.mine => best.contains(i) ? 'M' : 'm',
        Cell.rival => 'r',
        Cell.lock => 'x',
        _ => '-',
      }
  ].join();
}
