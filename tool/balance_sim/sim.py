"""Quick Python port of the MokMok core rules to tune stage targets before Dart is available."""
import random, statistics, sys

DIRS = [(1, 0), (0, 1), (1, 1), (1, -1)]
HOLE, EMPTY, MINE, RIVAL, LOCK = 0, 1, 2, 3, 4


def make_board(w, h, holes=(), locks=()):
    cells = [[EMPTY] * w for _ in range(h)]
    for x, y in holes:
        cells[y][x] = HOLE
    for x, y in locks:
        cells[y][x] = LOCK
    return cells


def cross7():
    holes = [(x, y) for x in range(7) for y in range(7) if (x < 2 or x > 4) and (y < 2 or y > 4)]
    return make_board(7, 7, holes)


def inside(b, x, y):
    return 0 <= y < len(b) and 0 <= x < len(b[0])


def lines(b, owner):
    res = []
    h, w = len(b), len(b[0])
    for dx, dy in DIRS:
        for y in range(h):
            for x in range(w):
                if b[y][x] != owner:
                    continue
                px, py = x - dx, y - dy
                if inside(b, px, py) and b[py][px] == owner:
                    continue
                run = []
                cx, cy = x, y
                while inside(b, cx, cy) and b[cy][cx] == owner:
                    run.append((cx, cy))
                    cx += dx
                    cy += dy
                if len(run) >= 3:
                    res.append(run)
    return res


def base(n):
    return 10 if n == 5 else n


def neighbors(b, x, y):
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if dx or dy:
                yield x + dx, y + dy


def line_score(b, run, kinds, relics):
    n = len(run)
    if 'purist' in relics:
        if n != 5:
            return 0
    add = 0
    mult = 1
    sib = 0
    for (x, y) in run:
        k = kinds.get((x, y), 'basic')
        if k == 'three' and n == 3: add += 3
        if k == 'four' and n == 4: add += 4
        if k == 'mult': mult *= 2
        if k == 'five' and n == 5: mult *= 3
        if k == 'siege':
            c = sum(1 for nx, ny in neighbors(b, x, y) if inside(b, nx, ny) and b[ny][nx] == RIVAL)
            mult *= (1 + c)
        if k == 'sibling': sib += 1
    mult *= 2 ** sib
    if 'aesthete' in relics and n == 3: add += 3
    if 'four' in relics and n == 4: mult *= 2
    if 'purist' in relics and n == 5: mult *= 3
    return (base(n) + add) * mult


def round_score(b, kinds, relics):
    mine = sum(line_score(b, r, kinds, relics) for r in lines(b, MINE))
    riv = sum(base(len(r)) for r in lines(b, RIVAL))
    return mine - riv, mine, riv


def empties(b):
    return [(x, y) for y in range(len(b)) for x in range(len(b[0])) if b[y][x] == EMPTY]


def run_len(b, x, y, dx, dy, owner):
    n = 1
    opens = 0
    for s in (1, -1):
        cx, cy = x + dx * s, y + dy * s
        while inside(b, cx, cy) and b[cy][cx] == owner:
            n += 1
            cx += dx * s
            cy += dy * s
        if inside(b, cx, cy) and b[cy][cx] == EMPTY:
            opens += 1
    return n, opens


def w(n, opens):
    if n >= 5: return 5000 if n == 5 else 300
    if n == 4: return 900 if opens else 400
    if n == 3: return 200 + 80 * opens
    if n == 2: return 20 + 15 * opens
    return 2 * opens


def eval_cell(b, x, y, me, opp, att, dfn):
    s = 0
    for dx, dy in DIRS:
        n, o = run_len(b, x, y, dx, dy, me)
        s += w(n, o) * att
        n2, o2 = run_len(b, x, y, dx, dy, opp)
        s += w(n2, o2) * dfn
    return s


def rival_move(b, rng, strength):
    cells = empties(b)
    if not cells: return None
    scored = []
    for (x, y) in cells:
        att, dfn = (0.6, 1.0) if strength == 'weak' else (1.0, 1.1)
        v = eval_cell(b, x, y, RIVAL, MINE, att, dfn)
        noise = rng.random() * (300 if strength == 'weak' else 60)
        scored.append((v + noise, x, y))
    scored.sort(reverse=True)
    return scored[0][1:]


TIERS = {
    'basic': 1, 'double': 1, 'three': 1,
    'four': 2, 'bomb': 2, 'siege': 2, 'sibling': 2,
    'mult': 3, 'five': 3,
}
ODDS = {1: (80, 20, 0), 2: (60, 30, 10), 3: (45, 35, 20)}


def draw(rng, stage, pool):
    o = ODDS[stage]
    r = rng.random() * 100
    tier = 1 if r < o[0] else (2 if r < o[0] + o[1] else 3)
    cands = [k for k in pool if TIERS[k] == tier] or [k for k in pool if TIERS[k] == 1]
    return rng.choice(cands)


def player_turn(b, kinds, shop, rng):
    cells = empties(b)
    best = None
    for (x, y) in cells:
        v = eval_cell(b, x, y, MINE, RIVAL, 1.0, 0.8) + rng.random() * 20
        if best is None or v > best[0]:
            best = (v, x, y)
    _, x, y = best
    pri = ['mult', 'five', 'sibling', 'siege', 'four', 'three', 'double', 'bomb', 'basic']
    k = sorted(shop, key=pri.index)[0]
    return k, x, y


STAGES = [
    dict(board=lambda: make_board(5, 5), rival=1, strength='weak'),
    dict(board=lambda: make_board(7, 7, locks=[(1, 1), (5, 1), (1, 5), (5, 5)]), rival=1, strength='weak'),
    dict(board=cross7, rival=1, strength='normal'),
]


def play_stage(si, rng, relics, pool):
    st = STAGES[si]
    b = st['board']()
    kinds = {}
    turns = 0
    while empties(b):
        shop = [draw(rng, si + 1, pool) for _ in range(3)]
        k, x, y = player_turn(b, kinds, shop, rng)
        turns += 1
        reps = 2 if k == 'double' else 1
        for i in range(reps):
            if not empties(b): break
            if i > 0:
                _, x, y = player_turn(b, kinds, ['basic'], rng)
            b[y][x] = MINE
            kinds[(x, y)] = 'basic' if k == 'double' else k
            if k == 'bomb':
                adj = [(nx, ny) for nx, ny in neighbors(b, x, y) if inside(b, nx, ny) and b[ny][nx] == RIVAL]
                if adj:
                    nx, ny = rng.choice(adj)
                    b[ny][nx] = EMPTY
        for _ in range(st['rival']):
            m = rival_move(b, rng, st['strength'])
            if not m: break
            b[m[1]][m[0]] = RIVAL
    return round_score(b, kinds, relics), turns


if __name__ == '__main__':
    rng = random.Random(1)
    pool = ['basic', 'double', 'three', 'four', 'bomb', 'mult']
    for relics in [(), ('aesthete',)]:
        for si in range(3):
            res = [play_stage(si, rng, relics, pool) for _ in range(150)]
            totals = sorted(r[0][0] for r in res)
            mines = [r[0][1] for r in res]
            rivs = [r[0][2] for r in res]
            turns = [r[1] for r in res]
            q = lambda p: totals[int(p * (len(totals) - 1))]
            print(relics, 'stage', si + 1, 'turns', statistics.mean(turns),
                  'mine', round(statistics.mean(mines), 1), 'rival', round(statistics.mean(rivs), 1),
                  'total p25/50/75', q(.25), q(.5), q(.75))
