import 'lang.dart';

/// 돌 65종 (기본돌 + 특수돌 64종). 기획서 7장 기준.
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

  // 2026-12-24 추가 (뒤에만 덧붙인다: 순서가 오늘의 판에 쓰인다)
  seed,
  buddy,
  gift,
  fence,
  push,
  mirrorStone,
  chain,
  relicStone,
  revenge,
  longRow,
  gear,
  polish,
  lastStand,
  dragon,
  meteor,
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
  sprout,
  special,
  mirror,
  chain,
  relic,
  fire,
  long,
  empty,
  dragon,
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
  gift,
  push,
  gear,
  polish,
  meteor,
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

final _defs = <StoneDef>[
  // ── 7-1 배치·즉시 효과 ──
  StoneDef(
      kind: StoneKind.basic,
      name: L('기본돌', 'Basic'),
      tier: 1,
      effect: L('효과 없음', 'No effect')),
  StoneDef(
      kind: StoneKind.twin,
      name: L('쌍돌', 'Twin'),
      tier: 1,
      effect: L('기본돌 2개를 연속으로', 'Place 2 basic stones'),
      shape: StoneShape.multi,
      placements: 2),
  StoneDef(
      kind: StoneKind.triple,
      name: L('삼연돌', 'Triplet'),
      tier: 3,
      effect: L('기본돌 3개를 연속으로', 'Place 3 basic stones'),
      shape: StoneShape.multi3,
      placements: 3),
  StoneDef(
      kind: StoneKind.barrier,
      name: L('장벽돌', 'Barrier'),
      tier: 1,
      effect: L('놓을 때 라이벌이 노리는 옆 빈칸 1곳을 잠금',
          'Locks an adjacent cell the rival wants'),
      glyph: StoneGlyph.wall),
  StoneDef(
      kind: StoneKind.bomb,
      name: L('폭탄돌', 'Bomb'),
      tier: 2,
      effect: L('놓을 때 인접한 라이벌 돌 1개 제거. 라이벌은 바로 다시 못 둠',
          'Removes 1 adjacent rival stone. The rival can\'t retake it right away'),
      glyph: StoneGlyph.bomb),
  StoneDef(
      kind: StoneKind.bridge,
      name: L('다리돌', 'Bridge'),
      tier: 2,
      effect: L('잠긴 칸 위에도 놓을 수 있음', 'Can be placed on locked cells'),
      glyph: StoneGlyph.bridge,
      dashed: true),
  StoneDef(
      kind: StoneKind.ghost,
      name: L('유령돌', 'Ghost'),
      tier: 3,
      effect: L('라이벌 돌 위에 놓아 그 칸을 빼앗음',
          'Place it on a rival stone to steal the cell'),
      glyph: StoneGlyph.mask,
      dashed: true),
  StoneDef(
      kind: StoneKind.flip,
      name: L('뒤집기돌', 'Flip'),
      tier: 4,
      effect: L('놓을 때 인접한 라이벌 돌을 모두 내 돌로',
          'Turns all adjacent rival stones into yours'),
      glyph: StoneGlyph.flip),
  // ── 7-2 줄 길이·기본 배율 ──
  StoneDef(
      kind: StoneKind.three,
      name: L('삼목돌', 'Three'),
      tier: 1,
      effect: L('포함된 3목 +3', '+3 to its 3-rows'),
      shape: StoneShape.triangle,
      label: '+3'),
  StoneDef(
      kind: StoneKind.four,
      name: L('사목돌', 'Four'),
      tier: 2,
      effect: L('포함된 4목 +4', '+4 to its 4-rows'),
      shape: StoneShape.square,
      label: '+4'),
  StoneDef(
      kind: StoneKind.mult,
      name: L('배율돌', 'Double'),
      tier: 3,
      effect: L('포함된 모든 줄 ×2', '×2 to all its rows'),
      label: '×2'),
  StoneDef(
      kind: StoneKind.five,
      name: L('오목돌', 'Five'),
      tier: 3,
      effect: L('포함된 5목 ×3', '×3 to its 5-rows'),
      shape: StoneShape.pentagon,
      label: '×3'),
  StoneDef(
      kind: StoneKind.crown,
      name: L('왕관돌', 'Crown'),
      tier: 4,
      effect: L('포함된 모든 줄 ×3', '×3 to all its rows'),
      label: '×3',
      badge: StoneBadge.star),
  StoneDef(
      kind: StoneKind.resonance,
      name: L('공명돌', 'Resonance'),
      tier: 4,
      effect:
          L('걸친 줄 수만큼 ×n (2줄 ×2, 4줄 ×4)', '×n for the n rows it belongs to'),
      label: '×n',
      badge: StoneBadge.lines),
  // ── 7-3 주변 조건 ──
  StoneDef(
      kind: StoneKind.wallClimb,
      name: L('벽타기돌', 'Wall Climber'),
      tier: 1,
      effect: L('주변 벽 1개당 +2', '+2 per adjacent wall'),
      label: '+2',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.cluster,
      name: L('군집돌', 'Cluster'),
      tier: 1,
      effect: L('주변 내 돌 1개당 +1', '+1 per adjacent stone of yours'),
      label: '+1',
      badge: StoneBadge.mine),
  StoneDef(
      kind: StoneKind.centerStone,
      name: L('중심돌', 'Center'),
      tier: 1,
      effect: L('판 한가운데 칸에 있으면 ×3', '×3 on a center cell'),
      label: '×3',
      badge: StoneBadge.center),
  StoneDef(
      kind: StoneKind.siege,
      name: L('포위돌', 'Siege'),
      tier: 2,
      effect: L('주변 라이벌 돌 1개당 배율 +1', 'Multiplier +1 per adjacent rival stone'),
      label: '×n',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.lonely,
      name: L('고독돌', 'Loner'),
      tier: 2,
      effect: L('주변에 라이벌 돌이 없으면 ×3', '×3 with no rival stones around'),
      label: '×3',
      badge: StoneBadge.noRival),
  StoneDef(
      kind: StoneKind.corner,
      name: L('구석돌', 'Corner'),
      tier: 2,
      effect: L('두 면이 벽인 구석 칸이면 ×4', '×4 in a corner'),
      label: '×4',
      badge: StoneBadge.corner),
  StoneDef(
      kind: StoneKind.balance,
      name: L('경계돌', 'Balance'),
      tier: 2,
      effect: L(
          '주변 내 돌과 라이벌 돌 수가 같으면 ×3', '×3 if adjacent stones are evenly split'),
      label: '×3',
      badge: StoneBadge.balance),
  StoneDef(
      kind: StoneKind.packed,
      name: L('만석돌', 'Full House'),
      tier: 3,
      effect: L('주변 8칸이 모두 돌이면 ×4', '×4 if all 8 neighbors are stones'),
      label: '×4',
      badge: StoneBadge.full),
  StoneDef(
      kind: StoneKind.enemyCamp,
      name: L('적진돌', 'Enemy Camp'),
      tier: 4,
      effect: L('주변 라이벌 돌이 5개 이상이면 ×6', '×6 with 5+ adjacent rival stones'),
      label: '×6',
      badge: StoneBadge.many),
  StoneDef(
      kind: StoneKind.island,
      name: L('무인도돌', 'Island'),
      tier: 4,
      effect:
          L('주변이 전부 벽·라이벌 돌이면 정산 +25', '+25 if surrounded by walls and rivals'),
      label: '+25',
      badge: StoneBadge.wall),
  // ── 7-4 줄 형태 조건 ──
  StoneDef(
      kind: StoneKind.endStone,
      name: L('끝돌', 'End'),
      tier: 1,
      effect: L('줄의 끝에 있으면 ×2', '×2 at the end of a row'),
      label: '×2',
      badge: StoneBadge.end),
  StoneDef(
      kind: StoneKind.heart,
      name: L('심장돌', 'Heart'),
      tier: 2,
      effect: L('3목·5목의 정가운데에 있으면 ×3', '×3 in the middle of a 3- or 5-row'),
      label: '×3',
      badge: StoneBadge.middle),
  StoneDef(
      kind: StoneKind.crossStone,
      name: L('십자돌', 'Cross'),
      tier: 2,
      effect: L('가로·세로 줄에 동시에 속하면 두 줄 모두 ×2',
          '×2 to both when in a horizontal and a vertical row'),
      label: '×2',
      badge: StoneBadge.cross),
  StoneDef(
      kind: StoneKind.single,
      name: L('외줄돌', 'Single'),
      tier: 2,
      effect: L('딱 한 줄에만 속하면 ×4', '×4 if it belongs to exactly one row'),
      label: '×4',
      badge: StoneBadge.one),
  StoneDef(
      kind: StoneKind.sibling,
      name: L('형제돌', 'Sibling'),
      tier: 2,
      effect: L('같은 줄의 형제돌 1개당 ×2', '×2 per Sibling in the same row'),
      label: '×2',
      badge: StoneBadge.sibling),
  StoneDef(
      kind: StoneKind.wallEnd,
      name: L('벽끝돌', 'Wall to Wall'),
      tier: 3,
      effect: L('줄의 양 끝이 모두 벽이면 ×4', '×4 if both ends of the row are walls'),
      label: '×4',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.captive,
      name: L('포로돌', 'Captive'),
      tier: 3,
      effect:
          L('줄의 양 끝이 모두 라이벌 돌이면 ×4', '×4 if both ends of the row are rivals'),
      label: '×4',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.rainbow,
      name: L('무지개돌', 'Rainbow'),
      tier: 3,
      effect:
          L('같은 줄 특수 돌 종류 1개당 +3', '+3 per kind of special stone in the row'),
      label: '+3',
      badge: StoneBadge.rainbow),
  StoneDef(
      kind: StoneKind.star,
      name: L('별돌', 'Star'),
      tier: 4,
      effect: L(
          '4방향 모두 줄에 속하면 모든 줄 ×5', '×5 to all if in a row in all 4 directions'),
      label: '×5',
      badge: StoneBadge.star),
  StoneDef(
      kind: StoneKind.perfect,
      name: L('완벽오목돌', 'Perfect Five'),
      tier: 4,
      effect: L('정확히 5목이고 줄의 돌이 전부 특수 돌이면 ×10',
          '×10 for a 5-row made only of special stones'),
      shape: StoneShape.pentagon,
      label: '×10',
      badge: StoneBadge.sparkle),
  // ── 7-5 타이밍 조건 ──
  StoneDef(
      kind: StoneKind.vanguard,
      name: L('선봉돌', 'Vanguard'),
      tier: 1,
      effect: L('첫 3턴 안에 두면 ×2', '×2 if placed in the first 3 turns'),
      label: '×2',
      badge: StoneBadge.early),
  StoneDef(
      kind: StoneKind.counter,
      name: L('반격돌', 'Counter'),
      tier: 2,
      effect: L('라이벌 4목의 끝을 막으며 두면 정산 +10',
          '+10 when it blocks the end of a rival 4-row'),
      label: '+10',
      badge: StoneBadge.block),
  StoneDef(
      kind: StoneKind.snowball,
      name: L('눈덩이돌', 'Snowball'),
      tier: 2,
      effect: L('이번 판 n번째 눈덩이돌이면 +n', '+n if it\'s your nth Snowball'),
      label: '+n',
      badge: StoneBadge.snow),
  StoneDef(
      kind: StoneKind.patience,
      name: L('인내돌', 'Patience'),
      tier: 3,
      effect: L('상점을 잠근 채 3턴 이상 기다렸다 두면 ×3',
          '×3 after holding the shop for 3+ turns'),
      label: '×3',
      badge: StoneBadge.lock),
  StoneDef(
      kind: StoneKind.comeback,
      name: L('역전돌', 'Comeback'),
      tier: 3,
      effect: L('정산 점수가 목표보다 낮으면 포함 줄 ×4',
          '×4 to its rows if you\'re below the goal'),
      label: '×4',
      badge: StoneBadge.behind),
  StoneDef(
      kind: StoneKind.lastCar,
      name: L('막차돌', 'Last Train'),
      tier: 4,
      effect: L('판의 마지막 빈칸에 두면 ×5', '×5 in the very last empty cell'),
      label: '×5',
      badge: StoneBadge.last),
  // ── 7-6 라이벌 견제 ──
  StoneDef(
      kind: StoneKind.decoy,
      name: L('미끼돌', 'Decoy'),
      tier: 1,
      effect: L('라이벌이 주변에 두고 싶어함. 주변 라이벌 1개당 +2',
          'Lures the rival. +2 per adjacent rival stone'),
      label: '+2',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.shield,
      name: L('방패돌', 'Shield'),
      tier: 2,
      effect:
          L('이 돌이 끝을 막은 라이벌 줄은 감점 없음', 'Rival rows it blocks cost you nothing'),
      glyph: StoneGlyph.shield),
  StoneDef(
      kind: StoneKind.absorb,
      name: L('흡수돌', 'Absorb'),
      tier: 2,
      effect: L(
          '놓을 때 인접한 라이벌 돌 1개를 내 돌로', 'Turns 1 adjacent rival stone into yours'),
      glyph: StoneGlyph.magnet),
  StoneDef(
      kind: StoneKind.thief,
      name: L('도둑돌', 'Thief'),
      tier: 3,
      effect: L('이 돌이 끝을 막은 라이벌 줄 점수만큼 정산 +',
          'Gains the score of rival rows it blocks'),
      glyph: StoneGlyph.thief),
  StoneDef(
      kind: StoneKind.curse,
      name: L('저주돌', 'Curse'),
      tier: 3,
      effect: L('인접한 라이벌 돌이 속한 라이벌 줄은 0점', 'Rival rows touching it score 0'),
      glyph: StoneGlyph.skull),
  // ── 7-7 도박·위험 ──
  StoneDef(
      kind: StoneKind.coin,
      name: L('동전돌', 'Coin'),
      tier: 1,
      effect: L('정산 때 50% 확률로 ×4, 아니면 그 줄 0점',
          '50% chance of ×4, otherwise the row scores 0'),
      label: '×4',
      badge: StoneBadge.chance),
  StoneDef(
      kind: StoneKind.dice,
      name: L('주사위돌', 'Dice'),
      tier: 2,
      effect: L('정산 때 포함 줄 ×1~×6 무작위', 'Random ×1 to ×6'),
      glyph: StoneGlyph.dice),
  StoneDef(
      kind: StoneKind.greed,
      name: L('탐욕돌', 'Greed'),
      tier: 3,
      effect: L(
          '포함 줄 ×3. 어느 줄에도 없으면 정산 −15', '×3 to its rows. −15 if it\'s in none'),
      label: '×3',
      badge: StoneBadge.chance),
  StoneDef(
      kind: StoneKind.timeBomb,
      name: L('시한폭탄돌', 'Time Bomb'),
      tier: 3,
      effect: L('4턴 뒤 폭발해 주변 8칸의 돌을 모두 제거 (내 돌 포함)',
          'Explodes after 4 turns, clearing all 8 neighbors (yours too)'),
      glyph: StoneGlyph.timer),
  StoneDef(
      kind: StoneKind.glass,
      name: L('유리돌', 'Glass'),
      tier: 4,
      effect: L('포함 줄 ×5. 라이벌 돌과 맞닿으면 깨져서 효과 없음',
          '×5 to its rows. Breaks if it touches a rival'),
      label: '×5',
      badge: StoneBadge.crack),
  // ── 2026-12-24 추가 ──
  StoneDef(
      kind: StoneKind.seed,
      name: L('씨앗돌', 'Seed'),
      tier: 1,
      effect: L('둔 뒤로 3턴마다 +1씩 자라요', 'Grows +1 every 3 turns after placing'),
      label: '+n',
      badge: StoneBadge.sprout),
  StoneDef(
      kind: StoneKind.buddy,
      name: L('단짝돌', 'Buddy'),
      tier: 1,
      effect: L('주변 내 특수 돌 1개당 +2', '+2 per adjacent special stone of yours'),
      label: '+2',
      badge: StoneBadge.special),
  StoneDef(
      kind: StoneKind.gift,
      name: L('선물돌', 'Gift'),
      tier: 1,
      effect: L('놓으면 리롤 1회 추가', '+1 reroll when placed'),
      glyph: StoneGlyph.gift),
  StoneDef(
      kind: StoneKind.fence,
      name: L('울타리돌', 'Picket'),
      tier: 1,
      effect:
          L('줄 끝이 벽에 닿으면 한쪽마다 +3', '+3 per end of the row that touches a wall'),
      label: '+3',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.push,
      name: L('밀치기돌', 'Shove'),
      tier: 2,
      effect: L('놓을 때 주변 라이벌 돌을 바깥으로 한 칸씩 밀어냄',
          'Pushes adjacent rival stones one cell away'),
      glyph: StoneGlyph.push),
  StoneDef(
      kind: StoneKind.mirrorStone,
      name: L('대칭돌', 'Symmetry'),
      tier: 2,
      effect: L('판 정반대 칸도 내 돌이면 ×3', '×3 if the opposite cell is also yours'),
      label: '×3',
      badge: StoneBadge.mirror),
  StoneDef(
      kind: StoneKind.chain,
      name: L('사슬돌', 'Chain'),
      tier: 2,
      effect:
          L('바로 앞 턴에 둔 돌 옆에 두면 ×3', '×3 if placed next to your previous stone'),
      label: '×3',
      badge: StoneBadge.chain),
  StoneDef(
      kind: StoneKind.relicStone,
      name: L('유물돌', 'Keeper'),
      tier: 2,
      effect: L('가진 유물 1개당 +2', '+2 per relic you own'),
      label: '+2',
      badge: StoneBadge.relic),
  StoneDef(
      kind: StoneKind.revenge,
      name: L('복수돌', 'Revenge'),
      tier: 2,
      effect: L('라이벌 줄이 4개 이상이면 ×3', '×3 if the rival has 4+ rows'),
      label: '×3',
      badge: StoneBadge.fire),
  StoneDef(
      kind: StoneKind.longRow,
      name: L('장목돌', 'Long Row'),
      tier: 3,
      effect: L('포함된 6목 이상 ×5', '×5 to its rows of 6 or more'),
      label: '×5',
      badge: StoneBadge.long),
  StoneDef(
      kind: StoneKind.gear,
      name: L('톱니돌', 'Gear'),
      tier: 3,
      effect: L('포함 줄의 + 점수를 모두 2배로', 'Doubles every + bonus in its rows'),
      glyph: StoneGlyph.gear),
  StoneDef(
      kind: StoneKind.polish,
      name: L('세공돌', 'Polish'),
      tier: 3,
      effect:
          L('놓을 때 옆 기본돌 1개를 배율돌로 바꿈', 'Turns 1 adjacent Basic into a Double'),
      glyph: StoneGlyph.polish),
  StoneDef(
      kind: StoneKind.lastStand,
      name: L('배수진돌', 'Last Stand'),
      tier: 3,
      effect: L('정산 때 남은 리롤이 없으면 ×3', '×3 if you have no rerolls left'),
      label: '×3',
      badge: StoneBadge.empty),
  StoneDef(
      kind: StoneKind.dragon,
      name: L('용돌', 'Dragon'),
      tier: 4,
      effect: L(
          '포함된 4목 이상은 줄 길이만큼 ×n (5목 ×5)', '×n for rows of 4+, n = row length'),
      label: '×n',
      badge: StoneBadge.dragon),
  StoneDef(
      kind: StoneKind.meteor,
      name: L('운석돌', 'Meteor'),
      tier: 4,
      effect: L('놓을 때 같은 가로줄의 라이벌 돌을 모두 제거',
          'Removes every rival stone in its horizontal row'),
      glyph: StoneGlyph.meteor),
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
  // 2026-12-24 추가분 (firstUnlocks 뒤에만 덧붙인다)
  StoneKind.buddy,
  StoneKind.chain,
  StoneKind.gear,
  StoneKind.gift,
  StoneKind.seed,
  StoneKind.mirrorStone,
  StoneKind.lastStand,
  StoneKind.push,
  StoneKind.fence,
  StoneKind.relicStone,
  StoneKind.longRow,
  StoneKind.meteor,
  StoneKind.revenge,
  StoneKind.polish,
  StoneKind.dragon,
];

/// 처음 나온 돌 수. 1~2회차 오늘의 판은 이 돌들만 쓴다.
const int firstUnlocks = 33;
