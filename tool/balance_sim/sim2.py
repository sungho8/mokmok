import sim, random, statistics
def cross(n,c):
    holes=[(x,y) for x in range(n) for y in range(n) if (x<c or x>n-1-c) and (y<c or y>n-1-c)]
    return sim.make_board(n,n,holes)
cands = {
 '6x6 r1 weak': dict(board=lambda: sim.make_board(6,6), rival=1, strength='weak'),
 '7x7 r1 weak': dict(board=lambda: sim.make_board(7,7), rival=1, strength='weak'),
 '8x8 lock4 r1 weak': dict(board=lambda: sim.make_board(8,8,locks=[(2,2),(5,2),(2,5),(5,5)]), rival=1, strength='weak'),
 '8x8 lock4 r2 weak': dict(board=lambda: sim.make_board(8,8,locks=[(2,2),(5,2),(2,5),(5,5)]), rival=2, strength='weak'),
 '9x9 cross2 r2 normal': dict(board=lambda: cross(9,2), rival=2, strength='normal'),
 '9x9 cross2 r1 normal': dict(board=lambda: cross(9,2), rival=1, strength='normal'),
}
pool=['basic','double','three','four','bomb','mult']
import sys
if __name__!="__main__": cands={}
for name,st in cands.items():
  for si in (0,1,2):
    sim.STAGES[si]=st
  rng=random.Random(2)
  si = 0 if name.startswith(('6','7')) else (1 if name.startswith('8') else 2)
  res=[sim.play_stage(si,rng,(),pool) for _ in range(120)]
  t=sorted(r[0][0] for r in res); q=lambda p:t[int(p*(len(t)-1))]
  print(name,'turns',round(statistics.mean(r[1] for r in res),1),'p25/50/75',q(.25),q(.5),q(.75))
