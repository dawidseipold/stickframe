from model import WORK
import json, sys, os
from render import Cam, raster, compose, save_gif, GRN, RED, FG, YEL
OUT = WORK + '/gif'
VIEW = {'push_front': 'side', 'push_back': 'side', 'push_front_hard': 'side', 'push_sword_side': 'front', 'push_free_side': 'front',
        'push_side_hard': 'front', 'blade_hit': 'side', 'body_hit': 'side', 'knockdown': 'side',
        'face_jab': 'side', 'face_hook': 'front', 'face_uppercut': 'side',
        'rest_red': 'side', 'rest_red_front': 'front', 'rest_red_push': 'side'}
PHASE = {'stand': 'standing', 'ragdoll': 'ragdoll: muscles go slack (8 % tone), the weak wrist lets the sword lie flat',
         'sit-up': 'getting up, muscles only: elbows, sit up, rock forward onto the feet',
         'rise': 'getting up: hands and feet push the hips up', 'getup': 'getting up: the planner tracks an example clip (muscles only) and turns him to face the opponent', 'stand2': 'standing balance again'}
def make(name):
    os.makedirs(OUT, exist_ok=True)
    src = name[:-len('_front')] if name.endswith('_front') else name  # same sim seen from the front
    D = json.load(open(f'{WORK}/sim_{src}.json')); fr = D['frames']; v = VIEW[name]
    key = 0 if v == 'side' else 1
    xs = [f['S'][n][key] for f in fr for n in ('head', 'hips', 'tip', 'ankle_l', 'ankle_r')]
    W = int(max(200, (max(xs) - min(xs)) * 28 + 70))
    cam = Cam(v, W=W, cx=(min(xs) + max(xs)) / 2)
    ims = raster(fr, cam, f'{name}_{v}')
    wr = [f['wrist'] for f in fr]
    plots = [(wr, 'wrist angle (deg): sword wobble', min(wr) - 5, max(wr) + 5, wr[0])] if name in ('blade_hit', 'body_hit', 'knockdown') else []
    if name.startswith('face_'):
        nk = [f['neck'][1 if name == 'face_hook' else 0] for f in fr]
        plots = [(nk, 'neck angle (deg): head reaction', min(nk) - 5, max(nk) + 5, nk[0])]
    res = []
    for i, (im, f) in enumerate(zip(ims, fr)):
        lines = []
        if f.get('margin') is not None and 'stance' in f:
            mg = f['margin'] * 100; st = ''.join(s.upper() if f['stance'][s] else '-' for s in 'lr')
            lines.append((f"capture point (red x) {'inside' if mg > 0 else 'OUTSIDE'} the support by {abs(mg):.0f} cm  ·  feet down: {st}  ·  steps: {sum(1 for s in D['steps'] if s['t'] <= f['t'])}", GRN if mg > 0 else RED))
        if 'phase' in f:
            lines.append((PHASE[f['phase']], FG))
        lines.append(((">>> HIT <<<   " if f.get('pushing') else '') + f"camera: {'game side view' if v == 'side' else 'front (his left = screen right)'}  ·  yellow = centre of mass" + ('  ·  blue = steps' if D['steps'] else ''), FG))
        res.append(compose(im, f, cam, D['title'], lines, plots=plots, i=i, steps=D['steps']))
    save_gif(res, f'{OUT}/{name}.gif', 17); save_gif(res, f'{OUT}/{name}_slow.gif', 50)
    return len(res), res[0].size
if __name__ == '__main__':
    for n in sys.argv[1:] or VIEW: print(n, make(n), flush=True)
