import 'dart:math';

import 'package:flutter/foundation.dart';

import 'core/board.dart';
import 'core/relics.dart';
import 'core/rival_ai.dart';
import 'core/run.dart';
import 'core/scoring.dart';
import 'core/stones.dart';
import 'services/storage.dart';

enum Screen { home, intro, game, settlement, relic, runEnd }

/// 화면 흐름과 게임 진행을 묶는 컨트롤러.
class GameController extends ChangeNotifier {
  GameController(this.progress);

  final Progress progress;
  Screen screen = Screen.home;

  RunState? run;
  StageState? stage;
  RivalAI? _ai;

  /// 라이벌이 두는 중이면 입력을 막는다.
  bool busy = false;

  RoundResult? result;
  bool lastPassed = false;
  List<Relic> relicChoices = [];

  // 런 종료 화면용
  bool runCleared = false;
  int? endShortfall;
  StoneKind? newlyUnlocked;
  bool rankedUp = false;
  int runBestLine = 0;
  int runFives = 0;

  /// 실시간 예상 점수.
  RoundResult get live => Scorer.score(stage!.board, run!.relics);

  void startRun() {
    final seed = DateTime.now().microsecondsSinceEpoch;
    run = RunState(rank: progress.rank, pool: progress.pool, seed: seed);
    _ai = RivalAI(Random(seed ^ 0x5f3759df));
    runBestLine = 0;
    runFives = 0;
    screen = Screen.intro;
    notifyListeners();
  }

  void beginStage() {
    stage = run!.startStage();
    busy = false;
    screen = Screen.game;
    notifyListeners();
  }

  void goHome() {
    screen = Screen.home;
    notifyListeners();
  }

  void selectSlot(int i) {
    if (busy) return;
    run!.select(stage!, i);
    notifyListeners();
  }

  void toggleLock() {
    if (busy) return;
    run!.toggleLock(stage!);
    notifyListeners();
  }

  bool reroll() {
    if (busy) return false;
    final ok = run!.reroll(stage!);
    notifyListeners();
    return ok;
  }

  Future<void> tapCell(int i) async {
    final s = stage;
    if (s == null || busy || screen != Screen.game) return;
    final out = run!.place(s, i);
    if (out == null) return;
    s.lastRival = [];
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
    s.turn++;
    busy = false;
    notifyListeners();
    if (s.board.isFull) await _finishRound();
  }

  Future<void> _finishRound() async {
    busy = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 450));
    result = Scorer.score(stage!.board, run!.relics);
    lastPassed = result!.total >= stage!.target;
    for (final l in result!.mine) {
      runBestLine = max(runBestLine, l.total);
      if (l.line.length == 5) runFives++;
    }
    busy = false;
    screen = Screen.settlement;
    notifyListeners();
  }

  void afterSettlement() {
    if (!lastPassed) {
      _endRun(cleared: false);
      return;
    }
    if (run!.isLastStage) {
      _endRun(cleared: true);
      return;
    }
    relicChoices = run!.relicChoices();
    screen = Screen.relic;
    notifyListeners();
  }

  void pickRelic(Relic r) {
    run!.relics.add(r);
    run!.stageIndex++;
    screen = Screen.intro;
    notifyListeners();
  }

  void _endRun({required bool cleared}) {
    final p = progress;
    final before = p.unlockedCount;
    runCleared = cleared;
    endShortfall = cleared ? null : stage!.target - result!.total;
    p.runsFinished++;
    if (cleared) {
      p.runsCleared++;
      rankedUp = p.rank > 1;
      if (rankedUp) p.rank--;
    } else {
      rankedUp = false;
    }
    final reached = run!.stageIndex + 1;
    if (reached > p.bestStage) p.bestStage = reached;
    if (result!.total > p.bestScore) p.bestScore = result!.total;
    newlyUnlocked =
        p.unlockedCount > before ? unlockOrder[p.unlockedCount - 1] : null;
    p.save();
    screen = Screen.runEnd;
    notifyListeners();
  }

  int get remainingCells => stage?.board.empties.length ?? 0;

  bool isMine(int i) => stage!.board.cells[i] == Cell.mine;
}
