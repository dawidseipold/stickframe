# Project the 3D simulation to a camera and draw each frame with the v44 renderer (house style),
# plus a debug overlay. Needs the doc_images setup (/tmp/sf/sf.html and /tmp/sfc/lib.py, see tools/doc_images/README.md).
from model import WORK
import sys, json, math, subprocess, os
sys.path.insert(0, '/tmp/sfc')
from lib import Image, ImageDraw, BG, GRID, FG, DIM, font, up, on_bg

PX = 28.0
NAMES = ['head', 'neck', 'hips', 'elbow_l', 'hand_l', 'elbow_r', 'hand_r', 'knee_l', 'ankle_l', 'knee_r', 'ankle_r']
# camera: 'side' = game camera, looks along +y from his right side (sword side), screen right = +x (he faces right)
#         'front' = looks at his face from +x, screen right = his left (+y)
VIEWS = {'side': lambda p: (p[0], p[2], -p[1]), 'front': lambda p: (p[1], p[2], p[0])}
EFF_ORDER = ['shoulder', 'elbow', 'wrist', 'neck', 'trunk', 'hip', 'knee', 'ankle']
YEL = (255, 220, 80); GRN = (90, 200, 120); RED = (255, 110, 90); BLU = (110, 170, 255)


class Cam:
    def __init__(self, view, W=200, H=84, GY=78.0, cx=0.0, S=4):
        self.f = VIEWS[view]; self.view = view; self.W, self.H, self.GY, self.S = W, H, GY, S
        self.CX = W / 2 - cx * PX

    def scr(self, p):
        x, z, dep = self.f(p)
        return (self.CX + x * PX, self.GY - z * PX, dep)


def spec(frames, cam, name):
    out = []
    for i, f in enumerate(frames):
        P = {n: cam.scr(f['S'][n]) for n in NAMES + ['tip', 'hilt']}
        p = [[round(P[n][0], 2), round(P[n][1], 2)] for n in NAMES]
        hx, hy, _ = P['hilt']; tx, ty, td = P['tip']
        a = math.degrees(math.atan2(ty - hy, tx - hx)); L = math.hypot(tx - hx, ty - hy)
        ex = dict(W=cam.W, H=cam.H, size=max(0.12, L / 34), arm=P['hand_r'][2] < P['hand_l'][2],
                  leg=P['knee_r'][2] < P['knee_l'][2], behind24=td < P['neck'][2] - 0.02, air=True)
        out.append(dict(name=f'{name}_{i:04d}', base=['attack1', 0], p=p, a=a, extra=ex))
    return out


def raster(frames, cam, name, work=WORK + '/out'):
    os.makedirs(work, exist_ok=True)
    sp = spec(frames, cam, name)
    js = f'{work}/{name}.json'; json.dump(sp, open(js, 'w'))
    env = dict(os.environ, NODE_PATH=subprocess.check_output(['npm', 'root', '-g']).decode().strip())
    subprocess.run(['node', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pose.js'), js, f'{work}/{name}'], check=True, stdout=subprocess.DEVNULL, env=env)
    return [Image.open(f'{work}/{name}/{s["name"]}.png').convert('RGBA') for s in sp]


def effort_bars(D, f, x0, y0, width):
    D.text((x0, y0), 'muscle effort (torque / strength):', font=font(15, True), fill=DIM)
    cw = (width - 20) // 4
    for i, g in enumerate(EFF_ORDER):
        v = f['eff'].get(g, 0); x = x0 + (i % 4) * cw; y = y0 + 24 + (i // 4) * 52
        col = (int(80 + 175 * min(1, v)), int(200 - 140 * min(1, v)), int(90 - 40 * min(1, v)))
        D.text((x, y), f'{g} {int(v*100)}%', font=font(14, True), fill=FG)
        D.rectangle([x, y + 20, x + cw - 30, y + 34], outline=GRID); D.rectangle([x, y + 20, x + (cw - 30) * min(1, v), y + 34], fill=col)


def plot(D, series, i, box, label, lo, hi, col=YEL, ref=None):
    x0, y0, x1, y1 = box
    D.rectangle(box, outline=GRID)
    D.text((x0 + 6, y0 + 4), label, font=font(13, True), fill=DIM)
    n = len(series)
    def P(k, v): return (x0 + (x1 - x0) * k / max(1, n - 1), y1 - (y1 - y0) * (v - lo) / (hi - lo))
    if ref is not None:
        D.line([P(0, ref), P(n - 1, ref)], fill=GRID)
    pts = [P(k, v) for k, v in enumerate(series[:i + 1])]
    if len(pts) > 1:
        D.line(pts, fill=col, width=2)
    D.line([P(i, lo), P(i, hi)], fill=DIM)


def compose(img, f, cam, title, lines, plots=(), i=0, steps=()):
    S = cam.S; im = up(on_bg(img), S); Wd, Hd = im.size; panel = 22 * len(lines) + 160 + 62 * len(plots)
    C = Image.new('RGB', (Wd, Hd + panel), BG); C.paste(im, (0, 0)); D = ImageDraw.Draw(C)
    gy = cam.GY * S + 2; D.line([0, gy, Wd, gy], fill=GRID, width=2)
    # footprints of steps already taken
    for st in steps:
        if st['t'] <= f['t']:
            x0 = cam.scr(st['frm'])[0] * S; x1 = cam.scr(st['to'])[0] * S
            D.line([x0, gy + 6, x1, gy + 6], fill=BLU, width=2); D.ellipse([x1 - 4, gy + 2, x1 + 4, gy + 10], fill=BLU)
    if f.get('hull'):
        xs = [cam.scr((x, y, 0))[0] for x, y in f['hull']]
        D.rectangle([min(xs) * S, gy - 3, max(xs) * S, gy + 3], fill=GRN)
    cx, cy, _ = cam.scr(f['com'])
    D.line([cx * S, cy * S, cx * S, gy], fill=YEL, width=1)
    D.ellipse([cx * S - 6, cy * S - 6, cx * S + 6, cy * S + 6], outline=(20, 20, 20), fill=YEL)
    if f.get('xi'):
        xx = cam.scr((f['xi'][0], f['xi'][1], 0))[0] * S
        D.line([xx - 7, gy - 7, xx + 7, gy + 7], fill=RED, width=3); D.line([xx - 7, gy + 7, xx + 7, gy - 7], fill=RED, width=3)
    if f.get('assist') is not None and f['assist'] > 1:
        D.text((10, 34), f"helper force on the hips: {f['assist']:.0f} N", font=font(15, True), fill=RED)
    D.text((10, 8), f"t = {f['t']:.2f} s  ·  {title}", font=font(17, True), fill=FG)
    y = Hd + 8
    for ln, col in lines:
        D.text((10, y), ln, font=font(15), fill=col); y += 22
    effort_bars(D, f, 10, y + 4, Wd); y += 140
    for series, label, lo, hi, ref in plots:
        plot(D, series, i, (10, y, Wd - 10, y + 52), label, lo, hi, ref=ref); y += 60
    return C


def save_gif(ims, path, ms=17):
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=ms, loop=0, disposal=1)
