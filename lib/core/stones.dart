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
      effect: L('2개 연속. 각각 줄 +3', 'Places 2. Row +3 each'),
      shape: StoneShape.multi,
      placements: 2),
  StoneDef(
      kind: StoneKind.triple,
      name: L('삼연돌', 'Triplet'),
      tier: 2,
      effect: L('3개 연속. 각각 줄 +4', 'Places 3. Row +4 each'),
      shape: StoneShape.multi3,
      placements: 3),
  StoneDef(
      kind: StoneKind.barrier,
      name: L('장벽돌', 'Barrier'),
      tier: 1,
      effect: L('옆 빈칸 2곳을 내 전용으로', 'Reserves 2 nearby cells for you'),
      glyph: StoneGlyph.wall),
  StoneDef(
      kind: StoneKind.bomb,
      name: L('폭탄돌', 'Bomb'),
      tier: 2,
      effect: L('옆 라이벌 돌 1개 제거', 'Removes 1 nearby rival stone'),
      glyph: StoneGlyph.bomb),
  StoneDef(
      kind: StoneKind.bridge,
      name: L('다리돌', 'Bridge'),
      tier: 2,
      effect: L('잠긴 칸에도 놓임. 줄 +5', 'Fits locked cells. Row +5'),
      glyph: StoneGlyph.bridge,
      dashed: true),
  StoneDef(
      kind: StoneKind.ghost,
      name: L('유령돌', 'Ghost'),
      tier: 3,
      effect: L('라이벌 돌 위에 놓음', 'Goes on top of a rival stone'),
      glyph: StoneGlyph.mask,
      dashed: true),
  StoneDef(
      kind: StoneKind.flip,
      name: L('뒤집기돌', 'Flip'),
      tier: 4,
      effect: L('옆 라이벌 돌을 모두 내 돌로', 'Turns all nearby rivals into yours'),
      glyph: StoneGlyph.flip),
  // ── 7-2 줄 길이·기본 배율 ──
  StoneDef(
      kind: StoneKind.three,
      name: L('삼목돌', 'Three'),
      tier: 1,
      effect: L('3목이면 +5', '3-row +5'),
      shape: StoneShape.triangle,
      label: '+5'),
  StoneDef(
      kind: StoneKind.four,
      name: L('사목돌', 'Four'),
      tier: 2,
      effect: L('4목이면 ×3', '4-row ×3'),
      shape: StoneShape.square,
      label: '×3'),
  StoneDef(
      kind: StoneKind.mult,
      name: L('배율돌', 'Double'),
      tier: 3,
      effect: L('줄 ×2', 'Row ×2'),
      label: '×2'),
  StoneDef(
      kind: StoneKind.five,
      name: L('오목돌', 'Five'),
      tier: 3,
      effect: L('5목이면 ×5', '5-row ×5'),
      shape: StoneShape.pentagon,
      label: '×5'),
  StoneDef(
      kind: StoneKind.crown,
      name: L('왕관돌', 'Crown'),
      tier: 4,
      effect: L('줄 ×3', 'Row ×3'),
      label: '×3',
      badge: StoneBadge.star),
  StoneDef(
      kind: StoneKind.resonance,
      name: L('공명돌', 'Resonance'),
      tier: 3,
      effect: L('걸친 줄 수만큼 ×n', '×n for its n rows'),
      label: '×n',
      badge: StoneBadge.lines),
  // ── 7-3 주변 조건 ──
  StoneDef(
      kind: StoneKind.wallClimb,
      name: L('벽타기돌', 'Wall Climber'),
      tier: 1,
      effect: L('옆 벽 1개당 +2', '+2 per nearby wall'),
      label: '+2',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.cluster,
      name: L('군집돌', 'Cluster'),
      tier: 1,
      effect: L('옆 내 돌 1개당 +1', '+1 per nearby stone of yours'),
      label: '+1',
      badge: StoneBadge.mine),
  StoneDef(
      kind: StoneKind.centerStone,
      name: L('중심돌', 'Center'),
      tier: 1,
      effect: L('판 가운데면 ×3', '×3 in the center'),
      label: '×3',
      badge: StoneBadge.center),
  StoneDef(
      kind: StoneKind.siege,
      name: L('포위돌', 'Siege'),
      tier: 4,
      effect: L('옆 라이벌 1개당 배율 +1', '+1 multiplier per nearby rival'),
      label: '×n',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.lonely,
      name: L('고독돌', 'Loner'),
      tier: 2,
      effect: L('옆 라이벌이 1개 이하면 ×3', '×3 with 1 or no rivals nearby'),
      label: '×3',
      badge: StoneBadge.noRival),
  StoneDef(
      kind: StoneKind.corner,
      name: L('구석돌', 'Corner'),
      tier: 2,
      effect: L('구석이면 ×8', '×8 in a corner'),
      label: '×8',
      badge: StoneBadge.corner),
  StoneDef(
      kind: StoneKind.balance,
      name: L('경계돌', 'Balance'),
      tier: 2,
      effect:
          L('옆 내 돌·라이벌 차이 1 이하면 ×4', '×4 if nearby stones differ by 1 or less'),
      label: '×4',
      badge: StoneBadge.balance),
  StoneDef(
      kind: StoneKind.packed,
      name: L('만석돌', 'Full House'),
      tier: 3,
      effect: L('옆 8칸이 다 차면 ×4', '×4 if fully surrounded by stones'),
      label: '×4',
      badge: StoneBadge.full),
  StoneDef(
      kind: StoneKind.enemyCamp,
      name: L('적진돌', 'Enemy Camp'),
      tier: 3,
      effect: L('옆 라이벌 5개 이상이면 ×6', '×6 with 5+ rivals nearby'),
      label: '×6',
      badge: StoneBadge.many),
  StoneDef(
      kind: StoneKind.island,
      name: L('무인도돌', 'Island'),
      tier: 2,
      effect: L('옆 내 돌이 1개 이하면 +50', '+50 with 1 or none of yours nearby'),
      label: '+50',
      badge: StoneBadge.one),
  // ── 7-4 줄 형태 조건 ──
  StoneDef(
      kind: StoneKind.endStone,
      name: L('끝돌', 'End'),
      tier: 1,
      effect: L('줄 끝이면 ×2', '×2 at the end of a row'),
      label: '×2',
      badge: StoneBadge.end),
  StoneDef(
      kind: StoneKind.heart,
      name: L('심장돌', 'Heart'),
      tier: 2,
      effect: L('3목·5목 한가운데면 ×4', '×4 in the middle of a 3- or 5-row'),
      label: '×4',
      badge: StoneBadge.middle),
  StoneDef(
      kind: StoneKind.crossStone,
      name: L('십자돌', 'Cross'),
      tier: 2,
      effect: L('가로·세로 줄이 겹치면 ×4', '×4 where a row and column meet'),
      label: '×4',
      badge: StoneBadge.cross),
  StoneDef(
      kind: StoneKind.single,
      name: L('외줄돌', 'Single'),
      tier: 2,
      effect: L('한 줄에만 속하면 ×4', '×4 if in exactly one row'),
      label: '×4',
      badge: StoneBadge.one),
  StoneDef(
      kind: StoneKind.sibling,
      name: L('형제돌', 'Sibling'),
      tier: 2,
      effect: L('같은 줄 형제돌마다 ×2', '×2 per Sibling in the row'),
      label: '×2',
      badge: StoneBadge.sibling),
  StoneDef(
      kind: StoneKind.wallEnd,
      name: L('벽끝돌', 'Wall to Wall'),
      tier: 2,
      effect: L('줄 양 끝이 벽이면 ×5', '×5 if both ends are walls'),
      label: '×5',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.captive,
      name: L('포로돌', 'Captive'),
      tier: 2,
      effect: L('줄 양 끝이 라이벌이면 ×4', '×4 if both ends are rivals'),
      label: '×4',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.rainbow,
      name: L('무지개돌', 'Rainbow'),
      tier: 3,
      effect: L('줄의 특수 돌 종류당 +3', '+3 per special kind in the row'),
      label: '+3',
      badge: StoneBadge.rainbow),
  StoneDef(
      kind: StoneKind.star,
      name: L('별돌', 'Star'),
      tier: 4,
      effect: L('세 방향 줄에 속하면 ×8', '×8 if in rows in 3 directions'),
      label: '×8',
      badge: StoneBadge.star),
  StoneDef(
      kind: StoneKind.perfect,
      name: L('완벽오목돌', 'Perfect Five'),
      tier: 4,
      effect: L('특수 돌 3개 이상인 5목 ×10', '×10 in a 5-row with 3+ specials'),
      shape: StoneShape.pentagon,
      label: '×10',
      badge: StoneBadge.sparkle),
  // ── 7-5 타이밍 조건 ──
  StoneDef(
      kind: StoneKind.vanguard,
      name: L('선봉돌', 'Vanguard'),
      tier: 1,
      effect: L('첫 3턴 안에 두면 ×2', '×2 in the first 3 turns'),
      label: '×2',
      badge: StoneBadge.early),
  StoneDef(
      kind: StoneKind.counter,
      name: L('반격돌', 'Counter'),
      tier: 2,
      effect: L('라이벌 3목을 막으면 +30', '+30 for blocking a rival 3-row'),
      label: '+30',
      badge: StoneBadge.block),
  StoneDef(
      kind: StoneKind.snowball,
      name: L('눈덩이돌', 'Snowball'),
      tier: 2,
      effect: L('둘 때마다 +3씩 커짐', '+3 more each time you place one'),
      label: '+n',
      badge: StoneBadge.snow),
  StoneDef(
      kind: StoneKind.patience,
      name: L('인내돌', 'Patience'),
      tier: 3,
      effect: L('상점을 2턴 잠갔다 두면 ×4', '×4 after locking the shop 2 turns'),
      label: '×4',
      badge: StoneBadge.lock),
  StoneDef(
      kind: StoneKind.comeback,
      name: L('역전돌', 'Comeback'),
      tier: 2,
      effect: L('목표에 못 미치면 ×4', '×4 if below the goal'),
      label: '×4',
      badge: StoneBadge.behind),
  StoneDef(
      kind: StoneKind.lastCar,
      name: L('막차돌', 'Last Train'),
      tier: 4,
      effect: L('빈칸 10개 이하에 두면 ×5', '×5 with 10 or fewer cells left'),
      label: '×5',
      badge: StoneBadge.last),
  // ── 7-6 라이벌 견제 ──
  StoneDef(
      kind: StoneKind.decoy,
      name: L('미끼돌', 'Decoy'),
      tier: 2,
      effect: L('라이벌을 유인. 옆 라이벌당 +2', 'Lures rivals. +2 per nearby rival'),
      label: '+2',
      badge: StoneBadge.rival),
  StoneDef(
      kind: StoneKind.shield,
      name: L('방패돌', 'Shield'),
      tier: 2,
      effect: L('막은 라이벌 줄 0점, 줄마다 +20', 'Blocked rival rows score 0. +20 each'),
      glyph: StoneGlyph.shield),
  StoneDef(
      kind: StoneKind.absorb,
      name: L('흡수돌', 'Absorb'),
      tier: 3,
      effect: L('옆 라이벌 돌 1개를 내 돌로', 'Turns 1 nearby rival into yours'),
      glyph: StoneGlyph.magnet),
  StoneDef(
      kind: StoneKind.thief,
      name: L('도둑돌', 'Thief'),
      tier: 3,
      effect: L('막은 라이벌 줄의 8배 획득', 'Steals 8× the rival rows it blocks'),
      glyph: StoneGlyph.thief),
  StoneDef(
      kind: StoneKind.curse,
      name: L('저주돌', 'Curse'),
      tier: 4,
      effect: L('옆 라이벌 줄 0점, 줄마다 배율 +1',
          'Nearby rival rows score 0. +1 multiplier each'),
      glyph: StoneGlyph.skull),
  // ── 7-7 도박·위험 ──
  StoneDef(
      kind: StoneKind.coin,
      name: L('동전돌', 'Coin'),
      tier: 1,
      effect: L('절반은 ×3, 절반은 0점', 'Half the time ×3, else 0'),
      label: '×3',
      badge: StoneBadge.chance),
  StoneDef(
      kind: StoneKind.dice,
      name: L('주사위돌', 'Dice'),
      tier: 3,
      effect: L('×1~×6 무작위', 'Random ×1 to ×6'),
      glyph: StoneGlyph.dice),
  StoneDef(
      kind: StoneKind.greed,
      name: L('탐욕돌', 'Greed'),
      tier: 3,
      effect: L('줄 ×3. 줄이 없으면 −30', 'Row ×3. −30 if in no row'),
      label: '×3',
      badge: StoneBadge.chance),
  StoneDef(
      kind: StoneKind.timeBomb,
      name: L('시한폭탄돌', 'Time Bomb'),
      tier: 3,
      effect: L('4턴 뒤 옆 8칸 제거', 'Clears all 8 neighbors in 4 turns'),
      glyph: StoneGlyph.timer),
  StoneDef(
      kind: StoneKind.glass,
      name: L('유리돌', 'Glass'),
      tier: 4,
      effect:
          L('줄 ×5. 라이벌 2개와 닿으면 무효', 'Row ×5. No effect with 2+ rivals nearby'),
      label: '×5',
      badge: StoneBadge.crack),
  // ── 2026-12-24 추가 ──
  StoneDef(
      kind: StoneKind.seed,
      name: L('씨앗돌', 'Seed'),
      tier: 1,
      effect: L('3턴마다 +1', '+1 every 3 turns'),
      label: '+n',
      badge: StoneBadge.sprout),
  StoneDef(
      kind: StoneKind.buddy,
      name: L('단짝돌', 'Buddy'),
      tier: 2,
      effect: L('옆 특수 돌 1개당 +2', '+2 per nearby special of yours'),
      label: '+2',
      badge: StoneBadge.special),
  StoneDef(
      kind: StoneKind.gift,
      name: L('선물돌', 'Gift'),
      tier: 1,
      effect: L('리롤 +2', '+2 rerolls'),
      glyph: StoneGlyph.gift),
  StoneDef(
      kind: StoneKind.fence,
      name: L('울타리돌', 'Picket'),
      tier: 1,
      effect: L('줄 끝이 벽이면 한쪽당 +3', '+3 per end touching a wall'),
      label: '+3',
      badge: StoneBadge.wall),
  StoneDef(
      kind: StoneKind.push,
      name: L('밀치기돌', 'Shove'),
      tier: 1,
      effect: L('옆 라이벌 돌을 한 칸 밀어냄', 'Pushes nearby rivals 1 cell'),
      glyph: StoneGlyph.push),
  StoneDef(
      kind: StoneKind.mirrorStone,
      name: L('대칭돌', 'Symmetry'),
      tier: 2,
      effect: L('정반대 칸도 내 돌이면 ×3', '×3 if the opposite cell is yours'),
      label: '×3',
      badge: StoneBadge.mirror),
  StoneDef(
      kind: StoneKind.chain,
      name: L('사슬돌', 'Chain'),
      tier: 2,
      effect: L('앞 턴에 둔 돌 옆이면 ×3', '×3 next to your last stone'),
      label: '×3',
      badge: StoneBadge.chain),
  StoneDef(
      kind: StoneKind.relicStone,
      name: L('유물돌', 'Keeper'),
      tier: 2,
      effect: L('유물 1개당 +2', '+2 per relic'),
      label: '+2',
      badge: StoneBadge.relic),
  StoneDef(
      kind: StoneKind.revenge,
      name: L('복수돌', 'Revenge'),
      tier: 3,
      effect: L('라이벌 줄 4개 이상이면 ×3', '×3 if the rival has 4+ rows'),
      label: '×3',
      badge: StoneBadge.fire),
  StoneDef(
      kind: StoneKind.longRow,
      name: L('장목돌', 'Long Row'),
      tier: 3,
      effect: L('6목 이상이면 ×5', '×5 in a row of 6+'),
      label: '×5',
      badge: StoneBadge.long),
  StoneDef(
      kind: StoneKind.gear,
      name: L('톱니돌', 'Gear'),
      tier: 2,
      effect: L('줄의 + 점수 3배', 'Triples + bonuses in its row'),
      glyph: StoneGlyph.gear),
  StoneDef(
      kind: StoneKind.polish,
      name: L('세공돌', 'Polish'),
      tier: 2,
      effect: L('옆 일반 돌 2개를 배율돌로', 'Turns 2 nearby Commons into Doubles'),
      glyph: StoneGlyph.polish),
  StoneDef(
      kind: StoneKind.lastStand,
      name: L('배수진돌', 'Last Stand'),
      tier: 3,
      effect: L('리롤을 다 쓰면 ×3', '×3 with no rerolls left'),
      label: '×3',
      badge: StoneBadge.empty),
  StoneDef(
      kind: StoneKind.dragon,
      name: L('용돌', 'Dragon'),
      tier: 4,
      effect: L('4목부터 줄 길이만큼 ×n', '×n for a row of n (4+)'),
      label: '×n',
      badge: StoneBadge.dragon),
  StoneDef(
      kind: StoneKind.meteor,
      name: L('운석돌', 'Meteor'),
      tier: 4,
      effect: L('같은 가로줄 라이벌 모두 제거', 'Removes all rivals in its row'),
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
  StoneKind.captive,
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
  StoneKind.siege,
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
