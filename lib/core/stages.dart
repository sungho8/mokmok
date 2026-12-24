import 'lang.dart';
import 'board.dart';
import 'rival_ai.dart';

/// 스테이지에 붙는 특수 규칙.
enum StageRule {
  /// 돌이 아래로 떨어진다 (사목 게임처럼).
  gravity,

  /// 몇 턴마다 잠긴 칸이 옆 빈칸으로 번진다.
  moss,

  /// 왼쪽 끝과 오른쪽 끝이 이어진다.
  wrap,

  /// 금수: 한 수로 3목 이상 줄 두 개를 동시에 만들 수 없다 (쌍삼 금지).
  renju,

  /// 황금 칸이 있다 (칸 자체는 판이 들고 있음).
  gold,

  /// 라이벌이 내가 둔 곳의 정반대 칸에 둔다.
  copycat,

  /// 몇 턴마다 모든 돌이 오른쪽으로 한 칸 밀린다.
  tide,

  /// 맨 위와 맨 아래가 이어진다.
  wrapY,

  /// 몇 턴마다 잠긴 칸(얼음)이 하나씩 녹아 빈칸이 된다.
  melt,

  /// 몇 턴마다 내 기본돌 하나를 라이벌이 빼앗는다.
  raid,
}

extension StageRuleText on StageRule {
  String get label => switch (this) {
        StageRule.gravity => L('중력', 'Gravity'),
        StageRule.moss => L('이끼', 'Moss'),
        StageRule.wrap => L('좌우 연결', 'Wraparound'),
        StageRule.renju => L('금수', 'No Doubles'),
        StageRule.gold => L('황금 칸', 'Gold Cells'),
        StageRule.copycat => L('따라쟁이', 'Copycat'),
        StageRule.tide => L('물살', 'Tide'),
        StageRule.wrapY => L('위아래 연결', 'Vertical Wrap'),
        StageRule.melt => L('녹는 얼음', 'Melting Ice'),
        StageRule.raid => L('습격', 'Raid'),
      };

  String desc(StageDef d) => switch (this) {
        StageRule.gravity => L('돌이 아래로 떨어져요', 'Stones fall to the bottom'),
        StageRule.moss => L('${d.mossEvery}턴마다 잠긴 칸이 옆으로 번져요',
            'Locked cells spread every ${d.mossEvery} turns'),
        StageRule.wrap =>
          L('왼쪽 끝과 오른쪽 끝이 이어져요', 'The left and right edges connect'),
        StageRule.renju => L('한 수로 3목 두 줄을 동시에 만들 수 없어요',
            'One stone cannot complete two 3-rows at once'),
        StageRule.gold => L('황금 칸을 지나는 줄은 ×2. 라이벌 줄도 ×2로 깎여요',
            'Rows through gold score ×2. So do rival rows'),
        StageRule.copycat => L('라이벌이 내가 둔 곳의 정반대 칸에 둬요',
            'The rival plays on the cell opposite yours'),
        StageRule.tide => L('${d.eventEvery}턴마다 모든 돌이 오른쪽으로 한 칸 밀려요',
            'Every ${d.eventEvery} turns all stones drift one cell right'),
        StageRule.wrapY =>
          L('맨 위와 맨 아래가 이어져요', 'The top and bottom edges connect'),
        StageRule.melt => L('${d.eventEvery}턴마다 얼음이 하나씩 녹아 빈칸이 돼요',
            'Every ${d.eventEvery} turns one ice cell melts open'),
        StageRule.raid => L('${d.eventEvery}턴마다 내 기본돌 하나를 빼앗겨요. 특수 돌은 안전해요',
            'Every ${d.eventEvery} turns you lose a Basic stone. Specials are safe'),
      };
}

class StageDef {
  const StageDef({
    required this.number,
    required this.name,
    required this.build,
    required this.baseTarget,
    this.rivalPerTurn = 1,
    this.strength = RivalStrength.normal,
    this.rules = const {},
    this.shopSize = 3,
    this.rerolls = 3,
    this.mossEvery = 3,
    this.eventEvery = 4,
    this.boss = false,
  });

  final int number;
  final String name;
  final Board Function() build;
  final int rivalPerTurn;
  final RivalStrength strength;

  /// 18급 기준 목표 점수. 급수가 오를수록 커진다.
  final int baseTarget;
  final Set<StageRule> rules;
  final int shopSize;
  final int rerolls;
  final int mossEvery;

