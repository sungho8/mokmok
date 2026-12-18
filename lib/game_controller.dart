import 'dart:math';

import 'package:flutter/foundation.dart';

import 'core/board.dart';
import 'core/hints.dart';
import 'core/relics.dart';
import 'core/rival_ai.dart';
import 'core/run.dart';
import 'core/scoring.dart';
import 'core/stones.dart';
import 'services/sfx.dart';
import 'services/storage.dart';

enum Screen { home, intro, game, settlement }

/// 화면 흐름과 게임 진행을 묶는 컨트롤러.
/// 스테이지 하나 = 한 판. 유물은 판 안에서 5수마다 고르고 판이 끝나면 사라진다.
/// 라이벌 연출 간격: 차례 띠 → 첫 돌, 돌 사이, 마지막 돌 → 내 차례.
const kRivalFirstMs = 480;
const kRivalNextMs = 620;
const kRivalEndMs = 260;

class GameController extends ChangeNotifier {
  GameController(this.progress) : mapSeen = progress.maxCleared {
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
  Screen screen = Screen.home;
  bool testMode = false;

  /// 홈 지도에서 내 돌이 마지막으로 서 있던 스테이지 (새로 깨면 여기서부터 걸어간다).
  int mapSeen;

  RunState? run;
  StageState? stage;
  RivalAI? _ai;

  /// 라이벌이 두는 중이면 입력을 막는다.
  bool busy = false;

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
        Object.hashAll(b.cells),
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
    if (s == null) return const {};
    final b = s.board;
    final now = live.total;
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
    final seed = DateTime.now().microsecondsSinceEpoch;
    run = RunState(
        rank: progress.rank,
        pool: progress.pool,
        stageIndex: index,
        seed: seed);
    _ai = RivalAI(Random(seed ^ 0x5f3759df));
    relicOffer = null;
    lastRelic = null;
    relicPickCount = 0;
    bestLine = 0;
    fives = 0;
    screen = Screen.intro;
    notifyListeners();
  }

  void retry() => startStage(run!.stageIndex);

  void nextStage() =>
      startStage(min(run!.stageIndex + 1, stageDefs.length - 1));

  void beginStage() {
    stage = run!.startStage();
    busy = false;
    screen = Screen.game;
    notifyListeners();
  }

  void goHome() {
    relicOffer = null;
    screen = Screen.home;
    notifyListeners();
  }

  bool get _locked => busy || relicOffer != null;

  void selectSlot(int i) {
    if (_locked) return;
    Fx.I.play(Snd.tap);
    Fx.I.buzz(Buzz.tick);
    run!.select(stage!, i);
    notifyListeners();
  }

  void toggleLock() {
    if (_locked) return;
    Fx.I.play(Snd.tap);
    run!.toggleLock(stage!);
    notifyListeners();
  }

  bool reroll() {
    if (_locked) return false;
    final ok = run!.reroll(stage!);
    if (ok) {
      Fx.I.play(Snd.reroll);
      Fx.I.buzz(Buzz.light);
    }
    notifyListeners();
    return ok;
  }

