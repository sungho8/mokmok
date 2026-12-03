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
}

extension StageRuleText on StageRule {
  String get label => switch (this) {
        StageRule.gravity => '중력',
        StageRule.moss => '이끼',
        StageRule.wrap => '좌우 연결',
        StageRule.renju => '금수',
      };

  String desc(StageDef d) => switch (this) {
        StageRule.gravity => '돌이 아래로 떨어져요',
        StageRule.moss => '${d.mossEvery}턴마다 잠긴 칸이 옆으로 번져요',
        StageRule.wrap => '왼쪽 끝과 오른쪽 끝이 이어져요',
        StageRule.renju => '한 수로 3목 두 줄을 동시에 만들 수 없어요',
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
  final bool boss;

  bool has(StageRule r) => rules.contains(r);

  /// 라이벌 줄 감점 배율. 라이벌이 한 턴에 여러 개 두면 줄어든다.
  double get rivalScale => switch (rivalPerTurn) {
        1 => 1.0,
        2 => 0.5,
        _ => 0.35,
      };

  String get scaleLabel => rivalScale == 1
      ? '감점 그대로'
      : '감점 ×${rivalScale.toString().replaceFirst(RegExp(r'\.?0+$'), '')}';

  String get shapeLabel => name;

  String get boardLabel {
    final b = build();
    return '${b.width}×${b.height} · ${b.playableCount}칸';
  }

  String get strengthLabel => switch (strength) {
        RivalStrength.weak => '약함',
        RivalStrength.normal => '보통',
        RivalStrength.strong => '강함',
      };

  /// 규칙·상점 차이를 한 줄로 (없으면 빈 문자열).
  String get featureLabel => [
        for (final r in rules) r.label,
        if (shopSize < 3) '상점 $shopSize칸',
        if (rerolls == 0) '리롤 없음',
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

/// 30스테이지. 한 스테이지에 새 요소 하나, 5의 배수는 보스.
/// 한 판에 내 수가 17~25번 정도 되도록 판 크기와 라이벌 수를 맞췄다.
/// 목표 점수는 tool/simulate.dart 로 잡음 (통과율이 서서히 떨어지게).
final List<StageDef> stageDefs = [
  // ── 1~5: 판 모양 익히기, 라이벌 1개 ──
  StageDef(
      number: 1,
      name: '기본 판',
      build: () => _square(6),
      strength: _weak,
      baseTarget: 150),
  StageDef(
      number: 2,
      name: '잠긴 칸',
      build: () =>
          _withLocks(_square(7), const [(1, 1), (5, 1), (1, 5), (5, 5)]),
      strength: _weak,
      baseTarget: 150),
  StageDef(
      number: 3, name: '십자 판', build: () => Board.cross(8, 2), baseTarget: 220),
  StageDef(
      number: 4,
      name: '선점된 판',
      build: () =>
          _withRivals(_square(7), const [(2, 2), (4, 2), (2, 4), (4, 4)]),
      baseTarget: 120),
  StageDef(
      number: 5,
      name: '중력',
      build: () => _square(7),
      rules: const {StageRule.gravity},
      boss: true,
      baseTarget: 240),
  // ── 6~10 ──
  StageDef(
      number: 6,
      name: '구멍 판',
      build: () => _withHoles(
          _square(7), const [(3, 2), (2, 3), (3, 3), (4, 3), (3, 4)]),
      baseTarget: 160),
  StageDef(
      number: 7,
      name: '좁은 상점',
      build: () => _square(7),
      shopSize: 2,
      baseTarget: 320),
  StageDef(
      number: 8,
      name: '이끼',
      build: () => _withLocks(_square(7), const [(0, 3), (6, 3)]),
      rules: const {StageRule.moss},
      baseTarget: 180),
  StageDef(number: 9, name: '마름모 판', build: () => _diamond(9), baseTarget: 220),
  StageDef(
      number: 10,
      name: '금수',
      build: () => Board.cross(7, 1),
      rules: const {StageRule.renju},
      boss: true,
      baseTarget: 330),
  // ── 11~20: 라이벌 2개 (감점 ×0.5) ──
  StageDef(
      number: 11,
      name: '라이벌 둘',
      build: () => _square(8),
      rivalPerTurn: 2,
      strength: _weak,
      baseTarget: 90),
  StageDef(
      number: 12,
      name: '좌우 연결',
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.wrap},
      baseTarget: 130),
  StageDef(
      number: 13,
      name: '리롤 없음',
      build: () => Board.cross(9, 2),
      rivalPerTurn: 2,
      rerolls: 0,
      baseTarget: 90),
  StageDef(
      number: 14,
      name: '중력 둘',
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.gravity},
      baseTarget: 90),
  StageDef(
      number: 15,
      name: '이끼 폭주',
      build: () => _withLocks(_square(8), const [(0, 0), (7, 4), (3, 7)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.moss},
      mossEvery: 2,
      boss: true,
      baseTarget: 70),
  StageDef(
      number: 16,
      name: '큰 십자',
      build: () => Board.cross(9, 1),
      rivalPerTurn: 2,
      baseTarget: 200),
  StageDef(
      number: 17,
      name: '큰 도넛',
      build: () => _donut(9, 3),
      rivalPerTurn: 2,
      baseTarget: 100),
  StageDef(
      number: 18,
      name: '격자',
      build: () => _withLocks(_square(9), [
            for (final y in const [2, 4, 6])
              for (final x in const [2, 4, 6]) (x, y)
          ]),
      rivalPerTurn: 2,
      baseTarget: 80),
  StageDef(
      number: 19,
      name: '포위',
      build: () => _withRivals(
          _square(9), const [(4, 1), (1, 4), (7, 4), (4, 7), (2, 2), (6, 6)]),
      rivalPerTurn: 2,
      strength: _strong,
      baseTarget: 170),
  StageDef(
      number: 20,
      name: '중력 금수',
      build: () => _square(8),
      rivalPerTurn: 2,
      rules: const {StageRule.gravity, StageRule.renju},
      boss: true,
      baseTarget: 120),
  // ── 21~25: 라이벌 3개 (감점 ×0.35) ──
  StageDef(
      number: 21,
      name: '라이벌 셋',
      build: () => _square(9),
      rivalPerTurn: 3,
      strength: _weak,
      baseTarget: 80),
  StageDef(
      number: 22,
      name: '큰 좌우 연결',
      build: () => _square(9),
      rivalPerTurn: 3,
      rules: const {StageRule.wrap},
      baseTarget: 100),
  StageDef(
      number: 23,
      name: '도넛 셋',
      build: () => _donut(9, 3),
      rivalPerTurn: 3,
      baseTarget: 50),
  StageDef(
      number: 24,
      name: '좁은 이끼',
      build: () => _withLocks(_square(9), const [(0, 4), (8, 4)]),
      rivalPerTurn: 3,
      shopSize: 2,
      rules: const {StageRule.moss},
      baseTarget: 70),
  StageDef(
      number: 25,
      name: '중력 셋',
      build: () => _square(9),
      rivalPerTurn: 3,
      strength: _strong,
      rules: const {StageRule.gravity},
      boss: true,
      baseTarget: 110),
  // ── 26~30: 강한 라이벌 + 규칙 겹치기 ──
  StageDef(
      number: 26,
      name: '팔각 판',
      build: () => _octagon(9),
      rivalPerTurn: 2,
      strength: _strong,
      baseTarget: 220),
  StageDef(
      number: 27,
      name: '포위된 고리',
      build: () => _withRivals(
          _square(9), const [(0, 2), (8, 2), (0, 6), (8, 6), (4, 0), (4, 8)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.wrap},
      baseTarget: 280),
  StageDef(
      number: 28,
      name: '금수 도넛',
      build: () => _donut(9, 3),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.renju},
      baseTarget: 130),
  StageDef(
      number: 29,
      name: '이끼 맨손',
      build: () => _withLocks(_square(9), const [(4, 0), (4, 8)]),
      rivalPerTurn: 3,
      strength: _strong,
      rerolls: 0,
      rules: const {StageRule.moss},
      baseTarget: 90),
  StageDef(
      number: 30,
      name: '최종 보스',
      build: () => _withLocks(_square(9), const [(0, 0), (8, 0)]),
      rivalPerTurn: 2,
      strength: _strong,
      rules: const {StageRule.gravity, StageRule.renju, StageRule.moss},
      mossEvery: 4,
      boss: true,
      baseTarget: 250),
];

/// 스테이지별 상점 등급 확률 (T1, T2, T3, T4). 1·2·3은 기존 값, 그 뒤는 선형 보간.
const _oddsAnchors = <int, List<int>>{
  1: [72, 22, 6, 0],
  2: [55, 30, 12, 3],
  3: [42, 33, 18, 7],
  10: [36, 33, 20, 11],
  20: [32, 32, 23, 13],
  30: [28, 32, 25, 15],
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
    notes.add(StageNote('라이벌이 한 턴에 ${d.rivalPerTurn}번',
        '대신 라이벌 줄 감점은 ×${d.rivalScale.toString().replaceFirst(RegExp(r'\.?0+$'), '')}만 받아요',
        isNew: !before.any((s) => s.rivalPerTurn >= d.rivalPerTurn)));
  }
  if (d.strength == RivalStrength.strong) {
    notes.add(StageNote('강한 라이벌', '라이벌이 내 줄을 더 잘 막아요',
        isNew: !before.any((s) => s.strength == RivalStrength.strong)));
  }
  for (final r in d.rules) {
    notes.add(
        StageNote(r.label, r.desc(d), isNew: !before.any((s) => s.has(r))));
  }
  if (d.shopSize < 3) {
    notes.add(StageNote('좁은 상점', '상점에 돌이 ${d.shopSize}개만 나와요',
        isNew: !before.any((s) => s.shopSize < 3)));
  }
  if (d.rerolls == 0) {
    notes.add(StageNote('리롤 없음', '나온 돌 중에서만 골라야 해요',
        isNew: !before.any((s) => s.rerolls == 0)));
  }
  // 새 요소를 앞에.
  notes.sort((a, b) => (b.isNew ? 1 : 0) - (a.isNew ? 1 : 0));
  return notes;
}