  /// 물살·녹는 얼음·습격이 일어나는 간격 (턴).
  final int eventEvery;
  final bool boss;

  bool has(StageRule r) => rules.contains(r);

  /// 판 배율. 라이벌이 늘면 줄이 덜 생겨 점수가 작아지므로, 뒤로 갈수록 모든 점수를
  /// 크게 불러 점수가 자라는 맛을 이어 간다 (목표에도 똑같이 곱해 난이도는 그대로).
  int get pointScale => switch (number) {
        <= 10 => 1,
        <= 20 => 4,
        <= 30 => 8,
        // 라이벌이 하나인 판은 줄이 훨씬 많이 생겨 배율을 낮춘다.
        <= 40 => rivalPerTurn == 1 ? 2 : 16,
        _ => rivalPerTurn == 1 ? 4 : 32,
      };

  /// 라이벌 줄 감점 배율. 라이벌이 한 턴에 여러 개 두면 줄어든다.
  double get rivalScale => switch (rivalPerTurn) {
        1 => 1.0,
        2 => 0.5,
        _ => 0.35,
      };

  String get shapeLabel => name;

  String get boardLabel {
    final b = build();
    return L('${b.width}×${b.height} · ${b.playableCount}칸',
        '${b.width}×${b.height} · ${b.playableCount} cells');
  }

  String get strengthLabel => switch (strength) {
        RivalStrength.weak => L('약함', 'Easy'),
        RivalStrength.normal => L('보통', 'Normal'),
        RivalStrength.strong => L('강함', 'Strong'),
      };

  /// 규칙·상점 차이를 한 줄로 (없으면 빈 문자열).
  String get featureLabel => [
        for (final r in rules) r.label,
        if (shopSize < 3) L('상점 $shopSize칸', 'Shop: $shopSize'),
        if (rerolls == 0) L('리롤 없음', 'No Rerolls'),
      ].join(' · ');
}

const _weak = RivalStrength.weak;
const _strong = RivalStrength.strong;

Board _square(int n) => Board.square(n);

/// 가운데 c×c 구멍이 뚫린 n×n 판.
Board _donut(int n, int c) {
  final b = Board.square(n);
  final o = (n - c) ~/ 2;
  for (var y = o; y < o + c; y++) {
    for (var x = o; x < o + c; x++) {
      b.cells[b.index(x, y)] = Cell.hole;
    }
  }
  return b;
}

/// |dx|+|dy| <= r 인 마름모 판.
Board _diamond(int n) {
  final b = Board.square(n);
  final c = n ~/ 2;
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      if ((x - c).abs() + (y - c).abs() > c) b.cells[b.index(x, y)] = Cell.hole;
    }
  }
  return b;
}

/// 모서리를 삼각형으로 깎은 팔각 판 (모서리마다 3칸).
Board _octagon(int n) {
  final b = Board.square(n);
  for (var y = 0; y < n; y++) {
    for (var x = 0; x < n; x++) {
      final dx = x < n / 2 ? x : n - 1 - x;
      final dy = y < n / 2 ? y : n - 1 - y;
      if (dx + dy < 2) b.cells[b.index(x, y)] = Cell.hole;
    }
  }
  return b;
}

Board _withRivals(Board b, List<(int, int)> at) {
  for (final (x, y) in at) {
    b.cells[b.index(x, y)] = Cell.rival;
  }
  return b;
}

Board _withHoles(Board b, List<(int, int)> at) {
  for (final (x, y) in at) {
    b.cells[b.index(x, y)] = Cell.hole;
  }
  return b;
}

Board _withLocks(Board b, List<(int, int)> at) {
  for (final (x, y) in at) {
    b.cells[b.index(x, y)] = Cell.lock;
  }
  return b;
}

Board _withGold(Board b, List<(int, int)> at) {
  b.gold = {for (final (x, y) in at) b.index(x, y)};
  return b;
}

