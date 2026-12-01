/// 돌 50종 (기본돌 + 특수돌 49종). 기획서 7장 기준.
/// 효과 계산은 scoring.dart (줄·보너스), 놓을 때 효과는 run.dart.
enum StoneKind {
  // 7-1 배치·즉시 효과
  basic,
  twin,
  triple,
  barrier,
  bomb,
  bridge,
  ghost,
  flip,
  // 7-2 줄 길이·기본 배율
  three,
  four,
  mult,
  five,
  crown,
  resonance,
  // 7-3 주변 조건
  wallClimb,
  cluster,
  centerStone,
  siege,
  lonely,
  corner,
  balance,
  packed,
  enemyCamp,
  island,
  // 7-4 줄 형태 조건
  endStone,
  heart,
  crossStone,
  single,
  sibling,
  wallEnd,
  captive,
  rainbow,
  star,
  perfect,
  // 7-5 타이밍 조건
  vanguard,
  counter,
  snowball,
  patience,
  comeback,
  lastCar,
  // 7-6 라이벌 견제
  decoy,
  shield,
  absorb,
  thief,
  curse,
  // 7-7 도박·위험
  coin,
  dice,
  greed,
  timeBomb,
  glass,
}

/// 모양 = 발동하는 줄. multi/multi3 = 여러 번 두기(겹친 원).
enum StoneShape { circle, triangle, square, pentagon, multi, multi3 }

/// 오른쪽 위 배지 = 발동 조건. 그림은 UI(stone_view)가 정한다.
enum StoneBadge {
  none,
  rival,
  sibling,
  wall,
  mine,
  center,
  corner,
  noRival,
  balance,
  full,
  many,
  lines,
  end,
  middle,
  cross,
  one,
  rainbow,
  star,
  sparkle,
  early,
  block,
  snow,
  lock,
  behind,
  last,
  chance,
  crack,
}

/// 가운데 행동 아이콘 (숫자 대신). 그림은 UI가 정한다.
enum StoneGlyph {
  none,
  bomb,
  wall,
  bridge,
  mask,
  flip,
  shield,
  magnet,
  thief,
  skull,
  dice,
  timer,
}

class StoneDef {
  const StoneDef({
    required this.kind,
    required this.name,
    required this.tier,
    required this.effect,
    this.shape = StoneShape.circle,
    this.label,
    this.badge = StoneBadge.none,
    this.glyph = StoneGlyph.none,
    this.dashed = false,
    this.placements = 1,
  });

  final StoneKind kind;
  final String name;

  /// 등급 1~4.
  final int tier;
  final String effect;
  final StoneShape shape;

  /// 가운데 표기 (+3, ×2 ...)
  final String? label;
  final StoneBadge badge;
  final StoneGlyph glyph;

  /// 점선 테두리 = 빈칸이 아닌 곳(라이벌 돌·잠긴 칸)에도 놓을 수 있음.
  final bool dashed;

  /// 한 번 고르면 몇 개를 연속으로 두는지.
  final int placements;

  bool get special => kind != StoneKind.basic;
}

