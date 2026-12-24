import 'package:shared_preferences/shared_preferences.dart';

import '../core/relics.dart';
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

  /// 스테이지 번호 → 지금까지 가장 많이 받은 별 (1~3). 급수가 올라도 남는다.
  Map<int, int> stars = {};

  /// 스테이지 번호 → 최고 점수 (실패한 판 포함).
  Map<int, int> bestScores = {};

  /// 첫 판 안내를 봤는지.
  bool tutorialDone = false;

  // ── 컬렉션 ──
  /// 돌·유물 이름 → 고른 횟수. 유물은 여기 있으면 '모은' 것이다.
  Map<String, int> stoneUses = {};
  Map<String, int> relicUses = {};

  /// 새로 열렸는데 아직 컬렉션에서 안 본 것 (이름).
  Set<String> newItems = {};

  void useStone(StoneKind k) =>
      stoneUses[k.name] = (stoneUses[k.name] ?? 0) + 1;

  /// 유물을 골랐다. 처음이면 컬렉션에 새로 모인다. 판을 그만둬도 남게 바로 저장.
  void useRelic(Relic r) {
    if (!relicUses.containsKey(r.name)) newItems.add(r.name);
    relicUses[r.name] = (relicUses[r.name] ?? 0) + 1;
    _saveCollection();
  }

  void clearNew() {
    if (newItems.isEmpty) return;
    newItems = {};
    _saveCollection();
  }

  /// 이 돌이 열리기까지 더 끝내야 하는 판 수 (열렸으면 0).
  int gamesUntil(StoneKind k) {
    final i = unlockOrder.indexOf(k);
    if (i < unlockedCount) return 0;
    return i ~/ unlocksPerGame + 1 - runsFinished;
  }

  Future<void> _saveCollection() async {
    await _prefs?.setStringList('stoneUses', _pack(stoneUses));
    await _prefs?.setStringList('relicUses', _pack(relicUses));
    await _prefs?.setStringList('newItems', newItems.toList());
  }

  static List<String> _pack(Map<String, int> m) =>
      [for (final e in m.entries) '${e.key}:${e.value}'];

  /// 지금은 없는 이름은 버린다.
  static Map<String, int> _unpack(List<String>? raw, Iterable<Enum> known) {
    final names = {for (final k in known) k.name};
    return {
      for (final e in raw ?? const <String>[])
        if (e.split(':') case [final k, final v])
          if (names.contains(k)) k: int.tryParse(v) ?? 1,
    };
  }

  // ── 오늘의 판 ──
  /// 마지막으로 끝낸 회차 (0 = 아직).
  int dailyDay = 0;
  int dailyScore = 0;
  int dailyStars = 0;
  int dailyBestLine = 0;

  /// 끝낸 판 모양 (공유 그림용). 칸마다 한 글자.
  String dailyBoard = '';
  int dailyBoardWidth = 0;

  /// 며칠 연속으로 했는지와 최고 기록.
  int dailyStreak = 0;
  int dailyMaxStreak = 0;

  /// 두다 만 오늘의 판: 회차와 지금까지의 행동. 앱을 껐다 켜도 이어서 둔다.
  int dailyLogDay = 0;
  String dailyLog = '';

  /// 지금 회차를 기준으로 이어지고 있는 연속 기록 (어제 안 했으면 0).
  int streakOn(int day) => dailyDay >= day - 1 ? dailyStreak : 0;

  void finishDaily(
      {required int day,
      required int score,
      required int stars,
      required int bestLine,
      required String board,
      required int boardWidth}) {
    dailyStreak = streakOn(day) + 1;
    if (dailyStreak > dailyMaxStreak) dailyMaxStreak = dailyStreak;
    dailyDay = day;
    dailyScore = score;
    dailyStars = stars;
    dailyBestLine = bestLine;
    dailyBoard = board;
    dailyBoardWidth = boardWidth;
    dailyLogDay = 0;
    dailyLog = '';
  }

  Future<void> saveDailyLog() async {
    await _prefs?.setInt('dailyLogDay', dailyLogDay);
    await _prefs?.setString('dailyLog', dailyLog);
  }

  /// 별점을 저장하기 전에 깬 스테이지는 1개로 본다.
  int starsOf(int stage) => stars[stage] ?? (stage <= maxCleared ? 1 : 0);

  int totalStars(int stages) =>
      [for (var n = 1; n <= stages; n++) starsOf(n)].fold(0, (a, b) => a + b);

  static Map<int, int> _decode(List<String>? l) => {
        for (final e in l ?? const <String>[])
          if (e.split(':') case [final k, final v])
            if ((int.tryParse(k), int.tryParse(v)) case (final n?, final x?))
              n: x,
      };

  static List<String> _encode(Map<int, int> m) =>
      [for (final e in m.entries) '${e.key}:${e.value}'];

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
    p.stars = _decode(prefs?.getStringList('stageStars'));
    p.bestScores = _decode(prefs?.getStringList('stageBest'));
    p.tutorialDone = prefs?.getBool('tutorialDone') ?? false;
    p.stoneUses = _unpack(prefs?.getStringList('stoneUses'), StoneKind.values);
    p.relicUses = _unpack(prefs?.getStringList('relicUses'), Relic.values);
    p.newItems = {...?prefs?.getStringList('newItems')};
    p.dailyDay = prefs?.getInt('dailyDay') ?? 0;
    p.dailyScore = prefs?.getInt('dailyScore') ?? 0;
    p.dailyStars = prefs?.getInt('dailyStars') ?? 0;
    p.dailyBestLine = prefs?.getInt('dailyBestLine') ?? 0;
    p.dailyBoard = prefs?.getString('dailyBoard') ?? '';
    p.dailyBoardWidth = prefs?.getInt('dailyBoardWidth') ?? 0;
    p.dailyStreak = prefs?.getInt('dailyStreak') ?? 0;
    p.dailyMaxStreak = prefs?.getInt('dailyMaxStreak') ?? 0;
    p.dailyLogDay = prefs?.getInt('dailyLogDay') ?? 0;
    p.dailyLog = prefs?.getString('dailyLog') ?? '';
    return p;
  }

  /// 저장소와 연결되지 않은 복사본 (정산 데모처럼 저장하면 안 될 때).
  Progress copy() => Progress._(null)
    ..rank = rank
    ..bestStage = bestStage
    ..maxCleared = maxCleared
    ..bestScore = bestScore
    ..runsFinished = runsFinished
    ..runsCleared = runsCleared
    ..tutorialDone = tutorialDone
    ..stoneUses = Map.of(stoneUses)
    ..relicUses = Map.of(relicUses)
    ..newItems = Set.of(newItems)
    ..stars = Map.of(stars)
    ..bestScores = Map.of(bestScores);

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
    await p.setStringList('stageStars', _encode(stars));
    await p.setStringList('stageBest', _encode(bestScores));
    await p.setBool('tutorialDone', tutorialDone);
    await _saveCollection();
    await p.setInt('dailyScore', dailyScore);
    await p.setInt('dailyStars', dailyStars);
    await p.setInt('dailyBestLine', dailyBestLine);
    await p.setString('dailyBoard', dailyBoard);
    await p.setInt('dailyBoardWidth', dailyBoardWidth);
    await p.setInt('dailyStreak', dailyStreak);
    await p.setInt('dailyMaxStreak', dailyMaxStreak);
    // 회차는 맨 나중에: 저장 도중 꺼져도 '했는데 연속이 끊긴' 상태가 남지 않는다.
    await p.setInt('dailyDay', dailyDay);
    await saveDailyLog();
  }
}
