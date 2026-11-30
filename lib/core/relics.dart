/// 프로토타입 유물 5종.
enum Relic { aesthete, fourMaster, purist, edge, crossroad }

class RelicDef {
  const RelicDef(this.relic, this.name, this.tag, this.effect);
  final Relic relic;
  final String name;
  final String tag;
  final String effect;
}

const Map<Relic, RelicDef> relicDefs = {
  Relic.aesthete: RelicDef(Relic.aesthete, '삼목의 미학', 'n목 특화', '모든 3목 +3'),
  Relic.fourMaster: RelicDef(Relic.fourMaster, '사목 장인', 'n목 특화', '모든 4목 ×2'),
  Relic.purist:
      RelicDef(Relic.purist, '오목 순혈', 'n목 특화', '5목만 점수로 인정, 대신 모든 5목 ×3'),
  Relic.edge: RelicDef(Relic.edge, '가장자리 장인', '보드', '판 가장자리에 닿은 줄 +3'),
  Relic.crossroad:
      RelicDef(Relic.crossroad, '교차로', '보드', '두 줄 이상에 속한 내 돌 1개당 +5'),
};
