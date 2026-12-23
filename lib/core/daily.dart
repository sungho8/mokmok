import 'run.dart';
import 'seeded.dart';
import 'stones.dart';

/// 오늘의 판: 날짜가 같으면 누구나 같은 판·같은 상점·같은 유물 후보를 받는다.
class DailyPuzzle {
  const DailyPuzzle._(this.day, this.stageIndex, this.seed);

  /// 1부터 세는 회차.
  final int day;
  final int stageIndex;
  final int seed;

  StageDef get def => stageDefs[stageIndex];

  /// 1회차 날짜.
  static final _first = DateTime.utc(2026, 12, 23);

  static int dayOf(DateTime now) =>
      DateTime.utc(now.year, now.month, now.day).difference(_first).inDays + 1;

  static DateTime dateOf(int day) => _first.add(Duration(days: day - 1));

  /// 돌아가며 나오는 판 (스테이지 번호). 한 바퀴를 다 돌기 전에는 겹치지 않는다.
  static const _boards = [1, 3, 5, 6, 8, 9, 10, 12, 14, 16, 17, 18, 19, 22, 26];

  factory DailyPuzzle.of(int day) {
    final d = day - 1;
    final cycle = d ~/ _boards.length;
    final order =
        seededShuffle(_boards, SeededRandom(mixSeed([0xDA117, cycle])));
    return DailyPuzzle._(
        day, order[d % _boards.length] - 1, mixSeed([0x40C40C, day]));
  }

  /// 실력으로만 겨루도록 해금과 상관없이 모든 돌이 나온다.
  RunState newRun() => RunState(
      rank: 18,
      pool: [...starterPool, ...unlockOrder],
      stageIndex: stageIndex,
      seed: seed,
      fair: true);
}
