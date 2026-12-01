import 'dart:math';

import 'package:flutter/foundation.dart';

import 'core/board.dart';
import 'core/relics.dart';
import 'core/rival_ai.dart';
import 'core/run.dart';
import 'core/scoring.dart';
import 'core/stones.dart';
import 'services/storage.dart';

enum Screen { home, intro, game, settlement, result }

/// 화면 흐름과 게임 진행을 묶는 컨트롤러.
/// 스테이지 하나 = 한 판. 유물은 판 안에서 5수마다 고르고 판이 끝나면 사라진다.
class GameController extends ChangeNotifier {
  GameController(this.progress) {
    // 테스트용: 주소 뒤에 ?stage=2 를 붙이면 모든 스테이지가 열리고 그 스테이지를 바로 고른다.
    final q = int.tryParse(Uri.base.queryParameters['stage'] ?? '');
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
    result = Scorer.score(s.board, r.relics);
    lastPassed = result!.total >= s.target;
    for (final l in result!.mine) {
      bestLine = max(bestLine, l.total);
      if (l.line.length == 5) fives++;
    }
    screen = Screen.settlement;
  }

  final Progress progress;
  Screen screen = Screen.home;
  bool testMode = false;

  RunState? run;
  StageState? stage;
  RivalAI? _ai;

  /// 라이벌이 두는 중이면 입력을 막는다.
  bool busy = false;

  /// 지금 고르고 있는 유물 후보 (없으면 null).
  List<Relic>? relicOffer;
  RelicGrade? relicOfferGrade;

  /// 방금 고른 유물 (게임 화면 알림용).
  Relic? lastRelic;
  int relicPickCount = 0;

  RoundResult? result;
  bool lastPassed = false;

  // 결과 화면용
  int? endShortfall;
  StoneKind? newlyUnlocked;
  bool stageUnlocked = false;
  bool rankedUp = false;
  int bestLine = 0;
  int fives = 0;

  /// 실시간 예상 점수.
  RoundResult get live => Scorer.score(stage!.board, run!.relics);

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
    run!.select(stage!, i);
    notifyListeners();
  }

  void toggleLock() {
    if (_locked) return;
    run!.toggleLock(stage!);
    notifyListeners();
  }

  bool reroll() {
    if (_locked) return false;
    final ok = run!.reroll(stage!);
    notifyListeners();
    return ok;
  }

  Future<void> tapCell(int i) async {
    final s = stage;
    if (s == null || _locked || screen != Screen.game) return;
    final out = run!.place(s, i);
    if (out == null) return;
    s.lastRival = [];
    lastRelic = null;
    notifyListeners();
    if (s.board.isFull) {
      await _finishRound();
      return;
    }
    if (!out.turnDone) return;

    busy = true;
    notifyListeners();
    for (var k = 0; k < s.def.rivalPerTurn; k++) {
      await Future<void>.delayed(const Duration(milliseconds: 320));
      final m = run!.rivalMove(s, _ai!);
      if (m == null) break;
      s.lastRival = [...s.lastRival, m];
      notifyListeners();
    }
    final finished = s.turn;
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
    }
    notifyListeners();
  }

  void pickRelic(Relic r) {
    final s = stage!;
    final removed = run!.takeRelic(s, r);
    if (removed.isNotEmpty) {
      s.lastRival = [];
      s.lastBombed = removed.last;
    }
    relicOffer = null;
    lastRelic = r;
    relicPickCount++;
    notifyListeners();
  }

  Future<void> _finishRound() async {
    busy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    result = Scorer.score(stage!.board, run!.relics);
    lastPassed = result!.total >= stage!.target;
    for (final l in result!.mine) {
      bestLine = max(bestLine, l.total);
      if (l.line.length == 5) fives++;
    }
    busy = false;
    screen = Screen.settlement;
    notifyListeners();
  }

  void afterSettlement() {
    final p = progress;
    final r = run!;
    final before = p.unlockedCount;
    endShortfall = lastPassed ? null : stage!.target - result!.total;
    p.runsFinished++;
    stageUnlocked = false;
    rankedUp = false;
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
    newlyUnlocked =
        p.unlockedCount > before ? unlockOrder[p.unlockedCount - 1] : null;
    p.save();
    screen = Screen.result;
    notifyListeners();
  }

  int get remainingCells => stage?.board.empties.length ?? 0;

  bool isMine(int i) => stage!.board.cells[i] == Cell.mine;
}
