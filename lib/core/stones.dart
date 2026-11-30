/// 프로토타입에 들어간 돌 (기획서 50종 중 9종).
enum StoneKind { basic, twin, three, four, bomb, siege, sibling, mult, five }

/// 모양 = 발동하는 줄. multi = 여러 번 두기(겹친 원).
enum StoneShape { circle, triangle, square, pentagon, multi }

/// 오른쪽 위 배지 = 발동 조건.
enum StoneBadge { none, rival, sibling }

class StoneDef {
  const StoneDef({
    required this.kind,
    required this.name,
    required this.tier,
    required this.effect,
    this.shape = StoneShape.circle,
    this.label,
    this.badge = StoneBadge.none,
    this.bombIcon = false,
    this.placements = 1,
  });

  final StoneKind kind;
  final String name;
  final int tier;
  final String effect;
  final StoneShape shape;

  /// 가운데 표기 (+3, ×2 ...)
  final String? label;
  final StoneBadge badge;
  final bool bombIcon;

  /// 한 번 고르면 몇 개를 연속으로 두는지.
  final int placements;
}

const Map<StoneKind, StoneDef> stoneDefs = {
  StoneKind.basic: StoneDef(
      kind: StoneKind.basic, name: '기본돌', tier: 1, effect: '효과 없음'),
  StoneKind.twin: StoneDef(
      kind: StoneKind.twin,
      name: '쌍돌',
      tier: 1,
      effect: '기본돌 2개를 연속으로',
      shape: StoneShape.multi,
      placements: 2),
  StoneKind.three: StoneDef(
      kind: StoneKind.three,
      name: '삼목돌',
      tier: 1,
      effect: '포함된 3목 +3',
      shape: StoneShape.triangle,
      label: '+3'),
  StoneKind.four: StoneDef(
      kind: StoneKind.four,
      name: '사목돌',
      tier: 2,
      effect: '포함된 4목 +4',
      shape: StoneShape.square,
      label: '+4'),
  StoneKind.bomb: StoneDef(
      kind: StoneKind.bomb,
      name: '폭탄돌',
      tier: 2,
      effect: '놓을 때 인접한 라이벌 돌 1개 제거',
      bombIcon: true),
  StoneKind.siege: StoneDef(
      kind: StoneKind.siege,
      name: '포위돌',
      tier: 2,
      effect: '주변 라이벌 돌 1개당 배율 +1',
      label: '×n',
      badge: StoneBadge.rival),
  StoneKind.sibling: StoneDef(
      kind: StoneKind.sibling,
      name: '형제돌',
      tier: 2,
      effect: '같은 줄의 형제돌 1개당 ×2',
      label: '×2',
      badge: StoneBadge.sibling),
  StoneKind.mult: StoneDef(
      kind: StoneKind.mult,
      name: '배율돌',
      tier: 3,
      effect: '포함된 모든 줄 ×2',
      label: '×2'),
  StoneKind.five: StoneDef(
      kind: StoneKind.five,
      name: '오목돌',
      tier: 3,
      effect: '포함된 5목 ×3',
      shape: StoneShape.pentagon,
      label: '×3'),
};

/// 처음부터 상점에 나오는 돌.
const List<StoneKind> starterPool = [
  StoneKind.basic,
  StoneKind.twin,
  StoneKind.three,
  StoneKind.four,
  StoneKind.bomb,
  StoneKind.mult,
];

/// 런을 끝낼 때마다 하나씩 해금되는 돌 (순서대로).
const List<StoneKind> unlockOrder = [
  StoneKind.siege,
  StoneKind.five,
  StoneKind.sibling,
];
