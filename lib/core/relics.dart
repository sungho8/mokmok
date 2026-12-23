import 'lang.dart';

/// 유물 = 판 하나 안에서 쌓아 가는 증강 (TFT 증강체 같은 개념).
/// 판이 끝나면 사라지고 다음 판은 빈손으로 시작한다.
enum Relic {
  // 일반
  aesthete,
  edge,
  crossroad,
  diagonal,
  volume,
  wall,
  supply,
  foundation,
  horizontal,
  vertical,
  longBreath,
  opening,
  piggy,
  barricade,
  reinforce,
  collector,
  mirror,
  fiveFinger,
  lucky,
  longWelcome,
  firstStrike,
  prune,
  // 희귀
  fourMaster,
  purist,
  center,
  endless,
  ambush,
  luxury,
  amplifier,
  constellation,
  fortune,
  precision,
  absorbWard,
  golden,
  timeTravel,
  conquest,
}

/// 유물 등급. 등급 구성은 임시이며 나중에 다시 나눈다.
enum RelicGrade { common, rare }

extension RelicGradeLabel on RelicGrade {
  String get label => switch (this) {
        RelicGrade.common => L('일반', 'Common'),
        RelicGrade.rare => L('희귀', 'Rare'),
      };
}

class RelicDef {
  const RelicDef(this.relic, this.name, this.grade, this.tag, this.effect,
      {this.instant = false});
  final Relic relic;
  final String name;
  final RelicGrade grade;
  final String tag;
  final String effect;

  /// 고르는 즉시 한 번 발동하고 끝나는 유물.
  final bool instant;
}

const _c = RelicGrade.common;
const _r = RelicGrade.rare;

