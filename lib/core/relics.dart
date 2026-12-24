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

  // 2026-12-24 추가 (뒤에만 덧붙인다: 순서가 오늘의 판에 쓰인다)
  corners,
  evenRows,
  basics,
  bigFamily,
  bounty,
  pairs,
  diversity,
  compass,
  gilded,
  encore,
  finale,
  alchemy,
  truce,
  allIn,
}

/// 처음 나온 유물 수. 1~2회차 오늘의 판은 이 유물들만 쓴다.
const int firstRelics = 36;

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
      L('3목 +3', '3-rows +3')),
  RelicDef(Relic.edge, L('가장자리 장인', 'Edge Artisan'), _c, L('보드', 'Board'),
      L('가장자리에 닿은 줄 +3', 'Rows touching the edge +3')),
  RelicDef(Relic.crossroad, L('교차로', 'Crossroads'), _c, L('보드', 'Board'),
      L('두 줄에 걸친 돌마다 +6', '+6 per stone in 2+ rows')),
  RelicDef(Relic.diagonal, L('사선의 달인', 'Diagonal Ace'), _c, L('보드', 'Board'),
      L('대각선 줄 +4', 'Diagonal rows +4')),
  RelicDef(Relic.volume, L('물량 공세', 'Mass Attack'), _c, L('줄', 'Row'),
      L('내 줄마다 +5', '+5 per row of yours')),
  RelicDef(Relic.wall, L('철벽', 'Iron Wall'), _c, L('라이벌', 'Rival'),
      L('라이벌 줄 감점 없음', 'Rival rows cost nothing')),
  RelicDef(Relic.supply, L('보급', 'Supplies'), _c, L('즉시', 'Instant'),
      L('리롤 +4', '+4 rerolls'),
      instant: true),
  RelicDef(Relic.foundation, L('기초 공사', 'Foundation'), _c, L('줄', 'Row'),
      L('특수 돌 1개 이하인 줄 ×3', 'Rows with 1 or no specials ×3')),
  RelicDef(Relic.horizontal, L('가로 본능', 'Horizontal'), _c, L('보드', 'Board'),
      L('가로 줄 +4', 'Horizontal rows +4')),
  RelicDef(Relic.vertical, L('세로 본능', 'Vertical'), _c, L('보드', 'Board'),
      L('세로 줄 +4', 'Vertical rows +4')),
  RelicDef(Relic.longBreath, L('긴 호흡', 'Long Breath'), _c, L('n목 특화', 'Rows'),
      L('4목 이상 +4', 'Rows of 4+ get +4')),
  RelicDef(Relic.opening, L('첫 수의 힘', 'Opening Move'), _c, L('타이밍', 'Timing'),
      L('첫 5수가 든 줄 +4', 'Rows with your first 5 moves +4')),
  RelicDef(Relic.piggy, L('저금통', 'Piggy Bank'), _c, L('상점', 'Shop'),
      L('남은 리롤마다 +15', '+15 per reroll left')),
  RelicDef(Relic.barricade, L('바리케이드', 'Barricade'), _c, L('즉시', 'Instant'),
      L('빈칸 3곳을 내 전용으로', 'Reserves 3 cells for you'),
      instant: true),
  RelicDef(Relic.reinforce, L('원군', 'Reinforcements'), _c, L('즉시', 'Instant'),
      L('상점을 희귀 돌로. 리롤 +2', 'Shop becomes Rares. +2 rerolls'),
      instant: true),
  RelicDef(Relic.collector, L('수집가', 'Collector'), _r, L('돌', 'Stone'),
      L('줄의 특수 돌마다 +2', '+2 per special in a row')),
  RelicDef(Relic.mirror, L('거울', 'Mirror'), _c, L('라이벌', 'Rival'),
      L('라이벌 줄마다 +4', '+4 per rival row')),
  RelicDef(Relic.fiveFinger, L('다섯 손가락', 'High Five'), _c, L('n목 특화', 'Rows'),
      L('5목 +10', '5-rows +10')),
  RelicDef(Relic.lucky, L('행운의 주머니', 'Lucky Pouch'), _c, L('상점', 'Shop'),
      L('희귀·전설 돌 +10%p', 'Rare and Legendary +10%')),
  RelicDef(Relic.longWelcome, L('장목 환영', 'Long Welcome'), _c,
      L('n목 특화', 'Rows'), L('6목 이상 +12', 'Rows of 6+ get +12')),
  RelicDef(Relic.firstStrike, L('선제공격', 'First Strike'), _r, L('즉시', 'Instant'),
      L('라이벌 돌 2개를 내 돌로', 'Turns 2 rival stones into yours'),
      instant: true),
  RelicDef(Relic.prune, L('가지치기', 'Pruning'), _c, L('라이벌', 'Rival'),
      L('라이벌 4목 이상마다 +10', '+10 per rival row of 4+')),
  // ── 희귀 ──
  RelicDef(Relic.fourMaster, L('사목 장인', 'Master of Four'), _r,
      L('n목 특화', 'Rows'), L('4목 ×3', '4-rows ×3')),
  RelicDef(Relic.purist, L('오목 순혈', 'Purist'), _r, L('n목 특화', 'Rows'),
      L('5목 ×6. 3목은 0점', '5-rows ×6. 3-rows score 0')),
  RelicDef(Relic.center, L('중앙 장악', 'Center Control'), _r, L('보드', 'Board'),
      L('판 가운데를 지나는 줄 ×2', 'Rows through the center ×2')),
  RelicDef(Relic.endless, L('끝없는 줄', 'Endless Row'), _r, L('n목 특화', 'Rows'),
      L('6목 이상 기본 점수 ×5', 'Rows of 6+ have ×5 base')),
  RelicDef(Relic.ambush, L('기습', 'Ambush'), _r, L('즉시', 'Instant'),
      L('라이벌 돌 3개 제거', 'Removes 3 rival stones'),
      instant: true),
  RelicDef(Relic.luxury, L('고급 상점', 'Fancy Shop'), _r, L('상점', 'Shop'),
      L('일반 돌이 안 나옴', 'No more Common stones')),
  RelicDef(Relic.amplifier, L('배율 증폭', 'Amplifier'), _r, L('돌', 'Stone'),
      L('돌 배율 모두 +1', 'All stone multipliers +1')),
  RelicDef(Relic.constellation, L('별자리', 'Constellation'), _r, L('보드', 'Board'),
      L('세 줄에 걸친 돌마다 +50', '+50 per stone in 3+ rows')),
  RelicDef(Relic.fortune, L('행운의 여신', 'Lady Luck'), _r, L('돌', 'Stone'),
      L('상점을 주사위·동전으로. 늘 최고', 'Shop becomes Dice and Coins. Always max')),
  RelicDef(Relic.precision, L('정밀 타격', 'Precision'), _r, L('n목 특화', 'Rows'),
      L('5목 ×3', '5-rows ×3')),
  RelicDef(Relic.absorbWard, L('흡수 결계', 'Absorb Ward'), _r, L('라이벌', 'Rival'),
      L('라이벌 줄 점수의 2배를 얻음', 'Gain 2× the rival rows\' score')),
  RelicDef(Relic.golden, L('황금 비율', 'Golden Ratio'), _r, L('줄', 'Row'),
      L('배율 2개 이상인 줄 ×2', 'Rows with 2+ multipliers ×2')),
  RelicDef(Relic.timeTravel, L('시간 여행', 'Time Travel'), _r, L('즉시', 'Instant'),
      L('라이벌의 최근 3수 취소', 'Undoes the rival\'s last 3 moves'),
      instant: true),
  RelicDef(Relic.conquest, L('정복', 'Conquest'), _c, L('보드', 'Board'),
      L('내 돌마다 +3', '+3 per stone of yours')),
  // ── 2026-12-24 추가 ──
  RelicDef(Relic.corners, L('네 귀퉁이', 'Four Corners'), _c, L('보드', 'Board'),
      L('구석의 내 돌마다 +20', '+20 per corner stone')),
  RelicDef(Relic.evenRows, L('짝수의 법칙', 'Even Rule'), _c, L('n목 특화', 'Rows'),
      L('4목·6목 +5', 'Rows of 4 or 6 get +5')),
  RelicDef(Relic.basics, L('기본기', 'Fundamentals'), _c, L('돌', 'Stone'),
      L('줄의 기본돌마다 +4', '+4 per Basic in a row')),
  RelicDef(Relic.bigFamily, L('대가족', 'Big Family'), _c, L('줄', 'Row'),
      L('내 줄 8개 이상이면 +60', '+60 with 8+ rows')),
  RelicDef(Relic.bounty, L('현상금', 'Bounty'), _c, L('라이벌', 'Rival'),
      L('잡은 라이벌 돌마다 +10', '+10 per rival stone taken')),
  RelicDef(Relic.pairs, L('짝 맞추기', 'Matching Pairs'), _c, L('돌', 'Stone'),
      L('같은 특수 돌 2개마다 +15', '+15 per matching pair')),
  RelicDef(Relic.diversity, L('팔방미인', 'All-Rounder'), _c, L('돌', 'Stone'),
      L('특수 돌 종류마다 +3', '+3 per kind of special')),
  RelicDef(Relic.compass, L('나침반', 'Compass'), _c, L('보드', 'Board'),
      L('네 방향 줄이 다 있으면 +60', '+60 with rows in all 4 directions')),
  RelicDef(Relic.gilded, L('황금 손길', 'Gilded Touch'), _c, L('즉시', 'Instant'),
      L('빈칸 2곳을 황금 칸(×2)으로', 'Turns 2 cells to gold (×2)'),
      instant: true),
  RelicDef(Relic.encore, L('앙코르', 'Encore'), _r, L('줄', 'Row'),
      L('가장 큰 줄을 한 번 더', 'Your best row scores twice')),
  RelicDef(Relic.finale, L('피날레', 'Finale'), _r, L('타이밍', 'Timing'),
      L('마지막 5수가 든 줄 ×2', 'Rows with your last 5 moves ×2')),
  RelicDef(Relic.alchemy, L('연금술', 'Alchemy'), _r, L('즉시', 'Instant'),
      L('빈칸 5곳을 황금 칸(×2)으로', 'Turns 5 cells to gold (×2)'),
      instant: true),
  RelicDef(Relic.truce, L('휴전', 'Truce'), _r, L('즉시', 'Instant'),
      L('라이벌이 4수 쉼', 'Rival skips 4 moves'),
      instant: true),
  RelicDef(Relic.allIn, L('올인', 'All In'), _r, L('즉시', 'Instant'),
      L('상점을 전설 돌로. 리롤 0', 'Shop becomes Legendaries. No rerolls'),
      instant: true),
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