  Future<void> tapCell(int i) async {
    final s = stage;
    if (s == null || _locked || screen != Screen.game) return;
    final before = live;
    final out = run!.place(s, i);
    if (out == null) return;
    _placeFx(before, bomb: out.hasEffect);
    s.lastRival = [];
    lastRelic = null;
    notifyListeners();
    if (s.board.isFull) {
      await _finishRound();
      return;
    }
    if (!out.turnDone) return;

    busy = true;
    rivalTurnId++;
    notifyListeners();
    // '라이벌 차례' 띠가 지나간 뒤 하나씩 떨어진다 (어디에 뒀는지 보이게).
    for (var k = 0; k < s.def.rivalPerTurn; k++) {
      await Future<void>.delayed(
          Duration(milliseconds: k == 0 ? kRivalFirstMs : kRivalNextMs));
      final rb = live;
      final m = run!.rivalMove(s, _ai!, extra: k > 0);
      if (m == null) break;
      _rivalFx(rb);
      s.lastRival = [...s.lastRival, m];
      notifyListeners();
    }
    await Future<void>.delayed(const Duration(milliseconds: kRivalEndMs));
    final finished = s.turn;
    if (run!.endTurn(s).isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 260));
      Fx.I.play(Snd.place);
      Fx.I.buzz(Buzz.light);
      notifyListeners();
    }
    s.turn++;
    busy = false;
    if (s.board.isFull) {
      notifyListeners();
      await _finishRound();
      return;
    }
    final grade = relicGradeAfterTurn(finished);
    if (grade != null) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      relicOfferGrade = grade;
      relicOffer = run!.offerRelics(grade);
      Fx.I.play(Snd.relic);
      Fx.I.buzz(Buzz.light);
    }
    notifyListeners();
  }

  void pickRelic(Relic r) {
    final s = stage!;
    final removed = run!.takeRelic(s, r);
    Fx.I.play(removed.isNotEmpty ? Snd.bomb : Snd.pick);
    Fx.I.buzz(Buzz.medium);
    if (removed.isNotEmpty) {
      s.lastRival = [];
      s.lastBombed = removed.last;
    }
    s.lastPlaced = null;
    relicOffer = null;
    lastRelic = r;
    relicPickCount++;
    notifyListeners();
  }

  /// 내 돌 소리. 새 줄이 생기면 그 줄 점수만큼 높은 음.
  void _placeFx(RoundResult before, {required bool bomb}) {
    final after = live;
    final best = _newLineScore(before.mine, after.mine);
    if (bomb) {
      Fx.I.play(Snd.bomb);
      Fx.I.buzz(Buzz.heavy);
    } else {
      Fx.I.play(Snd.place);
    }
    if (best > 0) {
      // 3점 → 0단계, 40점 이상 → 맨 위 단계
      final step = (best <= 3 ? 0 : (log(best / 3) / log(40 / 3) * 11).round());
      Fx.I.play(Snd.line(step));
      Fx.I.buzz(best >= 15 ? Buzz.medium : Buzz.light);
    } else if (!bomb) {
      Fx.I.buzz(Buzz.tick);
    }
  }

  void _rivalFx(RoundResult before) {
    Fx.I.play(Snd.rival, volume: 0.8);
    final after = live;
    if (_newLineScore(before.rival, after.rival) > 0) {
      Fx.I.play(Snd.minus, volume: 0.7);
      Fx.I.buzz(Buzz.light);
    }
  }

  /// 새로 생기거나 점수가 오른 줄 중 가장 큰 점수 (없으면 0).
  int _newLineScore(List<LineResult> before, List<LineResult> after) {
    final old = {for (final l in before) _lineKey(l): l.total};
    var best = 0;
    for (final l in after) {
      final prev = old[_lineKey(l)];
      if (prev == null || l.total > prev) best = max(best, l.total);
    }
    return best;
  }

  String _lineKey(LineResult l) => l.line.cells.join(',');

  Future<void> _finishRound() async {
    busy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    result = _score(stage!);
    lastPassed = result!.total >= stage!.target;
    for (final l in result!.mine) {
      bestLine = max(bestLine, l.total);
      if (l.line.length == 5) fives++;
    }
    busy = false;
    _commitResult();
    screen = Screen.settlement;
    notifyListeners();
  }

  /// 판 결과를 진행도에 반영한다. 정산 연출 전에 저장해서
  /// 정산 도중 앱을 꺼도 클리어·해금이 남는다. 끝 패널은 이 값을 보여준다.
  void _commitResult({bool save = true}) {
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
      if (r.isLastStage && p.rank > 1) {
        p.rank--;
        rankedUp = true;
      }
    }
    if (r.stageIndex + 1 > p.bestStage) p.bestStage = r.stageIndex + 1;
    if (result!.total > p.bestScore) p.bestScore = result!.total;
    newlyUnlocked = unlockOrder.sublist(before, p.unlockedCount);
    if (save) p.save();
  }

  /// 끝 패널의 큰 버튼: 통과했고 다음 스테이지가 있으면 다음 스테이지로.
  bool get hasNextStage => lastPassed && !run!.isLastStage;

  int get remainingCells => stage?.board.empties.length ?? 0;

  bool isMine(int i) => stage!.board.cells[i] == Cell.mine;
}