const _defs = <StoneDef>[
  // ── 7-1 배치·즉시 효과 ──
  StoneDef(kind: StoneKind.basic, name: '기본돌', tier: 1, effect: '효과 없음'),
  StoneDef(
      kind: StoneKind.twin,
      name: '쌍돌',
      tier: 1,
      effect: '기본돌 2개를 연속으로',
      shape: StoneShape.multi,
      placements: 2),
  StoneDef(
      kind: StoneKind.triple,
      name: '삼연돌',
      tier: 3,
      effect: '기본돌 3개를 연속으로',
      shape: StoneShape.multi3,
      placements: 3),
  StoneDef(
      kind: StoneKind.barrier,
      name: '장벽돌',
      tier: 1,
      effect: '놓을 때 라이벌이 노리는 옆 빈칸 1곳을 잠금',
      glyph: StoneGlyph.wall),
  StoneDef(
      kind: StoneKind.bomb,
      name: '폭탄돌',
      tier: 2,
      effect: '놓을 때 인접한 라이벌 돌 1개 제거',
      glyph: StoneGlyph.bomb),
  StoneDef(
      kind: StoneKind.bridge,
      name: '다리돌',
      tier: 2,
      effect: '잠긴 칸 위에도 놓을 수 있음',
      glyph: StoneGlyph.bridge,
      dashed: true),
  StoneDef(
      kind: StoneKind.ghost,
      name: '유령돌',
      tier: 3,
      effect: '라이벌 돌 위에 놓아 그 칸을 빼앗음',
      glyph: StoneGlyph.mask,
      dashed: true),
  StoneDef(
      kind: StoneKind.flip,
      name: '뒤집기돌',
      tier: 4,
      effect: '놓을 때 인접한 라이벌 돌을 모두 내 돌로',
      glyph: StoneGlyph.flip),
  // ── 7-2 줄 길이·기본 배율 ──
  StoneDef(
      kind: StoneKind.three,
      name: '삼목돌',
      tier: 1,
      effect: '포함된 3목 +3',
      shape: StoneShape.triangle,
      label: '+3'),
  StoneDef(
      kind: StoneKind.four,
      name: '사목돌',
      tier: 2,
      effect: '포함된 4목 +4',
      shape: StoneShape.square,
      label: '+4'),
  StoneDef(
      kind: StoneKind.mult,
      name: '배율돌',
      tier: 3,
      effect: '포함된 모든 줄 ×2',
      label: '×2'),
  StoneDef(
      kind: StoneKind.five,
      name: '오목돌',
      tier: 3,
      effect: '포함된 5목 ×3',
      shape: StoneShape.pentagon,
      label: '×3'),
  StoneDef(
      kind: StoneKind.crown,
      name: '왕관돌',
      tier: 4,
      effect: '포함된 모든 줄 ×3',
      label: '×3',
      badge: StoneBadge.star),
  StoneDef(
      kind: StoneKind.resonance,
      name: '공명돌',
      tier: 4,
      effect: '걸친 줄 수만큼 ×n (2줄 ×2, 4줄 ×4)',
      label: '×n',
      badge: StoneBadge.lines),
  // ── 7-3 주변 조건 ──
  StoneDef(
      kind: StoneKind.wallClimb,
      name: '벽타기돌',
      tier: 1,
      effect: '주변 벽 1개당 +2',
      label: '+2',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.cluster,
      name: '군집돌',
      tier: 1,
      effect: '주변 내 돌 1개당 +1',
      label: '+1',
      badge: StoneBadge.mine),
  StoneDef(
      kind: StoneKind.centerStone,
      name: '중심돌',
      tier: 1,
      effect: '판 한가운데 칸에 있으면 ×3',
      label: '×3',
      badge: StoneBadge.center),
  StoneDef(
      kind: StoneKind.siege,
      name: '포위돌',
      tier: 2,
      effect: '주변 라이벌 돌 1개당 배율 +1',
      label: '×n',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.lonely,
      name: '고독돌',
      tier: 2,
      effect: '주변에 라이벌 돌이 없으면 ×3',
      label: '×3',
      badge: StoneBadge.noRival),
  StoneDef(
      kind: StoneKind.corner,
      name: '구석돌',
      tier: 2,
      effect: '두 면이 벽인 구석 칸이면 ×4',
      label: '×4',
      badge: StoneBadge.corner),
  StoneDef(
      kind: StoneKind.balance,
      name: '경계돌',
      tier: 2,
      effect: '주변 내 돌과 라이벌 돌 수가 같으면 ×3',
      label: '×3',
      badge: StoneBadge.balance),
  StoneDef(
      kind: StoneKind.packed,
      name: '만석돌',
      tier: 3,
      effect: '주변 8칸이 모두 돌이면 ×4',
      label: '×4',
      badge: StoneBadge.full),
  StoneDef(
      kind: StoneKind.enemyCamp,
      name: '적진돌',
      tier: 4,
      effect: '주변 라이벌 돌이 5개 이상이면 ×6',
      label: '×6',
      badge: StoneBadge.many),
  StoneDef(
      kind: StoneKind.island,
      name: '무인도돌',
      tier: 4,
      effect: '주변이 전부 벽·라이벌 돌이면 정산 +25',
      label: '+25',
      badge: StoneBadge.wall),
  // ── 7-4 줄 형태 조건 ──
  StoneDef(
      kind: StoneKind.endStone,
      name: '끝돌',
      tier: 1,
      effect: '줄의 끝에 있으면 ×2',
      label: '×2',
      badge: StoneBadge.end),
  StoneDef(
      kind: StoneKind.heart,
      name: '심장돌',
      tier: 2,
      effect: '3목·5목의 정가운데에 있으면 ×3',
      label: '×3',
      badge: StoneBadge.middle),
  StoneDef(
      kind: StoneKind.crossStone,
      name: '십자돌',
      tier: 2,
      effect: '가로·세로 줄에 동시에 속하면 두 줄 모두 ×2',
      label: '×2',
      badge: StoneBadge.cross),
  StoneDef(
      kind: StoneKind.single,
      name: '외줄돌',
      tier: 2,
      effect: '딱 한 줄에만 속하면 ×4',
      label: '×4',
      badge: StoneBadge.one),
  StoneDef(
      kind: StoneKind.sibling,
      name: '형제돌',
      tier: 2,
      effect: '같은 줄의 형제돌 1개당 ×2',
      label: '×2',
      badge: StoneBadge.sibling),
  StoneDef(
      kind: StoneKind.wallEnd,
      name: '벽끝돌',
      tier: 3,
      effect: '줄의 양 끝이 모두 벽이면 ×4',
      label: '×4',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.captive,
      name: '포로돌',
      tier: 3,
      effect: '줄의 양 끝이 모두 라이벌 돌이면 ×4',
      label: '×4',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.rainbow,
      name: '무지개돌',
      tier: 3,
      effect: '같은 줄 특수 돌 종류 1개당 +3',
      label: '+3',
      badge: StoneBadge.rainbow),
  StoneDef(
      kind: StoneKind.star,
      name: '별돌',
      tier: 4,
      effect: '4방향 모두 줄에 속하면 모든 줄 ×5',
      label: '×5',
      badge: StoneBadge.star),
  StoneDef(
      kind: StoneKind.perfect,
      name: '완벽오목돌',
      tier: 4,
      effect: '정확히 5목이고 줄의 돌이 전부 특수 돌이면 ×10',
      shape: StoneShape.pentagon,
      label: '×10',
      badge: StoneBadge.sparkle),
  // ── 7-5 타이밍 조건 ──
  StoneDef(
      kind: StoneKind.vanguard,
      name: '선봉돌',
      tier: 1,
      effect: '첫 3턴 안에 두면 ×2',
      label: '×2',
      badge: StoneBadge.early),
  StoneDef(
      kind: StoneKind.counter,
      name: '반격돌',
      tier: 2,
      effect: '라이벌 4목의 끝을 막으며 두면 정산 +10',
      label: '+10',
      badge: StoneBadge.block),
  StoneDef(
      kind: StoneKind.snowball,
      name: '눈덩이돌',
      tier: 2,
      effect: '이번 판 n번째 눈덩이돌이면 +n',
      label: '+n',
      badge: StoneBadge.snow),
  StoneDef(
      kind: StoneKind.patience,
      name: '인내돌',
      tier: 3,
      effect: '상점을 잠근 채 3턴 이상 기다렸다 두면 ×3',
      label: '×3',
      badge: StoneBadge.lock),
  StoneDef(
      kind: StoneKind.comeback,
      name: '역전돌',
      tier: 3,
      effect: '정산 점수가 목표보다 낮으면 포함 줄 ×4',
      label: '×4',
      badge: StoneBadge.behind),
  StoneDef(
      kind: StoneKind.lastCar,
      name: '막차돌',
      tier: 4,
      effect: '판의 마지막 빈칸에 두면 ×5',
      label: '×5',
      badge: StoneBadge.last),
  // ── 7-6 라이벌 견제 ──
  StoneDef(
      kind: StoneKind.decoy,
      name: '미끼돌',
      tier: 1,
      effect: '라이벌이 주변에 두고 싶어함. 주변 라이벌 1개당 +2',
      label: '+2',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.shield,
      name: '방패돌',
      tier: 2,
      effect: '이 돌이 끝을 막은 라이벌 줄은 감점 없음',
      glyph: StoneGlyph.shield),
  StoneDef(
      kind: StoneKind.absorb,
      name: '흡수돌',
      tier: 2,
      effect: '놓을 때 인접한 라이벌 돌 1개를 내 돌로',
      glyph: StoneGlyph.magnet),
  StoneDef(
      kind: StoneKind.thief,
      name: '도둑돌',
      tier: 3,
      effect: '이 돌이 끝을 막은 라이벌 줄 점수만큼 정산 +',
      glyph: StoneGlyph.thief),
  StoneDef(
      kind: StoneKind.curse,
      name: '저주돌',
      tier: 3,
      effect: '인접한 라이벌 돌이 속한 라이벌 줄은 0점',
      glyph: StoneGlyph.skull),
  // ── 7-7 도박·위험 ──
  StoneDef(
      kind: StoneKind.coin,
      name: '동전돌',
      tier: 1,
      effect: '정산 때 50% 확률로 ×4, 아니면 그 줄 0점',
      label: '×4',
      badge: StoneBadge.chance),
  StoneDef(
      kind: StoneKind.dice,
      name: '주사위돌',
      tier: 2,
      effect: '정산 때 포함 줄 ×1~×6 무작위',
      glyph: StoneGlyph.dice),
  StoneDef(
      kind: StoneKind.greed,
      name: '탐욕돌',
      tier: 3,
      effect: '포함 줄 ×3. 어느 줄에도 없으면 정산 −15',
      label: '×3',
      badge: StoneBadge.chance),
  StoneDef(
      kind: StoneKind.timeBomb,
      name: '시한폭탄돌',
      tier: 3,
      effect: '4턴 뒤 폭발해 주변 8칸의 돌을 모두 제거 (내 돌 포함)',
      glyph: StoneGlyph.timer),
  StoneDef(
      kind: StoneKind.glass,
      name: '유리돌',
      tier: 4,
      effect: '포함 줄 ×5. 라이벌 돌과 맞닿으면 깨져서 효과 없음',
      label: '×5',
      badge: StoneBadge.crack),
];