final List<RelicDef> _defs = [
  // ── 일반 ──
  RelicDef(Relic.aesthete, L('삼목의 미학', 'Art of Three'), _c, L('n목 특화', 'Rows'),
      L('모든 3목 +3', 'All 3-rows +3')),
  RelicDef(Relic.edge, L('가장자리 장인', 'Edge Artisan'), _c, L('보드', 'Board'),
      L('판 가장자리에 닿은 줄 +3', 'Rows touching the edge +3')),
  RelicDef(Relic.crossroad, L('교차로', 'Crossroads'), _c, L('보드', 'Board'),
      L('두 줄 이상에 속한 내 돌 1개당 +5', '+5 per stone in 2+ rows')),
  RelicDef(Relic.diagonal, L('사선의 달인', 'Diagonal Ace'), _c, L('보드', 'Board'),
      L('대각선 줄 +4', 'Diagonal rows +4')),
  RelicDef(Relic.volume, L('물량 공세', 'Mass Attack'), _c, L('줄', 'Row'),
      L('내 줄 1개당 +2', '+2 per row of yours')),
  RelicDef(Relic.wall, L('철벽', 'Iron Wall'), _c, L('라이벌', 'Rival'),
      L('라이벌 3목은 감점하지 않음', 'Rival 3-rows cost nothing')),
  RelicDef(Relic.supply, L('보급', 'Supplies'), _c, L('즉시', 'Instant'),
      L('리롤 3회 추가', '+3 rerolls'),
      instant: true),
  RelicDef(Relic.foundation, L('기초 공사', 'Foundation'), _c, L('줄', 'Row'),
      L('특수 돌이 하나도 없는 줄 ×2', 'Rows without special stones ×2')),
  RelicDef(Relic.horizontal, L('가로 본능', 'Horizontal'), _c, L('보드', 'Board'),
      L('가로 줄 +3', 'Horizontal rows +3')),
  RelicDef(Relic.vertical, L('세로 본능', 'Vertical'), _c, L('보드', 'Board'),
      L('세로 줄 +3', 'Vertical rows +3')),
  RelicDef(Relic.longBreath, L('긴 호흡', 'Long Breath'), _c, L('n목 특화', 'Rows'),
      L('4목 이상 줄 +4', 'Rows of 4 or more +4')),
  RelicDef(
      Relic.opening,
      L('첫 수의 힘', 'Opening Move'),
      _c,
      L('타이밍', 'Timing'),
      L('처음 5수 안에 둔 돌이 있는 줄 +4',
          'Rows with a stone from your first 5 moves +4')),
  RelicDef(Relic.piggy, L('저금통', 'Piggy Bank'), _c, L('상점', 'Shop'),
      L('정산 때 남은 리롤 1회당 +8', '+8 per reroll left at scoring')),
  RelicDef(Relic.barricade, L('바리케이드', 'Barricade'), _c, L('즉시', 'Instant'),
      L('라이벌이 노리는 빈칸 2곳을 바로 잠금', 'Locks 2 cells the rival wants'),
      instant: true),
  RelicDef(Relic.reinforce, L('원군', 'Reinforcements'), _c, L('즉시', 'Instant'),
      L('지금 상점을 2등급 이상 돌로 새로 채움', 'Refills the shop with Fine or better'),
      instant: true),
  RelicDef(Relic.collector, L('수집가', 'Collector'), _c, L('돌', 'Stone'),
      L('줄 안의 특수 돌 1개당 +2', '+2 per special stone in a row')),
  RelicDef(Relic.mirror, L('거울', 'Mirror'), _c, L('라이벌', 'Rival'),
      L('라이벌 줄 1개당 +4', '+4 per rival row')),
  RelicDef(Relic.fiveFinger, L('다섯 손가락', 'High Five'), _c, L('n목 특화', 'Rows'),
      L('모든 5목 +10', 'All 5-rows +10')),
  RelicDef(Relic.lucky, L('행운의 주머니', 'Lucky Pouch'), _c, L('상점', 'Shop'),
      L('상점에 3등급 이상 돌이 10%p 더 나옴', 'Rare or better stones appear 10% more')),
  RelicDef(Relic.longWelcome, L('장목 환영', 'Long Welcome'), _c,
      L('n목 특화', 'Rows'), L('6목 이상도 기본 10점', 'Rows of 6+ start at 10 points')),
  RelicDef(Relic.firstStrike, L('선제공격', 'First Strike'), _c, L('즉시', 'Instant'),
      L('가장 긴 라이벌 줄의 돌 1개를 내 돌로', 'Steals 1 stone from the longest rival row'),
      instant: true),
  RelicDef(Relic.prune, L('가지치기', 'Pruning'), _c, L('라이벌', 'Rival'),
      L('라이벌 4목 이상은 감점 절반', 'Rival rows of 4+ cost half')),
  // ── 희귀 ──
  RelicDef(Relic.fourMaster, L('사목 장인', 'Master of Four'), _r,
      L('n목 특화', 'Rows'), L('모든 4목 ×2', 'All 4-rows ×2')),
  RelicDef(Relic.purist, L('오목 순혈', 'Purist'), _r, L('n목 특화', 'Rows'),
      L('5목만 점수로 인정, 대신 모든 5목 ×3', 'Only 5-rows score, but they get ×3')),
  RelicDef(Relic.center, L('중앙 장악', 'Center Control'), _r, L('보드', 'Board'),
      L('판 한가운데 칸을 지나는 줄 ×2', 'Rows through the center ×2')),
  RelicDef(Relic.endless, L('끝없는 줄', 'Endless Row'), _r, L('n목 특화', 'Rows'),
      L('6목 이상은 기본 점수 ×3 (6목 = 18)', 'Rows of 6+ have ×3 base score')),
  RelicDef(
      Relic.ambush,
      L('기습', 'Ambush'),
      _r,
      L('즉시', 'Instant'),
      L('라이벌 돌 2개를 바로 제거 (긴 줄부터)',
          'Removes 2 rival stones, longest rows first'),
      instant: true),
  RelicDef(Relic.luxury, L('고급 상점', 'Fancy Shop'), _r, L('상점', 'Shop'),
      L('앞으로 상점에 2·3등급 돌이 더 자주 나옴', 'Fine and Rare stones appear more often')),
  RelicDef(Relic.amplifier, L('배율 증폭', 'Amplifier'), _r, L('돌', 'Stone'),
      L('배율돌 ×3, 왕관돌 ×4로 강해짐', 'Double becomes ×3, Crown ×4')),
  RelicDef(Relic.constellation, L('별자리', 'Constellation'), _r, L('보드', 'Board'),
      L('세 줄 이상에 걸친 내 돌 1개당 +10', '+10 per stone in 3+ rows')),
  RelicDef(Relic.fortune, L('행운의 여신', 'Lady Luck'), _r, L('돌', 'Stone'),
      L('동전돌은 늘 성공, 주사위돌은 최소 ×4', 'Coin always succeeds, Dice is at least ×4')),
  RelicDef(Relic.precision, L('정밀 타격', 'Precision'), _r, L('n목 특화', 'Rows'),
      L('정확히 5목인 줄 ×2', 'Exact 5-rows ×2')),
  RelicDef(Relic.absorbWard, L('흡수 결계', 'Absorb Ward'), _r, L('라이벌', 'Rival'),
      L('라이벌 3목은 감점 대신 내 점수로', 'Rival 3-rows count for you instead')),
  RelicDef(Relic.golden, L('황금 비율', 'Golden Ratio'), _r, L('줄', 'Row'),
      L('배율이 2개 이상 붙은 줄 ×2', 'Rows with 2+ multipliers ×2')),
  RelicDef(Relic.timeTravel, L('시간 여행', 'Time Travel'), _r, L('즉시', 'Instant'),
      L('라이벌의 최근 3수를 되돌림', 'Undoes the rival\'s last 3 moves'),
      instant: true),
  RelicDef(Relic.conquest, L('정복', 'Conquest'), _r, L('보드', 'Board'),
      L('판의 60% 이상이 내 돌이면 정산 +40', '+40 if 60% of the board is yours')),
];

final Map<Relic, RelicDef> relicDefs = {for (final d in _defs) d.relic: d};

/// 내 몇 번째 수를 마친 뒤 유물을 고르는지.
/// 5·15·25수는 일반, 10·20·30수는 희귀.
RelicGrade? relicGradeAfterTurn(int turn) {
  if (turn <= 0 || turn % 5 != 0) return null;
  return (turn ~/ 5).isOdd ? RelicGrade.common : RelicGrade.rare;
}

/// 다음 유물까지 남은 수 (지금 turn번째 수를 둘 차례일 때).
int turnsUntilRelic(int turn) => 5 - ((turn - 1) % 5);
