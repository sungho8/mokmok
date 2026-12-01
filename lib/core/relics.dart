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
  // 희귀
  fourMaster,
  purist,
  center,
  endless,
  ambush,
  luxury,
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

const Map<Relic, RelicDef> relicDefs = {
  Relic.aesthete: RelicDef(
      Relic.aesthete, '삼목의 미학', RelicGrade.common, 'n목 특화', '모든 3목 +3'),
  Relic.edge: RelicDef(
      Relic.edge, '가장자리 장인', RelicGrade.common, '보드', '판 가장자리에 닿은 줄 +3'),
  Relic.crossroad: RelicDef(
      Relic.crossroad, '교차로', RelicGrade.common, '보드', '두 줄 이상에 속한 내 돌 1개당 +5'),
  Relic.diagonal:
      RelicDef(Relic.diagonal, '사선의 달인', RelicGrade.common, '보드', '대각선 줄 +4'),
  Relic.volume:
      RelicDef(Relic.volume, '물량 공세', RelicGrade.common, '줄', '내 줄 1개당 +2'),
  Relic.wall:
      RelicDef(Relic.wall, '철벽', RelicGrade.common, '라이벌', '라이벌 3목은 감점하지 않음'),
  Relic.supply: RelicDef(
      Relic.supply, '보급', RelicGrade.common, '즉시', '리롤 3회 추가',
      instant: true),
  Relic.fourMaster:
      RelicDef(Relic.fourMaster, '사목 장인', RelicGrade.rare, 'n목 특화', '모든 4목 ×2'),
  Relic.purist: RelicDef(Relic.purist, '오목 순혈', RelicGrade.rare, 'n목 특화',
      '5목만 점수로 인정, 대신 모든 5목 ×3'),
  Relic.center: RelicDef(
      Relic.center, '중앙 장악', RelicGrade.rare, '보드', '판 한가운데 칸을 지나는 줄 ×2'),
  Relic.endless: RelicDef(Relic.endless, '끝없는 줄', RelicGrade.rare, 'n목 특화',
      '6목 이상은 기본 점수 ×3 (6목 = 18)'),
  Relic.ambush: RelicDef(
      Relic.ambush, '기습', RelicGrade.rare, '즉시', '라이벌 돌 2개를 바로 제거 (긴 줄부터)',
      instant: true),
  Relic.luxury: RelicDef(
      Relic.luxury, '고급 상점', RelicGrade.rare, '상점', '앞으로 상점에 2·3등급 돌이 더 자주 나옴'),
};

/// 내 몇 번째 수를 마친 뒤 유물을 고르는지.
/// 5·15·25수는 일반, 10·20·30수는 희귀.
RelicGrade? relicGradeAfterTurn(int turn) {
  if (turn <= 0 || turn % 5 != 0) return null;
  return (turn ~/ 5).isOdd ? RelicGrade.common : RelicGrade.rare;
}

/// 다음 유물까지 남은 수 (지금 turn번째 수를 둘 차례일 때).
int turnsUntilRelic(int turn) => 5 - ((turn - 1) % 5);