final Map<StoneKind, StoneDef> stoneDefs = {for (final d in _defs) d.kind: d};

/// 처음부터 상점에 나오는 돌.
const List<StoneKind> starterPool = [
  StoneKind.basic,
  StoneKind.twin,
  StoneKind.barrier,
  StoneKind.three,
  StoneKind.wallClimb,
  StoneKind.cluster,
  StoneKind.centerStone,
  StoneKind.endStone,
  StoneKind.vanguard,
  StoneKind.decoy,
  StoneKind.coin,
  StoneKind.four,
  StoneKind.bomb,
  StoneKind.siege,
  StoneKind.sibling,
  StoneKind.mult,
  StoneKind.five,
];

/// 판을 끝낼 때마다 이만큼씩 해금된다.
const int unlocksPerGame = 4;

/// 해금 순서. 등급이 섞이게 늘어놓았다.
const List<StoneKind> unlockOrder = [
  StoneKind.lonely,
  StoneKind.heart,
  StoneKind.shield,
  StoneKind.wallEnd,
  StoneKind.crossStone,
  StoneKind.counter,
  StoneKind.dice,
  StoneKind.rainbow,
  StoneKind.corner,
  StoneKind.absorb,
  StoneKind.snowball,
  StoneKind.greed,
  StoneKind.single,
  StoneKind.bridge,
  StoneKind.balance,
  StoneKind.captive,
  StoneKind.packed,
  StoneKind.thief,
  StoneKind.patience,
  StoneKind.crown,
  StoneKind.triple,
  StoneKind.ghost,
  StoneKind.curse,
  StoneKind.star,
  StoneKind.timeBomb,
  StoneKind.comeback,
  StoneKind.enemyCamp,
  StoneKind.glass,
  StoneKind.resonance,
  StoneKind.flip,
  StoneKind.lastCar,
  StoneKind.island,
  StoneKind.perfect,
];
