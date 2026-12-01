import sim, random, statistics
from sim2 import cross
orig = sim.player_turn
def casual(b, kinds, shop, rng):
    cells = sim.empties(b); best=None
    for (x,y) in cells:
        v = sim.eval_cell(b,x,y,sim.MINE,sim.RIVAL,1.0,0.35) + rng.random()*250
        if best is None or v>best[0]: best=(v,x,y)
    pri=['mult','five','sibling','siege','four','three','double','bomb','basic']
    k=sorted(shop,key=pri.index)[0]; return k,best[1],best[2]
cands = {
 'S1 5x5 (old)': (0, dict(board=lambda: sim.make_board(5,5), rival=1, strength='weak')),
 'S1 6x6': (0, dict(board=lambda: sim.make_board(6,6), rival=1, strength='weak')),
 'S2 7x7 lock4': (1, dict(board=lambda: sim.make_board(7,7,locks=[(1,1),(5,1),(1,5),(5,5)]), rival=1, strength='weak')),
 'S3 8x8 cross2': (2, dict(board=lambda: cross(8,2), rival=1, strength='normal')),
}
pool=['basic','double','three','four','bomb','mult']
for name,(si,st) in cands.items():
  for label,fn in [('good',orig),('casual',casual)]:
    sim.player_turn=fn; sim.STAGES[si]=st
    rng=random.Random(5)
    res=[sim.play_stage(si,rng,(),pool) for _ in range(150)]
    t=sorted(r[0][0] for r in res); q=lambda p:t[int(p*(len(t)-1))]
    print(name,label,'p10/25/50/75',q(.1),q(.25),q(.5),q(.75))
