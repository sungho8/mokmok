import 'package:shared_preferences/shared_preferences.dart';

import '../core/stones.dart';

/// 판 사이에 남는 기록 (급수, 최고 기록, 해금).
class Progress {
  Progress._(this._prefs);
  final SharedPreferences? _prefs;

  int rank = 18;
  int bestStage = 0;

  /// 깬 스테이지 중 가장 높은 번호 (0 = 아직 없음). 다음 스테이지가 열린다.
  int maxCleared = 0;
  int bestScore = 0;
  int runsFinished = 0;
  int runsCleared = 0;

  static Future<Progress> load() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      prefs = null; // 저장소를 못 쓰는 환경이면 메모리로만 진행
    }
    final p = Progress._(prefs);
    p.rank = prefs?.getInt('rank') ?? 18;
    p.bestStage = prefs?.getInt('bestStage') ?? 0;
    p.maxCleared = prefs?.getInt('maxCleared') ?? 0;
    p.bestScore = prefs?.getInt('bestScore') ?? 0;
    p.runsFinished = prefs?.getInt('runsFinished') ?? 0;
    p.runsCleared = prefs?.getInt('runsCleared') ?? 0;
    return p;
  }

  /// 저장소와 연결되지 않은 복사본 (정산 데모처럼 저장하면 안 될 때).
  Progress copy() => Progress._(null)
    ..rank = rank
    ..bestStage = bestStage
    ..maxCleared = maxCleared
    ..bestScore = bestScore
    ..runsFinished = runsFinished
    ..runsCleared = runsCleared;

  /// 판을 끝낼 때마다 unlocksPerGame개씩 해금.
  int get unlockedCount =>
      (runsFinished * unlocksPerGame).clamp(0, unlockOrder.length);

  List<StoneKind> get pool =>
      [...starterPool, ...unlockOrder.take(unlockedCount)];

  int get totalStoneKinds => starterPool.length + unlockOrder.length;

  /// 다음 판을 끝내면 해금될 돌 (없으면 빈 목록).
  List<StoneKind> get nextUnlocks =>
      unlockOrder.skip(unlockedCount).take(unlocksPerGame).toList();

  Future<void> save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setInt('rank', rank);
    await p.setInt('bestStage', bestStage);
    await p.setInt('maxCleared', maxCleared);
    await p.setInt('bestScore', bestScore);
    await p.setInt('runsFinished', runsFinished);
    await p.setInt('runsCleared', runsCleared);
  }
}