/// 50스테이지. 한 스테이지에 새 요소 하나, 5의 배수는 보스.
/// 한 판에 내 수가 17~25번 정도 되도록 판 크기와 라이벌 수를 맞췄다.
/// 목표 점수는 tool/simulate.dart 로 잡음 (통과율이 서서히 떨어지게).
final List<StageDef> stageDefs = [
  // ── 1~5: 판 모양 익히기, 라이벌 1개 ──
  StageDef(
      number: 1,
      name: L('기본 판', 'First Board'),
      build: () => _square(6),
      strength: _weak,
      baseTarget: 180),
  StageDef(
      number: 2,
      name: L('잠긴 칸', 'Locked Cells'),
      build: () =>
          _withLocks(_square(7), const [(1, 1), (5, 1), (1, 5), (5, 5)]),
      strength: _weak,
      baseTarget: 240),
  StageDef(
      number: 3,
      name: L('십자 판', 'Cross'),
      build: () => Board.cross(8, 2),
      baseTarget: 490),
  StageDef(
      number: 4,
      name: L('선점된 판', 'Head Start'),
      build: () =>
          _withRivals(_square(7), const [(2, 2), (4, 2), (2, 4), (4, 4)]),
      baseTarget: 330),
  StageDef(
      number: 5,
      name: L('중력', 'Gravity'),
      build: () => _square(7),
      rules: const {StageRule.gravity},
      boss: true,
      baseTarget: 900),
  // ── 6~10 ──
  StageDef(
      number: 6,
      name: L('구멍 판', 'Holes'),
      build: () => _withHoles(
          _square(7), const [(3, 2), (2, 3), (3, 3), (4, 3), (3, 4)]),
      baseTarget: 300),
  StageDef(
      number: 7,
      name: L('좁은 상점', 'Tiny Shop'),
      build: () => _square(7),
      shopSize: 2,
      baseTarget: 690),
  StageDef(
      number: 8,
      name: L('이끼', 'Moss'),
      build: () => _withLocks(_square(7), const [(0, 3), (6, 3)]),
      rules: const {StageRule.moss},
      baseTarget: 410),
  StageDef(
      number: 9,
      name: L('마름모 판', 'Diamond'),
      build: () => _diamond(9),
      baseTarget: 580),
  StageDef(
      number: 10,
      name: L('금수', 'No Doubles'),
      build: () => Board.cross(7, 1),
      rules: const {StageRule.renju},
      boss: true,
      baseTarget: 750),
  // ── 11~20: 라이벌 2개 (감점 ×0.5) ──
  StageDef(
      number: 11,
      name: L('라이벌 둘', 'Two Rivals'),
      build: () => _square(8),
      rivalPerTurn: 2,
      strength: _weak,
      baseTarget: 240),
  StageDef(
      number: 12,
      name: L('좌우 연결', 'Wraparound'),
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.wrap},
      baseTarget: 380),
  StageDef(
      number: 13,
      name: L('리롤 없음', 'No Rerolls'),
      build: () => Board.cross(9, 2),
      rivalPerTurn: 2,
      rerolls: 0,
      baseTarget: 320),
  StageDef(
      number: 14,
      name: L('중력 둘', 'Double Gravity'),
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.gravity},
      baseTarget: 310),
  StageDef(
      number: 15,
      name: L('이끼 폭주', 'Moss Rush'),
      build: () => _withLocks(_square(8), const [(0, 0), (7, 4), (3, 7)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.moss},
      mossEvery: 2,
      boss: true,
      baseTarget: 170),
  StageDef(
      number: 16,
      name: L('큰 십자', 'Big Cross'),
      build: () => Board.cross(9, 1),
      rivalPerTurn: 2,
      baseTarget: 540),
  StageDef(
      number: 17,
      name: L('큰 도넛', 'Big Donut'),
      build: () => _donut(9, 3),
      rivalPerTurn: 2,
      baseTarget: 280),
  StageDef(
      number: 18,
      name: L('격자', 'Lattice'),
      build: () => _withLocks(_square(9), [
            for (final y in const [2, 4, 6])
              for (final x in const [2, 4, 6]) (x, y)
          ]),
      rivalPerTurn: 2,
      baseTarget: 250),
  StageDef(
      number: 19,
      name: L('포위', 'Surrounded'),
      build: () => _withRivals(
          _square(9), const [(4, 1), (1, 4), (7, 4), (4, 7), (2, 2), (6, 6)]),
      rivalPerTurn: 2,
      strength: _strong,
      baseTarget: 540),
  StageDef(
      number: 20,
      name: L('중력 금수', 'Strict Gravity'),
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.gravity, StageRule.renju},
      boss: true,
      baseTarget: 420),
  // ── 21~25: 라이벌 3개 (감점 ×0.35) ──
  StageDef(
      number: 21,
      name: L('라이벌 셋', 'Three Rivals'),
      build: () => _square(9),
      rivalPerTurn: 3,
      strength: _weak,
      baseTarget: 330),
  StageDef(
      number: 22,
      name: L('큰 좌우 연결', 'Big Wraparound'),
      build: () => _square(9),
      rivalPerTurn: 3,
      rules: const {StageRule.wrap},
      baseTarget: 460),
  StageDef(
      number: 23,
      name: L('도넛 셋', 'Donut Trio'),
      build: () => _donut(9, 3),
      rivalPerTurn: 3,
      baseTarget: 160),
  StageDef(
      number: 24,
      name: L('좁은 이끼', 'Mossy Shop'),
      build: () => _withLocks(_square(9), const [(0, 4), (8, 4)]),
      rivalPerTurn: 3,
      shopSize: 2,
      rules: const {StageRule.moss},
      baseTarget: 210),
  StageDef(
      number: 25,
      name: L('중력 셋', 'Triple Gravity'),
      build: () => _square(9),
      rivalPerTurn: 3,
      strength: _strong,
      rules: const {StageRule.gravity},
      boss: true,
      baseTarget: 480),
  // ── 26~30: 강한 라이벌 + 규칙 겹치기 ──
  StageDef(
      number: 26,
      name: L('팔각 판', 'Octagon'),
      build: () => _octagon(9),
      rivalPerTurn: 2,
      strength: _strong,
      baseTarget: 560),
  StageDef(
      number: 27,
      name: L('포위된 고리', 'Besieged Ring'),
      build: () => _withRivals(
          _square(9), const [(0, 2), (8, 2), (0, 6), (8, 6), (4, 0), (4, 8)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.wrap},
      baseTarget: 950),
  StageDef(
      number: 28,
      name: L('금수 도넛', 'Strict Donut'),
      build: () => _donut(9, 3),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.renju},
      baseTarget: 350),
  StageDef(
      number: 29,
      name: L('이끼 맨손', 'Bare-Handed Moss'),
      build: () => _withLocks(_square(9), const [(4, 0), (4, 8)]),
      rivalPerTurn: 3,
      strength: _strong,
      rerolls: 0,
      rules: const {StageRule.moss},
      baseTarget: 270),
  StageDef(
      number: 30,
      name: L('별밤 보스', 'Night Boss'),
      build: () => _withLocks(_square(9), const [(0, 0), (8, 0)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.gravity, StageRule.renju, StageRule.moss},
      mossEvery: 4,
      boss: true,
      baseTarget: 780),
  // ── 31~35 구름 섬: 황금 칸 · 따라쟁이 ──
  StageDef(
      number: 31,
      name: L('황금 칸', 'Gold Cells'),
      build: () =>
          _withGold(_square(7), const [(1, 1), (5, 1), (3, 3), (1, 5), (5, 5)]),
      rules: const {StageRule.gold},
      baseTarget: 3130),
  StageDef(
      number: 32,
      name: L('황금 십자', 'Golden Cross'),
      build: () => _withGold(
          Board.cross(9, 2), const [(4, 0), (0, 4), (4, 4), (8, 4), (4, 8)]),
      rivalPerTurn: 2,
      rules: const {StageRule.gold},
      baseTarget: 610),
  StageDef(
      number: 33,
      name: L('따라쟁이', 'Copycat'),
      build: () => _square(7),
      rules: const {StageRule.copycat},
      baseTarget: 8220),
  StageDef(
      number: 34,
      name: L('두 섬', 'Two Islands'),
      build: () => _withGold(
          Board.mask(const [
            '....#....',
            '....#....',
            '....#....',
            '.........',
            '....#....',
            '....#....',
            '....#....',
          ]),
          const [(4, 3)]),
      rivalPerTurn: 2,
      rules: const {StageRule.gold},
      baseTarget: 260),
  StageDef(
      number: 35,
      name: L('황금 쟁탈전', 'Gold Rush'),
      build: () => _withGold(_square(8), const [
            (2, 2),
            (5, 2),
            (3, 3),
            (4, 4),
            (2, 5),
            (5, 5),
          ]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.gold, StageRule.copycat},
      boss: true,
      baseTarget: 1130),
  // ── 36~40 산호 바다: 물살 · 위아래 연결 ──
  StageDef(
      number: 36,
      name: L('물살', 'Tide'),
      build: () => _square(7),
      rules: const {StageRule.tide},
      baseTarget: 2880),
  StageDef(
      number: 37,
      name: L('위아래 연결', 'Vertical Wrap'),
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.wrapY},
      baseTarget: 880),
  StageDef(
      number: 38,
      name: L('물고기 판', 'Fish'),
      build: () => Board.mask(const [
            '##...###.',
            '#.....#..',
            '.........',
            '.........',
            '.........',
            '#.....#..',
            '##...###.',
          ]),
      rivalPerTurn: 2,
      rules: const {StageRule.tide},
      eventEvery: 5,
      baseTarget: 270),
  StageDef(
      number: 39,
      name: L('지구본', 'Globe'),
      build: () => _square(8),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.wrap, StageRule.wrapY},
      baseTarget: 1250),
  StageDef(
      number: 40,
      name: L('소용돌이', 'Whirlpool'),
      build: () =>
          _withGold(_square(8), const [(1, 1), (6, 1), (3, 4), (1, 6), (6, 6)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.tide, StageRule.gold},
      eventEvery: 3,
      boss: true,
      baseTarget: 890),
  // ── 41~45 얼음 동굴: 녹는 얼음 ──
  StageDef(
      number: 41,
      name: L('녹는 얼음', 'Melting Ice'),
      build: () => _withLocks(_square(7), [
            for (var y = 2; y < 5; y++)
              for (var x = 2; x < 5; x++) (x, y)
          ]),
      rules: const {StageRule.melt},
      eventEvery: 2,
      baseTarget: 3710),
  StageDef(
      number: 42,
      name: L('얼음 기둥', 'Ice Pillars'),
      build: () => _withLocks(_square(8), [
            for (var y = 1; y < 7; y++)
              for (final x in const [2, 5]) (x, y)
          ]),
      rivalPerTurn: 2,
      rules: const {StageRule.melt},
      eventEvery: 2,
      baseTarget: 1000),
  StageDef(
      number: 43,
      name: L('눈꽃 판', 'Snowflake'),
      build: () => Board.mask(const [
            '.##...##.',
            '#.......#',
            '#.......#',
            '.........',
            '.........',
            '.........',
            '#.......#',
            '#.......#',
            '.##...##.',
          ]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.renju},
      baseTarget: 580),
  StageDef(
      number: 44,
      name: L('고드름', 'Icicles'),
      build: () => _withLocks(
          _square(8), const [(1, 3), (3, 4), (5, 3), (6, 5), (2, 6), (4, 6)]),
      rivalPerTurn: 2,
      rules: const {StageRule.gravity, StageRule.melt},
      eventEvery: 3,
      baseTarget: 720),
  StageDef(
      number: 45,
      name: L('얼어붙은 보물', 'Frozen Treasure'),
      build: () {
        const c = [
          (3, 3),
          (4, 3),
          (3, 4),
          (4, 4),
          (1, 1),
          (6, 1),
          (1, 6),
          (6, 6)
        ];
        return _withGold(_withLocks(_square(8), c), c);
      },
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.melt, StageRule.gold},
      eventEvery: 2,
      boss: true,
      baseTarget: 2140),
  // ── 46~50 용암 성: 습격 ──
  StageDef(
      number: 46,
      name: L('습격', 'Raid'),
      build: () => _square(7),
      rules: const {StageRule.raid},
      eventEvery: 3,
      baseTarget: 2520),
  StageDef(
      number: 47,
      name: L('용암 고리', 'Lava Ring'),
      build: () =>
          _withGold(_donut(9, 3), const [(4, 1), (1, 4), (7, 4), (4, 7)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.gold, StageRule.raid},
      eventEvery: 5,
      baseTarget: 440),
  StageDef(
      number: 48,
      name: L('맨손 결투', 'Bare-Handed Duel'),
      build: () => _square(7),
      strength: _strong,
      shopSize: 2,
      rerolls: 0,
      rules: const {StageRule.copycat},
      baseTarget: 10400),
  StageDef(
      number: 49,
      name: L('뒤집힌 바다', 'Upside-Down Sea'),
      build: () => _square(8),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.wrap, StageRule.wrapY, StageRule.tide},
      eventEvery: 3,
      baseTarget: 1920),
  StageDef(
      number: 50,
      name: L('최종 보스', 'Final Boss'),
      build: () => _withGold(
          _withLocks(
              _square(9), const [(4, 4), (0, 0), (8, 0), (0, 8), (8, 8)]),
          const [(4, 4), (2, 2), (6, 2), (2, 6), (6, 6)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {
        StageRule.gold,
        StageRule.melt,
        StageRule.raid,
        StageRule.renju
      },
      boss: true,
      baseTarget: 1380),
];

/// 스테이지별 상점 등급 확률 (T1, T2, T3, T4). 1·2·3은 기존 값, 그 뒤는 선형 보간.
const _oddsAnchors = <int, List<int>>{
  1: [72, 22, 6, 0],
  2: [55, 30, 12, 3],
  3: [42, 33, 18, 7],
  10: [36, 33, 20, 11],
  20: [32, 32, 23, 13],
  30: [28, 32, 25, 15],
  40: [24, 31, 27, 18],
  50: [20, 30, 29, 21],
};

List<int> tierOddsFor(int stage) {
  final keys = _oddsAnchors.keys.toList()..sort();
  if (_oddsAnchors.containsKey(stage)) return List.of(_oddsAnchors[stage]!);
  final hi = keys.firstWhere((k) => k > stage, orElse: () => keys.last);
  final lo = keys.lastWhere((k) => k < stage, orElse: () => keys.first);
  if (hi == lo) return List.of(_oddsAnchors[hi]!);
  final t = (stage - lo) / (hi - lo);
  final a = _oddsAnchors[lo]!, b = _oddsAnchors[hi]!;
  final o = [for (var k = 0; k < 4; k++) (a[k] + (b[k] - a[k]) * t).round()];
  o[0] += 100 - o.reduce((x, y) => x + y);
  return o;
}

/// 스테이지 시작 화면에 보여 줄 규칙 카드 하나.
class StageNote {
  const StageNote(this.title, this.desc, {this.isNew = false});
  final String title;
  final String desc;

  /// 이 스테이지에서 처음 나오는 요소.
  final bool isNew;
}

/// 이 스테이지의 특별한 점. 앞 스테이지에 없던 것은 isNew.
List<StageNote> stageNotes(StageDef d) {
  final before = stageDefs.where((s) => s.number < d.number);
  final notes = <StageNote>[];
  if (d.rivalPerTurn > 1) {
    notes.add(StageNote(
        L('라이벌이 한 턴에 ${d.rivalPerTurn}번',
            'Rival plays ${d.rivalPerTurn}× per turn'),
        L('대신 라이벌 줄 감점은 ×${d.rivalScale}만 받아요',
            'In return, rival rows only cost ×${d.rivalScale}'),
        isNew: !before.any((s) => s.rivalPerTurn >= d.rivalPerTurn)));
  }
  if (d.pointScale > 1) {
    notes.add(StageNote(
        L('판 배율 ×${d.pointScale}', 'Board bonus ×${d.pointScale}'),
        L('이 판의 모든 점수가 ${d.pointScale}배예요',
            'Every score on this board is ×${d.pointScale}'),
        isNew: !before.any((s) => s.pointScale >= d.pointScale)));
  }
  if (d.strength == RivalStrength.strong) {
    notes.add(StageNote(L('강한 라이벌', 'Strong Rival'),
        L('라이벌이 내 줄을 더 잘 막아요', 'The rival blocks you better'),
        isNew: !before.any((s) => s.strength == RivalStrength.strong)));
  }
  for (final r in d.rules) {
    notes.add(
        StageNote(r.label, r.desc(d), isNew: !before.any((s) => s.has(r))));
  }
  if (d.shopSize < 3) {
    notes.add(StageNote(
        L('좁은 상점', 'Tiny Shop'),
        L('상점에 돌이 ${d.shopSize}개만 나와요',
            'Only ${d.shopSize} stones in the shop'),
        isNew: !before.any((s) => s.shopSize < 3)));
  }
  if (d.rerolls == 0) {
    notes.add(StageNote(L('리롤 없음', 'No Rerolls'),
        L('나온 돌 중에서만 골라야 해요', 'You must pick from what you get'),
        isNew: !before.any((s) => s.rerolls == 0)));
  }
  // 새 요소를 앞에.
  notes.sort((a, b) => (b.isNew ? 1 : 0) - (a.isNew ? 1 : 0));
  return notes;
}
