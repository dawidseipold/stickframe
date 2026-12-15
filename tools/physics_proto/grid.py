from tune import trial
import itertools,sys
base=[(F,d) for F in (500,800,1100) for d in ((1,0),(-1,0),(0,1),(0,-1))]
def score(mod):
    ok=0;res=[]
    for F,(dx,dy) in base:
        r=trial(mod,(0.25,0.08,(F*dx,F*dy,0)),T_=3.0,nostep=False)
        up=r[0][3]>1.4; ok+=up; res.append('%d%s'%(r[2],'+' if up else 'x'))
    return ok,res
grid=eval(sys.argv[1])
for vals in itertools.product(*grid.values()):
    mod=dict(zip(grid.keys(),vals)); print(mod,*score(mod),flush=True)
