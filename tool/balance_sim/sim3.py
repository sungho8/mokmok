import sim, random, statistics
from sim2 import cross
cands = {
 'S1 6x6': (0, dict(board=lambda: sim.make_board(6,6), rival=1, strength='weak')),
 'S2 7x7 lock4': (1, dict(board=lambda: sim.make_board(7,7,locks=[(1,1),(5,1),(1,5),(5,5)]), rival=1, strength='weak')),
 'S3 8x8 cross2': (2, dict(board=lambda: cross(8,2), rival=1, strength='normal')),
 'S3 9x9 cross3': (2, dict(board=lambda: cross(9,3), rival=1, strength='normal')),
}
pool=['basic','double','three','four','bomb','mult']
for relics in [(),('aesthete',)]:
 for name,(si,st) in cands.items():
  sim.STAGES[si]=st
  rng=random.Random(3)
  res=[sim.play_stage(si,rng,relics,pool) for _ in range(150)]
  t=sorted(r[0][0] for r in res); q=lambda p:t[int(p*(len(t)-1))]
  cells=sum(c==sim.EMPTY for row in st['board']() for c in row)
  print(relics,name,'cells',cells,'turns',round(statistics.mean(r[1] for r in res),1),'p25/50/75',q(.25),q(.5),q(.75))
