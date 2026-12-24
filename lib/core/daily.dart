import 'relics.dart';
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

  /// 16회차부터는 새 지역의 판도 섞인다.
  static const _moreBoards = [..._boards, 31, 33, 34, 36, 37, 41, 43, 46];
  static const _moreFrom = 16;

  /// 이 회차부터 2026-12-24에 추가한 돌·유물이 나온다.
  /// 이미 나간 회차의 내용은 바꾸지 않는다 (사람마다 다른 판이 되므로).
  static const _contentFrom = 3;

  factory DailyPuzzle.of(int day) {
    final more = day >= _moreFrom;
    final boards = more ? _moreBoards : _boards;
    final d = more ? day - _moreFrom : day - 1;
    final cycle = d ~/ boards.length;
    final order = seededShuffle(
        boards, SeededRandom(mixSeed([more ? 0xDA118 : 0xDA117, cycle])));
    return DailyPuzzle._(
        day, order[d % boards.length] - 1, mixSeed([0x40C40C, day]));
  }

  /// 실력으로만 겨루도록 해금과 상관없이 모든 돌이 나온다.
  RunState newRun() => RunState(
      rank: 18,
      pool: [
        ...starterPool,
        ...day < _contentFrom ? unlockOrder.take(firstUnlocks) : unlockOrder
      ],
      relicPool: day < _contentFrom
          ? Relic.values.take(firstRelics).toList()
          : Relic.values,
      stageIndex: stageIndex,
      seed: seed,
      fair: true);
}
