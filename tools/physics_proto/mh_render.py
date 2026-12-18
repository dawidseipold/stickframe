# Pixel-look previews of prototype simulations on the character's MakeHuman body (tuning.json character.body).
#   python3 mh_render.py <sim name>[:front] [...]   (reads $SF_PHYS_WORK/sim_<name>.json, writes gif/<name>_mh.gif)
# Needs Godot 4.8 ($GODOT), xvfb-run and a Vulkan driver (lavapipe: VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json).
# Every frame is played on the skinned body in Godot (mh_render.gd) and drawn by SFPixelView, the game's renderer.
import json, os, sys, glob, shutil, subprocess
import numpy as np, mujoco
from PIL import Image, ImageDraw, ImageFont
from model import WORK, TUNING
from ctrl import Fighter

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
GODOT = os.environ.get('GODOT', '/tmp/Godot_v4.8-stable_linux.x86_64')
PPM = 39.1  # SFPixelLook.pixels_per_metre
SCALE = 4
BG = (38, 30, 44)
FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'


def body0():
    f = Fighter(); d = mujoco.MjData(f.m); mujoco.mj_kinematics(f.m, d)
    return {n: [float(v) for v in (*d.xpos[i], *d.xquat[i])] for n, i in f.body_ids().items()}


def render(name, every=1, height=100, view='side'):
    D = json.load(open(f'{WORK}/sim_{name}.json')); fr = D['frames'][::every]
    if 'B' not in fr[0]:
        raise SystemExit(f'sim_{name}.json has no body poses: run it again with character.body set in tuning.json')
    k = 0 if view == 'side' else 1
    xs = [p[k] * (1 if view == 'side' else -1) for f in fr for p in f['B'].values()]
    lo, hi = min(xs) - 0.5, max(xs) + 0.5
    W = int(max(100, (hi - lo) * PPM)) // 2 * 2
    out = f'{WORK}/mh_{name}'; shutil.rmtree(out, ignore_errors=True); os.makedirs(out)
    job = dict(view=view, character=TUNING['character']['body'], out=out, cell=[W, height], camera=[(lo + hi) / 2, height / PPM / 2 - 0.05],
               body0=body0(), frames=[{'B': f['B']} for f in fr])
    jp = f'{out}/job.json'; json.dump(job, open(jp, 'w'))
    env = dict(os.environ, VK_ICD_FILENAMES=os.environ.get('VK_ICD_FILENAMES', '/opt/lavapipe/lvp_icd.json'))
    subprocess.run(['xvfb-run', '-a', GODOT, '--path', REPO, '--rendering-driver', 'vulkan', '--script',
                    'res://tools/physics_proto/mh_render.gd', '--', jp], check=True, env=env,
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    files = sorted(glob.glob(f'{out}/f*.png'))
    font = ImageFont.truetype(FONT, 13); bar = 40
    ims = []
    for path, f in zip(files, fr):
        px = Image.open(path).convert('RGBA'); cell = Image.new('RGBA', px.size, BG + (255,)); cell.alpha_composite(px)
        big = cell.convert('RGB').resize((px.width * SCALE, px.height * SCALE), Image.NEAREST)
        im = Image.new('RGB', (big.width, big.height + bar), BG); im.paste(big, (0, bar))
        dr = ImageDraw.Draw(im)
        dr.text((8, 4), D.get('title', name), font=font, fill=(235, 230, 240))
        line = f"t = {f['t']:.2f} s" + ('   >>> HIT <<<' if f.get('pushing') else '') + (f"   {f['phase']}" if 'phase' in f else '')
        dr.text((8, 21), line, font=font, fill=(255, 210, 90) if f.get('pushing') else (170, 165, 180))
        ims.append(im)
    os.makedirs(f'{WORK}/gif', exist_ok=True)
    path = f'{WORK}/gif/{name}_mh{"" if view == "side" else "_" + view}.gif'
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=int(1000 / 60 * every), loop=0)
    return path, len(ims), ims[0].size


if __name__ == '__main__':
    # name or name:front
    for a in sys.argv[1:]:
        n, _, v = a.partition(':')
        print(a, render(n, view=v or 'side'), flush=True)
