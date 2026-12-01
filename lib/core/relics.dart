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
        RelicGrade.common => '일반',
        RelicGrade.rare => '희귀',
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

const List<RelicDef> _defs = [
  // ── 일반 ──
  RelicDef(Relic.aesthete, '삼목의 미학', _c, 'n목 특화', '모든 3목 +3'),
  RelicDef(Relic.edge, '가장자리 장인', _c, '보드', '판 가장자리에 닿은 줄 +3'),
  RelicDef(Relic.crossroad, '교차로', _c, '보드', '두 줄 이상에 속한 내 돌 1개당 +5'),
  RelicDef(Relic.diagonal, '사선의 달인', _c, '보드', '대각선 줄 +4'),
  RelicDef(Relic.volume, '물량 공세', _c, '줄', '내 줄 1개당 +2'),
  RelicDef(Relic.wall, '철벽', _c, '라이벌', '라이벌 3목은 감점하지 않음'),
  RelicDef(Relic.supply, '보급', _c, '즉시', '리롤 3회 추가', instant: true),
  RelicDef(Relic.foundation, '기초 공사', _c, '줄', '특수 돌이 하나도 없는 줄 ×2'),
  RelicDef(Relic.horizontal, '가로 본능', _c, '보드', '가로 줄 +3'),
  RelicDef(Relic.vertical, '세로 본능', _c, '보드', '세로 줄 +3'),
  RelicDef(Relic.longBreath, '긴 호흡', _c, 'n목 특화', '4목 이상 줄 +4'),
  RelicDef(Relic.opening, '첫 수의 힘', _c, '타이밍', '처음 5수 안에 둔 돌이 있는 줄 +4'),
  RelicDef(Relic.piggy, '저금통', _c, '상점', '정산 때 남은 리롤 1회당 +8'),
  RelicDef(Relic.barricade, '바리케이드', _c, '즉시', '라이벌이 노리는 빈칸 2곳을 바로 잠금',
      instant: true),
  RelicDef(Relic.reinforce, '원군', _c, '즉시', '지금 상점을 2등급 이상 돌로 새로 채움',
      instant: true),
  RelicDef(Relic.collector, '수집가', _c, '돌', '줄 안의 특수 돌 1개당 +2'),
  RelicDef(Relic.mirror, '거울', _c, '라이벌', '라이벌 줄 1개당 +4'),
  RelicDef(Relic.fiveFinger, '다섯 손가락', _c, 'n목 특화', '모든 5목 +10'),
  RelicDef(Relic.lucky, '행운의 주머니', _c, '상점', '상점에 3등급 이상 돌이 10%p 더 나옴'),
  RelicDef(Relic.longWelcome, '장목 환영', _c, 'n목 특화', '6목 이상도 기본 10점'),
  RelicDef(Relic.firstStrike, '선제공격', _c, '즉시', '가장 긴 라이벌 줄의 돌 1개를 내 돌로',
      instant: true),
  RelicDef(Relic.prune, '가지치기', _c, '라이벌', '라이벌 4목 이상은 감점 절반'),
  // ── 희귀 ──
  RelicDef(Relic.fourMaster, '사목 장인', _r, 'n목 특화', '모든 4목 ×2'),
  RelicDef(Relic.purist, '오목 순혈', _r, 'n목 특화', '5목만 점수로 인정, 대신 모든 5목 ×3'),
  RelicDef(Relic.center, '중앙 장악', _r, '보드', '판 한가운데 칸을 지나는 줄 ×2'),
  RelicDef(Relic.endless, '끝없는 줄', _r, 'n목 특화', '6목 이상은 기본 점수 ×3 (6목 = 18)'),
  RelicDef(Relic.ambush, '기습', _r, '즉시', '라이벌 돌 2개를 바로 제거 (긴 줄부터)',
      instant: true),
  RelicDef(Relic.luxury, '고급 상점', _r, '상점', '앞으로 상점에 2·3등급 돌이 더 자주 나옴'),
  RelicDef(Relic.amplifier, '배율 증폭', _r, '돌', '배율돌 ×3, 왕관돌 ×4로 강해짐'),
  RelicDef(Relic.constellation, '별자리', _r, '보드', '세 줄 이상에 걸친 내 돌 1개당 +10'),
  RelicDef(Relic.fortune, '행운의 여신', _r, '돌', '동전돌은 늘 성공, 주사위돌은 최소 ×4'),
  RelicDef(Relic.precision, '정밀 타격', _r, 'n목 특화', '정확히 5목인 줄 ×2'),
  RelicDef(Relic.absorbWard, '흡수 결계', _r, '라이벌', '라이벌 3목은 감점 대신 내 점수로'),
  RelicDef(Relic.golden, '황금 비율', _r, '줄', '배율이 2개 이상 붙은 줄 ×2'),
  RelicDef(Relic.timeTravel, '시간 여행', _r, '즉시', '라이벌의 최근 3수를 되돌림',
      instant: true),
  RelicDef(Relic.conquest, '정복', _r, '보드', '판의 60% 이상이 내 돌이면 정산 +40'),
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
