import json, copy, sys, numpy as np, mujoco
from ctrl import Fighter, Balance
from model import TUNING
from balance import stance, GUARD
def trial(mod, push=(0.25,0.08,(250,0,0)), T_=2.0, nostep=True, verbose=False):
    T=copy.deepcopy(TUNING)
    for k,v in mod.items():
        a,b=k.split('.'); T[a][b]=v
    if nostep: T['balance']['comfort_margin']=-9
    f=Fighter(T); stance(f); b=Balance(f,lambda t:dict(GUARD),height_drop=0.0)
    ch=f.m.body('chest').id; out=[]
    for tick in range(int(T_*60)):
        for k in range(f.sub):
            t=f.d.time; f.d.xfrc_applied[ch,:3]=push[2] if push[0]<=t<push[0]+push[1] else 0
            if k%5==0: info=b.control(t)
            mujoco.mj_step(f.m,f.d)
        out.append((round(f.d.time,2),np.round(f.com()[:2],3),round(info['margin'],3),round(f.d.site('head').xpos[2],2)))
    if verbose:
        for o in out[::10]: print(o)
    return out[-1], min(o[2] for o in out), len(b.steps)
if __name__=='__main__':
    for mod in [dict(), {'balance.force_gain':0.0}, {'balance.ankle_gain_lat':45.0}, {'balance.ankle_gain_lat':0.0,'balance.force_gain':0.0}, {'balance.ankle_gain':0.0,'balance.ankle_gain_lat':0.0,'balance.force_gain':0.0}]:
        for p in [(250,0,0),(-250,0,0),(0,250,0),(0,-250,0)]:
            print(mod, p, trial(mod,(0.25,0.08,p)))
