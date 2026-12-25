/// 한국어 문구 → 번역. 위 줄 주석은 영어 문구.
/// 빠진 문구 더하기: dart run tool/l10n.dart ja
const jaWords = <String, String>{
  // {0}
  '{0}개': '{0}個',
  // Common
  '일반': 'コモン',
  // Rare
  '희귀': 'レア',
  // Art of Three
  '삼목의 미학': '三連の美学',
  // Rows
  'n목 특화': '連数特化',
  // 3-rows +3
  '3목 +3': '3連 +3',
  // Edge Artisan
  '가장자리 장인': 'ふちの職人',
  // Board
  '보드': 'ボード',
  // Rows touching the edge +3
  '가장자리에 닿은 줄 +3': 'ふちに触れた列 +3',
  // Crossroads
  '교차로': '交差点',
  // +6 per stone in 2+ rows
  '두 줄에 걸친 돌마다 +6': '2列にかかる石ごとに +6',
  // Diagonal Ace
  '사선의 달인': '斜めの達人',
  // Diagonal rows +4
  '대각선 줄 +4': '斜めの列 +4',
  // Mass Attack
  '물량 공세': '物量作戦',
  // Row
  '줄': '列',
  // +5 per row of yours
  '내 줄마다 +5': '自分の列ごとに +5',
  // Iron Wall
  '철벽': '鉄壁',
  // Rival
  '라이벌': 'ライバル',
  // Rival rows cost nothing
  '라이벌 줄 감점 없음': 'ライバルの列の減点なし',
  // Supplies
  '보급': '補給',
  // Instant
  '즉시': '即時',
  // +4 rerolls
  '리롤 +4': 'リロール +4',
  // Foundation
  '기초 공사': '基礎工事',
  // Rows with 1 or no specials ×3
  '특수 돌 1개 이하인 줄 ×3': '特殊石が1個以下の列 ×3',
  // Horizontal
  '가로 본능': '横の本能',
  // Horizontal rows +4
  '가로 줄 +4': '横の列 +4',
  // Vertical
  '세로 본능': '縦の本能',
  // Vertical rows +4
  '세로 줄 +4': '縦の列 +4',
  // Long Breath
  '긴 호흡': '長い呼吸',
  // Rows of 4+ get +4
  '4목 이상 +4': '4連以上 +4',
  // Opening Move
  '첫 수의 힘': '初手の力',
  // Timing
  '타이밍': 'タイミング',
  // Rows with your first 5 moves +4
  '첫 5수가 든 줄 +4': '最初の5手を含む列 +4',
  // Piggy Bank
  '저금통': '貯金箱',
  // Shop
  '상점': 'ショップ',
  // +15 per reroll left
  '남은 리롤마다 +15': '残りリロールごとに +15',
  // Barricade
  '바리케이드': 'バリケード',
  // Reserves 3 cells for you
  '빈칸 3곳을 내 전용으로': '空きマス3つを自分専用に',
  // Reinforcements
  '원군': '援軍',
  // Shop becomes Rares. +2 rerolls
  '상점을 희귀 돌로. 리롤 +2': 'ショップをレア石に。リロール +2',
  // Collector
  '수집가': 'コレクター',
  // Stone
  '돌': '石',
  // +2 per special in a row
  '줄의 특수 돌마다 +2': '列の特殊石ごとに +2',
  // Mirror
  '거울': '鏡',
  // +4 per rival row
  '라이벌 줄마다 +4': 'ライバルの列ごとに +4',
  // High Five
  '다섯 손가락': '五本指',
  // 5-rows +10
  '5목 +10': '5連 +10',
  // Lucky Pouch
  '행운의 주머니': '幸運の袋',
  // Rare and Legendary +10%
  '희귀·전설 돌 +10%p': 'レア・レジェンド石 +10%',
  // Long Welcome
  '장목 환영': '長連歓迎',
  // Rows of 6+ get +12
  '6목 이상 +12': '6連以上 +12',
  // First Strike
  '선제공격': '先制攻撃',
  // Turns 2 rival stones into yours
  '라이벌 돌 2개를 내 돌로': 'ライバルの石2個を自分の石に',
  // Pruning
  '가지치기': '枝切り',
  // +10 per rival row of 4+
  '라이벌 4목 이상마다 +10': 'ライバルの4連以上ごとに +10',
  // Master of Four
  '사목 장인': '四連の職人',
  // 4-rows ×3
  '4목 ×3': '4連 ×3',
  // Purist
  '오목 순혈': '五連純血',
  // 5-rows ×6. 3-rows score 0
  '5목 ×6. 3목은 0점': '5連 ×6。3連は0点',
  // Center Control
  '중앙 장악': '中央支配',
  // Rows through the center ×2
  '판 가운데를 지나는 줄 ×2': '盤の中央を通る列 ×2',
  // Endless Row
  '끝없는 줄': '終わらない列',
  // Rows of 6+ have ×5 base
  '6목 이상 기본 점수 ×5': '6連以上の基本点 ×5',
  // Ambush
  '기습': '奇襲',
  // Removes 3 rival stones
  '라이벌 돌 3개 제거': 'ライバルの石を3個除去',
  // Fancy Shop
  '고급 상점': '高級ショップ',
  // No more Common stones
  '일반 돌이 안 나옴': 'コモン石が出なくなる',
  // Amplifier
  '배율 증폭': '倍率増幅',
  // All stone multipliers +1
  '돌 배율 모두 +1': '石の倍率すべて +1',
  // Constellation
  '별자리': '星座',
  // +50 per stone in 3+ rows
  '세 줄에 걸친 돌마다 +50': '3列にかかる石ごとに +50',
  // Lady Luck
  '행운의 여신': '幸運の女神',
  // Shop becomes Dice and Coins. Always max
  '상점을 주사위·동전으로. 늘 최고': 'ショップをサイコロとコインに。常に最高',
  // Precision
  '정밀 타격': '精密打撃',
  // 5-rows ×3
  '5목 ×3': '5連 ×3',
  // Absorb Ward
  '흡수 결계': '吸収結界',
  // Gain 2× the rival rows' score
  '라이벌 줄 점수의 2배를 얻음': 'ライバルの列の点数の2倍を獲得',
  // Golden Ratio
  '황금 비율': '黄金比',
  // Rows with 2+ multipliers ×2
  '배율 2개 이상인 줄 ×2': '倍率が2個以上の列 ×2',
  // Time Travel
  '시간 여행': 'タイムトラベル',
  // Undoes the rival's last 3 moves
  '라이벌의 최근 3수 취소': 'ライバルの直近3手を取り消し',
  // Conquest
  '정복': '征服',
  // +3 per stone of yours
  '내 돌마다 +3': '自分の石ごとに +3',
  // Four Corners
  '네 귀퉁이': '四隅',
  // +20 per corner stone
  '구석의 내 돌마다 +20': '隅の自分の石ごとに +20',
  // Even Rule
  '짝수의 법칙': '偶数の法則',
  // Rows of 4 or 6 get +5
  '4목·6목 +5': '4連・6連 +5',
  // Fundamentals
  '기본기': '基本技',
  // +4 per Basic in a row
  '줄의 기본돌마다 +4': '列の基本石ごとに +4',
  // Big Family
  '대가족': '大家族',
  // +60 with 8+ rows
  '내 줄 8개 이상이면 +60': '自分の列が8本以上で +60',
  // Bounty
  '현상금': '賞金首',
  // +10 per rival stone taken
  '잡은 라이벌 돌마다 +10': '取ったライバルの石ごとに +10',
  // Matching Pairs
  '짝 맞추기': 'ペア合わせ',
  // +15 per matching pair
  '같은 특수 돌 2개마다 +15': '同じ特殊石2個ごとに +15',
  // All-Rounder
  '팔방미인': '八方美人',
  // +3 per kind of special
  '특수 돌 종류마다 +3': '特殊石の種類ごとに +3',
  // Compass
  '나침반': '羅針盤',
  // +60 with rows in all 4 directions
  '네 방향 줄이 다 있으면 +60': '4方向の列がそろうと +60',
  // Gilded Touch
  '황금 손길': '黄金の手',
  // Turns 2 cells to gold (×2)
  '빈칸 2곳을 황금 칸(×2)으로': '空きマス2つを金マス(×2)に',
  // Encore
  '앙코르': 'アンコール',
  // Your best row scores twice
  '가장 큰 줄을 한 번 더': '一番大きい列をもう一度',
  // Finale
  '피날레': 'フィナーレ',
  // Rows with your last 5 moves ×2
  '마지막 5수가 든 줄 ×2': '最後の5手を含む列 ×2',
  // Alchemy
  '연금술': '錬金術',
  // Turns 5 cells to gold (×2)
  '빈칸 5곳을 황금 칸(×2)으로': '空きマス5つを金マス(×2)に',
  // Truce
  '휴전': '休戦',
  // Rival skips 4 moves
  '라이벌이 4수 쉼': 'ライバルが4手休む',
  // All In
  '올인': 'オールイン',
  // Shop becomes Legendaries. No rerolls
  '상점을 전설 돌로. 리롤 0': 'ショップをレジェンド石に。リロール 0',
  // Rank {0}
  '{0}급': '{0}級',
  // {0}-row
  '{0}목': '{0}連',
  // Sibling
  '형제돌': '兄弟石',
  // Edge
  '가장자리': 'ふち',
  // Diagonal
  '사선': '斜め',
  // Gold Cell
  '황금 칸': '金マス',
  // Shield
  '방패돌': '盾石',
  // Curse
  '저주돌': '呪い石',
  // {0} many rivals
  '{0} 라이벌 여럿': '{0} ライバル複数',
  // Many rivals
  '라이벌 여럿': 'ライバル複数',
  // Island ×{0}
  '무인도돌 {0}개': '無人島石 {0}個',
  // Counter · blocked 3-rows: {0}
  '반격돌 · 라이벌 3목 막음 {0}번': '反撃石 · ライバルの3連を阻止 {0}回',
  // Shield · blocked rows: {0}
  '방패돌 · 막은 줄 {0}개': '盾石 · 防いだ列 {0}本',
  // Thief · stole a rival row
  '도둑돌 · 라이벌 줄 훔침': '泥棒石 · ライバルの列を奪取',
  // Greed · stones without a row: {0}
  '탐욕돌 · 줄에 못 낀 돌 {0}개': '強欲石 · 列に入れなかった石 {0}個',
  // Crossroads · stones in 2 rows: {0}
  '교차로 · 두 줄에 걸친 돌 {0}개': '交差点 · 2列にかかる石 {0}個',
  // Constellation · stones in 3 rows: {0}
  '별자리 · 세 줄에 걸친 돌 {0}개': '星座 · 3列にかかる石 {0}個',
  // Mass Attack · my rows: {0}
  '물량 공세 · 내 줄 {0}개': '物量作戦 · 自分の列 {0}本',
  // Mirror · rival rows: {0}
  '거울 · 라이벌 줄 {0}개': '鏡 · ライバルの列 {0}本',
  // Absorb Ward · rival rows
  '흡수 결계 · 라이벌 줄 점수': '吸収結界 · ライバルの列の点数',
  // Pruning · rival rows of 4+: {0}
  '가지치기 · 라이벌 4목 이상 {0}개': '枝切り · ライバルの4連以上 {0}本',
  // Piggy Bank · rerolls left: {0}
  '저금통 · 남은 리롤 {0}회': '貯金箱 · 残りリロール {0}回',
  // stones: {0}
  '내 돌 {0}개': '自分の石 {0}個',
  // corner stones: {0}
  '구석의 내 돌 {0}개': '隅の自分の石 {0}個',
  // my rows: {0}
  '내 줄 {0}개': '自分の列 {0}本',
  // captured: {0}
  '잡은 돌 {0}개': '取った石 {0}個',
  // pairs: {0}
  '같은 돌 {0}쌍': '同じ石 {0}組',
  // kinds: {0}
  '특수 돌 {0}종': '特殊石 {0}種',
  // all 4 directions
  '네 방향 모두': '4方向すべて',
  // best row again
  '가장 큰 줄 한 번 더': '一番大きい列をもう一度',
  // Gravity
  '중력': '重力',
  // Moss
  '이끼': 'コケ',
  // Wraparound
  '좌우 연결': '左右つながり',
  // No Doubles
  '금수': '禁じ手',
  // Copycat
  '따라쟁이': 'まねっこ',
  // Tide
  '물살': '潮流',
  // Vertical Wrap
  '위아래 연결': '上下つながり',
  // Melting Ice
  '녹는 얼음': 'とける氷',
  // Raid
  '습격': '襲撃',
  // Stones fall to the bottom
  '돌이 아래로 떨어져요': '石が下に落ちます',
  // Locked cells spread every {0} turns
  '{0}턴마다 잠긴 칸이 옆으로 번져요': '{0}ターンごとにロックマスが隣へ広がります',
  // The left and right edges connect
  '왼쪽 끝과 오른쪽 끝이 이어져요': '左端と右端がつながります',
  // One stone cannot complete two 3-rows at once
  '한 수로 3목 두 줄을 동시에 만들 수 없어요': '1手で3連を2列同時には作れません',
  // Rows through gold score ×2. So do rival rows
  '황금 칸을 지나는 줄은 ×2. 라이벌 줄도 ×2로 깎여요': '金マスを通る列は ×2。ライバルの列も ×2 で減点されます',
  // The rival plays on the cell opposite yours
  '라이벌이 내가 둔 곳의 정반대 칸에 둬요': 'ライバルがあなたの手の正反対のマスに打ちます',
  // Every {0} turns all stones drift one cell right
  '{0}턴마다 모든 돌이 오른쪽으로 한 칸 밀려요': '{0}ターンごとにすべての石が右へ1マス流されます',
  // The top and bottom edges connect
  '맨 위와 맨 아래가 이어져요': '一番上と一番下がつながります',
  // Every {0} turns one ice cell melts open
  '{0}턴마다 얼음이 하나씩 녹아 빈칸이 돼요': '{0}ターンごとに氷が1つとけて空きマスになります',
  // Every {0} turns you lose a Basic stone. Specials are safe
  '{0}턴마다 내 기본돌 하나를 빼앗겨요. 특수 돌은 안전해요': '{0}ターンごとに基本石を1個奪われます。特殊石は安全です',
  // {0}×{1} · {2} cells
  '{0}×{1} · {2}칸': '{0}×{1} · {2}マス',
  // Easy
  '약함': '弱い',
  // Normal
  '보통': '普通',
  // Hard
  '강함': '強い',
  // Shop: {0}
  '상점 {0}칸': 'ショップ {0}枠',
  // No Rerolls
  '리롤 없음': 'リロール0',
  // First Board
  '기본 판': '基本の盤',
  // Locked Cells
  '잠긴 칸': 'ロックマス',
  // Cross
  '십자 판': '十字の盤',
  // Head Start
  '선점된 판': '先手を取られた盤',
  // Holes
  '구멍 판': '穴あきの盤',
  // Tiny Shop
  '좁은 상점': 'せまいショップ',
  // Diamond
  '마름모 판': 'ひし形の盤',
  // Two Rivals
  '라이벌 둘': 'ライバル2人',
  // Double Gravity
  '중력 둘': '重力とライバル2人',
  // Moss Rush
  '이끼 폭주': 'コケ大発生',
  // Big Cross
  '큰 십자': '大きな十字',
  // Big Donut
  '큰 도넛': '大きなドーナツ',
  // Lattice
  '격자': '格子',
  // Surrounded
  '포위': '包囲',
  // Strict Gravity
  '중력 금수': '重力と禁じ手',
  // Three Rivals
  '라이벌 셋': 'ライバル3人',
  // Big Wraparound
  '큰 좌우 연결': '大きな左右つながり',
  // Donut Trio
  '도넛 셋': 'ドーナツと3人',
  // Mossy Shop
  '좁은 이끼': 'せまいコケ',
  // Triple Gravity
  '중력 셋': '重力とライバル3人',
  // Octagon
  '팔각 판': '八角の盤',
  // Besieged Ring
  '포위된 고리': '包囲された輪',
  // Strict Donut
  '금수 도넛': '禁じ手ドーナツ',
  // Bare-Handed Moss
  '이끼 맨손': 'コケと素手',
  // Night Boss
  '별밤 보스': '星夜のボス',
  // Golden Cross
  '황금 십자': '黄金の十字',
  // Two Islands
  '두 섬': '2つの島',
  // Gold Rush
  '황금 쟁탈전': '黄金争奪戦',
  // Fish
  '물고기 판': '魚の盤',
  // Globe
  '지구본': '地球儀',
  // Whirlpool
  '소용돌이': '渦巻き',
  // Ice Pillars
  '얼음 기둥': '氷の柱',
  // Snowflake
  '눈꽃 판': '雪の結晶',
  // Icicles
  '고드름': 'つらら',
  // Frozen Treasure
  '얼어붙은 보물': '凍った宝物',
  // Lava Ring
  '용암 고리': '溶岩の輪',
  // Bare-Handed Duel
  '맨손 결투': '素手の決闘',
  // Upside-Down Sea
  '뒤집힌 바다': '逆さまの海',
  // Final Boss
  '최종 보스': '最終ボス',
  // Rival plays {0}× per turn
  '라이벌이 한 턴에 {0}번': 'ライバルが1ターンに{0}回打つ',
  // In return, rival rows only cost ×{0}
  '대신 라이벌 줄 감점은 ×{0}만 받아요': 'そのかわりライバルの列の減点は ×{0} だけ',
  // Board bonus ×{0}
  '판 배율 ×{0}': '盤の倍率 ×{0}',
  // Every score on this board is ×{0}
  '이 판의 모든 점수가 {0}배예요': 'この盤ではすべての点数が{0}倍です',
  // Strong Rival
  '강한 라이벌': '強いライバル',
  // The rival blocks you better
  '라이벌이 내 줄을 더 잘 막아요': 'ライバルがあなたの列をよく防ぎます',
  // Only {0} stones in the shop
  '상점에 돌이 {0}개만 나와요': 'ショップに石が{0}個しか出ません',
  // You must pick from what you get
  '나온 돌 중에서만 골라야 해요': '出た石の中から選びます',
  // Basic
  '기본돌': '基本石',
  // No effect
  '효과 없음': '効果なし',
  // Twin
  '쌍돌': '双子石',
  // Places 2. Row +3 each
  '2개 연속. 각각 줄 +3': '2個連続。それぞれ列 +3',
  // Triplet
  '삼연돌': '三つ子石',
  // Places 3. Row +4 each
  '3개 연속. 각각 줄 +4': '3個連続。それぞれ列 +4',
  // Barrier
  '장벽돌': '壁石',
  // Reserves 2 nearby cells for you
  '옆 빈칸 2곳을 내 전용으로': '隣の空きマス2つを自分専用に',
  // Bomb
  '폭탄돌': '爆弾石',
  // Removes 1 nearby rival stone
  '옆 라이벌 돌 1개 제거': '隣のライバルの石を1個除去',
  // Bridge
  '다리돌': '橋石',
  // Fits locked cells. Row +5
  '잠긴 칸에도 놓임. 줄 +5': 'ロックマスにも置ける。列 +5',
  // Ghost
  '유령돌': '幽霊石',
  // Goes on top of a rival stone
  '라이벌 돌 위에 놓음': 'ライバルの石の上に置く',
  // Flip
  '뒤집기돌': '反転石',
  // Turns all nearby rivals into yours
  '옆 라이벌 돌을 모두 내 돌로': '隣のライバルの石をすべて自分の石に',
  // Three
  '삼목돌': '三連石',
  // 3-row +5
  '3목이면 +5': '3連なら +5',
  // Four
  '사목돌': '四連石',
  // 4-row ×3
  '4목이면 ×3': '4連なら ×3',
  // Double
  '배율돌': '倍率石',
  // Row ×2
  '줄 ×2': '列 ×2',
  // Five
  '오목돌': '五連石',
  // 5-row ×5
  '5목이면 ×5': '5連なら ×5',
  // Crown
  '왕관돌': '王冠石',
  // Row ×3
  '줄 ×3': '列 ×3',
  // Resonance
  '공명돌': '共鳴石',
  // ×n for its n rows
  '걸친 줄 수만큼 ×n': 'かかる列の数だけ ×n',
  // Wall Climber
  '벽타기돌': '壁登り石',
  // +2 per nearby wall
  '옆 벽 1개당 +2': '隣の壁1つにつき +2',
  // Cluster
  '군집돌': '群れ石',
  // +1 per nearby stone of yours
  '옆 내 돌 1개당 +1': '隣の自分の石1個につき +1',
  // Center
  '중심돌': '中心石',
  // ×3 in the center
  '판 가운데면 ×3': '盤の中央なら ×3',
  // Siege
  '포위돌': '包囲石',
  // +1 multiplier per nearby rival
  '옆 라이벌 1개당 배율 +1': '隣のライバル1個につき倍率 +1',
  // Loner
  '고독돌': '孤独石',
  // ×3 with 1 or no rivals nearby
  '옆 라이벌이 1개 이하면 ×3': '隣のライバルが1個以下なら ×3',
  // Corner
  '구석돌': '隅石',
  // ×8 in a corner
  '구석이면 ×8': '隅なら ×8',
  // Balance
  '경계돌': '均衡石',
  // ×4 if nearby stones differ by 1 or less
  '옆 내 돌·라이벌 차이 1 이하면 ×4': '隣の自分とライバルの差が1以下なら ×4',
  // Full House
  '만석돌': '満席石',
  // ×4 if fully surrounded by stones
  '옆 8칸이 다 차면 ×4': '周り8マスが埋まると ×4',
  // Enemy Camp
  '적진돌': '敵陣石',
  // ×6 with 5+ rivals nearby
  '옆 라이벌 5개 이상이면 ×6': '隣のライバルが5個以上なら ×6',
  // Island
  '무인도돌': '無人島石',
  // +50 with 1 or none of yours nearby
  '옆 내 돌이 1개 이하면 +50': '隣の自分の石が1個以下なら +50',
  // End
  '끝돌': '端石',
  // ×2 at the end of a row
  '줄 끝이면 ×2': '列の端なら ×2',
  // Heart
  '심장돌': '心臓石',
  // ×4 in the middle of a 3- or 5-row
  '3목·5목 한가운데면 ×4': '3連・5連の真ん中なら ×4',
  // Cross
  '십자돌': '十字石',
  // ×4 where a row and column meet
  '가로·세로 줄이 겹치면 ×4': '横と縦の列が重なると ×4',
  // Single
  '외줄돌': '一筋石',
  // ×4 if in exactly one row
  '한 줄에만 속하면 ×4': '1列だけに属すると ×4',
  // ×2 per Sibling in the row
  '같은 줄 형제돌마다 ×2': '同じ列の兄弟石ごとに ×2',
  // Wall to Wall
  '벽끝돌': '壁ぎわ石',
  // ×5 if both ends are walls
  '줄 양 끝이 벽이면 ×5': '列の両端が壁なら ×5',
  // Captive
  '포로돌': '捕虜石',
  // ×4 if both ends are rivals
  '줄 양 끝이 라이벌이면 ×4': '列の両端がライバルなら ×4',
  // Rainbow
  '무지개돌': '虹石',
  // +3 per special kind in the row
  '줄의 특수 돌 종류당 +3': '列の特殊石1種類につき +3',
  // Star
  '별돌': '星石',
  // ×8 if in rows in 3 directions
  '세 방향 줄에 속하면 ×8': '3方向の列に属すると ×8',
  // Perfect Five
  '완벽오목돌': '完全五連石',
  // ×10 in a 5-row with 3+ specials
  '특수 돌 3개 이상인 5목 ×10': '特殊石が3個以上の5連 ×10',
  // Vanguard
  '선봉돌': '先鋒石',
  // ×2 in the first 3 turns
  '첫 3턴 안에 두면 ×2': '最初の3ターン以内なら ×2',
  // Counter
  '반격돌': '反撃石',
  // +30 for blocking a rival 3-row
  '라이벌 3목을 막으면 +30': 'ライバルの3連を防ぐと +30',
  // Snowball
  '눈덩이돌': '雪だるま石',
  // +3 more each time you place one
  '둘 때마다 +3씩 커짐': '置くたびに +3 ずつ成長',
  // Patience
  '인내돌': '忍耐石',
  // ×4 after locking the shop 2 turns
  '상점을 2턴 잠갔다 두면 ×4': 'ショップを2ターン固定後に置くと ×4',
  // Comeback
  '역전돌': '逆転石',
  // ×4 if below the goal
  '목표에 못 미치면 ×4': '目標に届いていなければ ×4',
  // Last Train
  '막차돌': '終電石',
  // ×5 with 10 or fewer cells left
  '빈칸 10개 이하에 두면 ×5': '残り10マス以下で置くと ×5',
  // Decoy
  '미끼돌': 'おとり石',
  // Lures rivals. +2 per nearby rival
  '라이벌을 유인. 옆 라이벌당 +2': 'ライバルを誘う。隣のライバルごとに +2',
  // Blocked rival rows score 0. +20 each
  '막은 라이벌 줄 0점, 줄마다 +20': '防いだライバルの列は0点、列ごとに +20',
  // Absorb
  '흡수돌': '吸収石',
  // Turns 1 nearby rival into yours
  '옆 라이벌 돌 1개를 내 돌로': '隣のライバルの石1個を自分の石に',
  // Thief
  '도둑돌': '泥棒石',
  // Steals 8× the rival rows it blocks
  '막은 라이벌 줄의 8배 획득': '防いだライバルの列の8倍を獲得',
  // Nearby rival rows score 0. +1 multiplier each
  '옆 라이벌 줄 0점, 줄마다 배율 +1': '隣のライバルの列は0点、列ごとに倍率 +1',
  // Coin
  '동전돌': 'コイン石',
  // Half the time ×3, else 0
  '절반은 ×3, 절반은 0점': '半分は ×3、半分は0点',
  // Dice
  '주사위돌': 'サイコロ石',
  // Random ×1 to ×6
  '×1~×6 무작위': '×1~×6 ランダム',
  // Greed
  '탐욕돌': '強欲石',
  // Row ×3. −30 if in no row
  '줄 ×3. 줄이 없으면 −30': '列 ×3。列がなければ −30',
  // Time Bomb
  '시한폭탄돌': '時限爆弾石',
  // Clears all 8 neighbors in 4 turns
  '4턴 뒤 옆 8칸 제거': '4ターン後に周り8マスを除去',
  // Glass
  '유리돌': 'ガラス石',
  // Row ×5. No effect with 2+ rivals nearby
  '줄 ×5. 라이벌 2개와 닿으면 무효': '列 ×5。ライバル2個と接すると無効',
  // Seed
  '씨앗돌': '種石',
  // +1 every 3 turns
  '3턴마다 +1': '3ターンごとに +1',
  // Buddy
  '단짝돌': '相棒石',
  // +2 per nearby special of yours
  '옆 특수 돌 1개당 +2': '隣の特殊石1個につき +2',
  // Gift
  '선물돌': '贈り物石',
  // +2 rerolls
  '리롤 +2': 'リロール +2',
  // Picket
  '울타리돌': '柵石',
  // +3 per end touching a wall
  '줄 끝이 벽이면 한쪽당 +3': '列の端が壁なら片側につき +3',
  // Shove
  '밀치기돌': '押し出し石',
  // Pushes nearby rivals 1 cell
  '옆 라이벌 돌을 한 칸 밀어냄': '隣のライバルの石を1マス押し出す',
  // Symmetry
  '대칭돌': '対称石',
  // ×3 if the opposite cell is yours
  '정반대 칸도 내 돌이면 ×3': '正反対のマスも自分の石なら ×3',
  // Chain
  '사슬돌': '鎖石',
  // ×3 next to your last stone
  '앞 턴에 둔 돌 옆이면 ×3': '前のターンの石の隣なら ×3',
  // Keeper
  '유물돌': 'レリック石',
  // +2 per relic
  '유물 1개당 +2': 'レリック1個につき +2',
  // Revenge
  '복수돌': '復讐石',
  // ×3 if the rival has 4+ rows
  '라이벌 줄 4개 이상이면 ×3': 'ライバルの列が4本以上なら ×3',
  // Long Row
  '장목돌': '長連石',
  // ×5 in a row of 6+
  '6목 이상이면 ×5': '6連以上なら ×5',
  // Gear
  '톱니돌': '歯車石',
  // Triples + bonuses in its row
  '줄의 + 점수 3배': '列の + 点数を3倍',
  // Polish
  '세공돌': '細工石',
  // Turns 2 nearby Commons into Doubles
  '옆 일반 돌 2개를 배율돌로': '隣のコモン石2個を倍率石に',
  // Last Stand
  '배수진돌': '背水石',
  // ×3 with no rerolls left
  '리롤을 다 쓰면 ×3': 'リロールを使い切ると ×3',
  // Dragon
  '용돌': '竜石',
  // ×n for a row of n (4+)
  '4목부터 줄 길이만큼 ×n': '4連から列の長さだけ ×n',
  // Meteor
  '운석돌': '隕石',
  // Removes all rivals in its row
  '같은 가로줄 라이벌 모두 제거': '同じ横列のライバルをすべて除去',
  // MokMok
  '목목': 'MokMok',
  //  · {0}-day streak
  ' · {0}일 연속': ' · {0}日連続',
  // MokMok Daily
  '목목 오늘의 판': 'MokMok 今日の盤',
  // {0} pts
  '{0}점': '{0}点',
  // Back
  '뒤로': '戻る',
  // Collection
  '컬렉션': 'コレクション',
  // Relics
  '유물': 'レリック',
  // In {0}
  '{0}판 뒤': 'あと{0}回',
  // Runs left to unlock: {0}
  '{0}판을 더 끝내면 열려요': 'あと{0}回プレイすると開きます',
  // Pick it in a run to collect it
  '판에서 고르면 모여요': '対局中に選ぶと集まります',
  // Not used yet
  '아직 안 써 봤어요': 'まだ使っていません',
  // Used {0}×
  '{0}번 사용': '{0}回使用',
  // Rival is playing…
  '라이벌이 두는 중…': 'ライバルが打っています…',
  // Rival stone
  '라이벌 돌': 'ライバルの石',
  // Rival rows are subtracted from your score
  '라이벌 줄에 들어가면 그만큼 감점돼요': 'ライバルの列に入ると、その分減点されます',
  // No row yet
  '아직 줄 없음': 'まだ列なし',
  // {0}-row {1}
  '{0}목 {1}점': '{0}連 {1}点',
  // Effect
  '효과 ': '効果 ',
  // Paused
  '일시정지': '一時停止',
  // Daily #{0}
  '오늘의 판 #{0}': '今日の盤 #{0}',
  // Stage {0}
  '스테이지 {0}': 'ステージ {0}',
  // Relic in {0}
  '유물까지 {0}수': 'レリック{0}手後',
  // {0} rules
  '규칙 {0}개': 'ルール{0}つ',
  // Cells left {0}
  '남은 칸 {0}': '残り{0}',
  // No cell triggers this right now
  '지금은 바로 효과가 나는 칸이 없어요': '今すぐ効果が出るマスはありません',
  //   {0} more to place
  '  {0}개 더 두기': '  あと{0}個置く',
  // Instant points
  '바로 붙는 점수': 'すぐ入る点数',
  // Condition met
  '조건 맞는 칸': '条件に合うマス',
  // Shop held
  '상점 잠김': 'ショップ固定中',
  // Hold shop
  '상점 잠금': 'ショップ固定',
  // Reroll
  '리롤': 'リロール',
  // None on this stage
  '이 스테이지는 없음': 'このステージはなし',
  // {0} left
  '{0}회 남음': '残り{0}回',
  // Leaving ends this run.
  '홈으로 나가면 이번 판은 끝나요.': 'ホームに戻るとこの対局は終わります。',
  // Continue
  '계속하기': '続ける',
  // Home
  '홈으로': 'ホームへ',
  // My relics
  '보유 유물': '所持レリック',
  // Pick a relic every 5 moves. Moves 5, 15, 25 are common; 10, 20, 30 are rare.
  '5수마다 유물을 골라요. 5·15·25수는 일반, 10·20·30수는 희귀.':
      '5手ごとにレリックを選びます。5・15・25手はコモン、10・20・30手はレア。',
  // Rival rests
  '라이벌 휴식': 'ライバル休み',
  // Rival turn ×{0}
  '라이벌 차례 ×{0}': 'ライバルの番 ×{0}',
  // Rival turn
  '라이벌 차례': 'ライバルの番',
  // The tide moved the stones
  '물살에 돌이 밀렸어요': '潮で石が流されました',
  // An ice cell melted
  '얼음이 하나 녹았어요': '氷が1つとけました',
  // You lost a stone
  '내 돌 하나를 빼앗겼어요': '自分の石を1個奪われました',
  // The moss spread
  '이끼가 번졌어요': 'コケが広がりました',
  // Got {0}
  '{0} 획득': '{0} 獲得',
  // Goal {0}
  '목표 {0}': '目標 {0}',
  // Clear stage {0} to unlock
  '스테이지 {0}{1} 깨면 열려요': 'ステージ{0}をクリアすると開きます',
  // Five-in-a-row roguelike
  '오목 퍼즐 로그라이크': '五目並べローグライク',
  // Stage {0} {1}
  '스테이지 {0} {1}': 'ステージ {0} {1}',
  // , locked
  ', 잠김': '、ロック中',
  // , stars: {0}
  ', 별 {0}개': '、星{0}個',
  // Sound off
  '소리 끄기': '音をオフ',
  // Sound on
  '소리 켜기': '音をオン',
  // Vibration off
  '진동 끄기': '振動をオフ',
  // Vibration on
  '진동 켜기': '振動をオン',
  // How to play
  '게임 방법': '遊び方',
  // Settings
  '설정': '設定',
  // Sound
  '소리': 'サウンド',
  // Vibration
  '진동': '振動',
  // Back to my stage
  '내 위치로': '自分の位置へ',
  // Goal {0}
  '목표 {0}점': '目標 {0}点',
  // Replay
  '다시 도전': '再挑戦',
  // Play
  '도전': '挑戦',
  // OK
  '확인': 'OK',
  // My record
  '내 기록': '自分の記録',
  // Rank
  '급수': '級',
  // Stages cleared
  '깬 스테이지': 'クリアしたステージ',
  // Stars
  '모은 별': '集めた星',
  // Best score
  '최고 점수': '最高点',
  // Stones unlocked
  '해금한 돌': '解放した石',
  // Runs cleared
  '통과한 판': 'クリア回数',
  // Play history
  '플레이 기록 보기': 'プレイ記録を見る',
  // Practice
  '연습': '練習',
  // Today's result is already saved
  '오늘 기록은 이미 남았어요. 마음껏 두세요': '今日の記録は保存済みです。自由にどうぞ',
  // Same board for everyone
  '모두 같은 판': 'みんな同じ盤',
  // Same stones, same rival. Only your first run counts
  '돌과 라이벌까지 모두 같아요. 첫 판만 기록돼요': '石もライバルもみんな同じ。記録は最初の1回だけです',
  // Goal
  '목표 점수': '目標点',
  // My best {0}
  '내 최고 {0}점': '自己ベスト {0}点',
  // Board
  '판': '盤',
  // {0} {1}
  '{0}명 · {1}': '{0}人 · {1}',
  // {0}
  '{0}칸': '{0}枠',
  // None
  '없음': 'なし',
  // {0}
  '{0}회': '{0}回',
  // Rule
  '규칙': 'ルール',
  // Start
  '시작': 'スタート',
  // Share your play history?
  '플레이 기록을 보내 주실래요?': 'プレイ記録を送ってもらえますか？',
  // To improve the game, we send the developer your stages, scores, move counts, start and play times, whether you skipped the scoring, and what you tapped afterwards.\n\nNo name or contact details, only an anonymous ID. You can turn this off anytime in My record > Play history.
  '게임을 고치는 데 쓰려고 스테이지, 점수, 둔 수, 시작 시각과 판 시간, 정산을 건너뛰었는지, 끝난 뒤 누른 버튼을 개발자에게 보내요.\n\n이름과 연락처는 보내지 않고 익명 번호로만 구분해요. 내 기록 > 플레이 기록에서 언제든 끌 수 있어요.':
      'ゲームの改善のため、ステージ、点数、手数、開始時刻とプレイ時間、精算をスキップしたか、終了後に押したボタンを開発者に送ります。\n\n名前や連絡先は送らず、匿名の番号だけで区別します。自分の記録 > プレイ記録 からいつでもオフにできます。',
  // No thanks
  '안 보낼래요': '送らない',
  // Share
  '보내기': '送る',
  // {0}s
  '{0}초': '{0}秒',
  // {0}m {1}s
  '{0}분 {1}초': '{0}分{1}秒',
  // Built without a server key.
  '서버 키 없이 빌드한 앱이에요.': 'サーバーキーなしでビルドされたアプリです。',
  // No access. Add a document with this ID to the admins collection in Firestore, then reload.
  '볼 권한이 없어요. Firestore의 admins 컬렉션에 아래 번호로 문서를 만들고 다시 불러오세요.':
      '閲覧権限がありません。Firestoreのadminsコレクションに下の番号でドキュメントを作り、再読み込みしてください。',
  // Couldn't load the history.
  '기록을 못 불러왔어요.': '記録を読み込めませんでした。',
  // Play history
  '플레이 기록': 'プレイ記録',
  // Reload
  '다시 불러오기': '再読み込み',
  // Everyone
  '모두': '全員',
  // This device
  '이 기기': 'この端末',
  // Nothing yet. Play a game to see it here.
  '아직 기록이 없어요. 한 판 두면 여기에 쌓여요.': 'まだ記録がありません。1回遊ぶとここにたまります。',
  // Delete shared history?
  '보낸 기록을 지울까요?': '送った記録を削除しますか？',
  // This removes all your play history from the server and stops sharing. It cannot be undone.
  '서버에 있는 내 플레이 기록을 모두 지우고 보내기를 꺼요. 되돌릴 수 없어요.':
      'サーバーにある自分のプレイ記録をすべて削除し、送信をオフにします。元に戻せません。',
  // Cancel
  '취소': 'キャンセル',
  // Delete
  '지우기': '削除',
  // Shared history deleted.
  '보낸 기록을 지웠어요.': '送った記録を削除しました。',
  // Couldn't delete. Try again soon.
  '못 지웠어요. 잠시 뒤 다시 해 주세요.': '削除できませんでした。しばらくしてからもう一度お試しください。',
  // Delete shared history
  '보낸 기록 지우기': '送った記録を削除',
  // Share with the developer
  '개발자에게 기록 보내기': '開発者に記録を送る',
  // Sent with an anonymous ID only.
  '이름 없이 익명 번호로만 보내요.': '名前なしで、匿名の番号だけを送ります。',
  // Players
  '사람': '人数',
  // {0}
  '{0}명': '{0}人',
  // Games
  '판 수': 'プレイ回数',
  // {0}
  '{0}판': '{0}回',
  // Game length (median)
  '한 판 시간 (중앙값)': '1回の時間（中央値）',
  // My moves (median)
  '내 수 (중앙값)': '自分の手数（中央値）',
  // Left unfinished
  '두다 만 판': '途中でやめた回',
  // Skipped scoring
  '정산 건너뜀': '精算をスキップ',
  // Played again within 10 min
  '10분 안에 한 판 더': '10分以内にもう1回',
  // By stage
  '스테이지별': 'ステージ別',
  // Recent games
  '최근 판': '最近のプレイ',
  // Stage {0} · {1} games
  '스테이지 {0} · {1}판': 'ステージ {0} · {1}回',
  // {0} unfinished
  '두다 맒 {0}': '途中 {0}',
  // Practice #{0}
  '연습 #{0}': '練習 #{0}',
  // Quit
  '그만둠': '中断',
  // Closed mid-game
  '두다가 닫음': '途中で終了',
  // Playing
  '두는 중': '対局中',
  // P{0}
  '{0}번': '{0}番',
  // {0} moves
  '{0}수': '{0}手',
  // rival {0}
  '라이벌 {0}': 'ライバル {0}',
  // skipped at {0}
  '정산 {0}에 건너뜀': '精算 {0}でスキップ',
  // scoring {0}
  '정산 {0}': '精算 {0}',
  // then next stage
  '다음 스테이지로': '次のステージへ',
  // then retry
  '다시 하기': 'もう一度',
  // Bonus
  '보너스': 'ボーナス',
  // Base score
  '기본 점수': '基本点',
  // ×{0} Board bonus
  '×{0} 판 배율': '×{0} 盤の倍率',
  // Daily · Scoring
  '오늘의 판 · 정산': '今日の盤 · 精算',
  // Stage {0} · Scoring
  '스테이지 {0} · 정산': 'ステージ {0} · 精算',
  // Tap to skip
  '화면을 누르면 건너뛰어요': 'タップでスキップ',
  // Total
  '합계  ': '合計  ',
  //   / {0}
  '  / 목표 {0}': '  / 目標 {0}',
  // Rival rows
  '라이벌 감점': 'ライバルの減点',
  // My rows
  '내 줄': '自分の列',
  // Combo {0}
  '콤보 {0}': 'コンボ {0}',
  // Rows: {0}
  '{0}줄': '{0}列',
  // Stage {0} clear
  '스테이지 {0} 클리어': 'ステージ {0} クリア',
  // {0} to ★★★
  '★★★까지 {0}점': '★★★まで {0}点',
  // Daily practice · not recorded
  '오늘의 판 연습 · 기록되지 않아요': '今日の盤の練習 · 記録されません',
  // Practice again
  '한 번 더 연습': 'もう一度練習',
  // Practice
  '연습으로 다시': '練習でもう一度',
  // Replay score
  '정산 다시 보기': '精算をもう一度見る',
  // So close!
  '아깝다!': '惜しい！',
  // Not quite
  '아쉬워요': 'あと少し',
  // short
  '점 차': '点差',
  // Mine {0}
  '{0} 내 점수': '{0} 自分',
  // Biggest hit: rival {0}
  '가장 크게 깎은 라이벌 {0}': '最大の減点はライバルの{0}',
  // \nBlocking it would have cleared
  '\n이것만 막았어도 통과': '\nこれを防げばクリアでした',
  // {0} → {1}! Goals are higher now
  '{0} → {1} 승급! 목표 점수가 올라가요': '{0} → {1} 昇級！目標点が上がります',
  // Stage {0} unlocked
  '스테이지 {0}이 열렸어요': 'ステージ {0} が開きました',
  // New star record! {0} → {1}
  '별 기록 갱신! {0}개 → {1}개': '星の記録更新！{0}個 → {1}個',
  // {0} new stones!
  '새 돌 {0}종 해금!': '新しい石 {0}種を解放！',
  // Play stage {0}
  '스테이지 {0} 도전': 'ステージ {0} に挑戦',
  // Play again at {0}
  '{0}로 다시 도전': '{0}で再挑戦',
  // Try again
  '바로 다시 하기': 'もう一度挑戦',
  // Replay for more stars
  '다시 하고 별 더 모으기': 'もう一度で星を増やす',
  // Bonus · {0}
  '보너스 · {0}': 'ボーナス · {0}',
  // Rival rows: {0}
  '라이벌 줄 {0}개 감점': 'ライバルの列 {0}本の減点',
  // Total
  '합계': '合計',
  // Hi, I'm Mok! Tap the glowing cell to place a stone.
  '안녕, 난 목목이야! 반짝이는 칸을 눌러 돌을 놓아 봐.': 'やあ、ぼくモクモク！光るマスを押して石を置いてみて。',
  // Nice! Now start a row. One more next to it.
  '좋아! 한 줄로 이어 볼까? 옆에 하나 더.': 'いいね！一列につなげてみよう。隣にもう1個。',
  // Three in a row makes a line and scores. Finish it!
  '세 개가 이어지면 줄이 돼서 점수가 나. 완성해 봐!': '3つつながると列になって点が入るよ。完成させよう！',
  // Special stones boost a line. Make four with the ×2 stone.
  '특수 돌은 줄 점수를 키워 줘. ×2 돌로 4목을 만들어 봐.': '特殊石は列の点数を伸ばすよ。×2 の石で4連を作ってみて。',
  // Uh-oh, the rival made a line. It's subtracted from your score. Block it before it grows!
  '앗, 라이벌도 줄을 만들었어. 라이벌 줄은 내 점수에서 빠져. 더 길어지기 전에 막자!':
      'あっ、ライバルも列を作ったよ。ライバルの列はきみの点数から引かれるんだ。長くなる前に防ごう！',
  // Great! When the board fills up, scores are tallied. Beat the goal to clear it. Ready for a real board?
  '잘했어! 판이 가득 차면 정산해서, 목표 점수를 넘기면 통과야. 이제 진짜 판으로 가자!':
      '上手！盤が埋まったら精算して、目標点を超えればクリア。さあ、本番の盤へ行こう！',
  // Skip
  '건너뛰기': 'スキップ',
  // Score
  '점수 ': '点数 ',
  // Place this stone
  '이 돌을 놓아요': 'この石を置きます',
  // Let's play
  '시작하기': '始める',
  // Fine
  '고급': 'アンコモン',
  // Legend
  '전설': 'レジェンド',
  // Privacy policy
  '개인정보처리방침': 'プライバシーポリシー',
  // Support
  '문의하기': 'お問い合わせ',
  // Licenses
  '오픈소스': 'オープンソース',
  // Delete my server data
  '서버 기록 모두 삭제': 'サーバーの記録をすべて削除',
  // This deletes your ranking name and scores, shared play history and anonymous account. It cannot be undone.
  '랭킹 닉네임·점수, 보낸 플레이 기록, 익명 계정을 지워요. 되돌릴 수 없어요.':
      'ランキングのニックネームと点数、送ったプレイ記録、匿名アカウントを削除します。元に戻せません。',
  // Delete all
  '모두 삭제': 'すべて削除',
  // Everything was deleted
  '모두 지웠어요': 'すべて削除しました',
  // Could not delete. Check your connection
  '지우지 못했어요. 연결을 확인해 주세요': '削除できませんでした。接続を確認してください',
  // Retry
  '다시 시도': '再試行',
  // Share result
  '결과 공유하기': '結果をシェア',
  // Copied. Paste it anywhere
  '복사했어요. 원하는 곳에 붙여넣으세요': 'コピーしました。好きな場所に貼り付けてください',
  // Could not share
  '공유하지 못했어요': 'シェアできませんでした',
  // Share
  '공유하기': 'シェア',
  // Copy as text
  '글로 복사하기': 'テキストでコピー',
  // {0}-day streak
  '{0}일 연속': '{0}日連続',
  // Use 2–10 characters
  '2~10글자로 적어 주세요': '2~10文字で入力してください',
  // Letters and numbers only
  '글자와 숫자만 쓸 수 있어요': '文字と数字だけ使えます',
  // Please choose another name
  '쓸 수 없는 말이 들어 있어요': '使えない言葉が入っています',
  // Today's ranking
  '오늘의 랭킹': '今日のランキング',
  // #{1} of {0}
  '{0}명 중 {1}등': '{0}人中 {1}位',
  // Players: {0}
  '{0}명 참여': '{0}人参加',
  // Could not reach the ranking
  '랭킹에 연결하지 못했어요': 'ランキングに接続できませんでした',
  // No one yet. Be the first!
  '아직 아무도 없어요. 첫 번째가 되어 보세요!': 'まだ誰もいません。最初の1人になろう！',
  // Nickname
  '닉네임': 'ニックネーム',
  // Join
  '올리기': '登録',
  // Your nickname, score and stars become public. Later scores are posted automatically.
  '닉네임·점수·별이 모두에게 공개돼요. 다음부터는 저절로 올라가요.':
      'ニックネーム・点数・星が全員に公開されます。次回からは自動で登録されます。',
  // Hidden name
  '숨긴 닉네임': '非表示のニックネーム',
  // Report or hide
  '신고·숨기기': '報告・非表示',
  // Report name
  '닉네임 신고': 'ニックネームを報告',
  // Hide this player
  '이 사용자 숨기기': 'このユーザーを非表示',
  // Pick up where you left off
  '두다 만 판이 있어요': '途中の盤があります',
  // One shared board a day
  '모두 같은 판 · 하루 한 번': 'みんな同じ盤 · 1日1回',
  // Result
  '결과': '結果',
  // Resume
  '이어서': '続きから',
  // {0}-day streak · best {1}
  '{0}일 연속 · 최고 {1}일': '{0}日連続 · 最高 {1}日',
  // Next board in {0}h {1}m
  '다음 판까지 {0}시간 {1}분': '次の盤まで {0}時間{1}分',
  // Play again for practice
  '연습으로 다시 두기': '練習でもう一度打つ',
  // {0} relic
  '{0} 유물': '{0}レリック',
  // Move {0}
  '{0}수 달성': '{0}手達成',
  // Choose a relic
  '유물을 하나 고르세요': 'レリックを1つ選んでください',
  // Lasts until this run ends.
  '이번 판이 끝날 때까지 적용돼요.': 'この対局が終わるまで続きます。',
  // Pick
  '선택': '選ぶ',
  // New
  '새 유물': 'NEW',
  // Sprout Field
  '새싹 들판': '若葉の野原',
  // Mossy Woods
  '이끼 숲': 'コケの森',
  // Misty Lake
  '안개 호수': '霧の湖',
  // Maple Valley
  '단풍 골짜기': '紅葉の谷',
  // Sunset Desert
  '노을 사막': '夕焼けの砂漠',
  // Starry Peak
  '별밤 봉우리': '星夜の峰',
  // Cloud Isle
  '구름 섬': '雲の島',
  // Coral Sea
  '산호 바다': 'サンゴの海',
  // Ice Cave
  '얼음 동굴': '氷の洞窟',
  // Lava Keep
  '용암 성': '溶岩の城',
  // Any row
  '모든 줄': 'すべての列',
  // Conditional
  '조건부': '条件つき',
  // 3-rows
  '3목 조건': '3連の条件',
  // 4-rows
  '4목 조건': '4連の条件',
  // 5-rows
  '5목 조건': '5連の条件',
  // Places 2
  '한 번에 2개': '一度に2個',
  // Places 3
  '한 번에 3개': '一度に3個',
  // Rival stones
  '라이벌 돌 조건': 'ライバルの石の条件',
  // Close
  '닫기': '閉じる',
  // Tap outside to close
  '바깥을 탭하면 닫혀요': '外側をタップすると閉じます',
  // Pick this stone
  '이 돌 고르기': 'この石を選ぶ',
};
