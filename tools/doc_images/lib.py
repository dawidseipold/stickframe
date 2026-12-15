import json
from PIL import Image,ImageDraw,ImageFont
BG=(36,37,43); FG=(225,225,230); DIM=(140,140,150); GRID=(70,72,80)
PH={'stance':(120,120,130),'anticipation':(90,160,255),'hold':(60,110,220),'extension':(255,190,60),'takeoff':(255,120,40),
    'rise':(120,220,140),'apex':(200,200,90),'fall':(120,200,220),'contact':(255,80,80),'absorb':(230,90,160),'recovery':(150,150,165),
    'strike':(255,80,60),'follow':(255,160,90),'push':(255,150,50),'flight':(120,220,140),'slide':(230,90,160),'impact':(255,255,255)}
def font(s,b=False): return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
def load(src,kind='c'):
    m=json.load(open(f'/tmp/sfc/clean/{src}/meta.json'))
    ims=[Image.open(f'/tmp/sfc/clean/{src}/{kind}{j:03d}.png').convert('RGBA') for j in range(len(m))]
    return m,ims
def on_bg(im,bg=BG):
    b=Image.new('RGBA',im.size,bg+(255,)); b.alpha_composite(im); return b.convert('RGB')
def up(im,s): return im.resize((im.size[0]*s,im.size[1]*s),Image.NEAREST)
def tint(im,alpha):
    r,g,b,a=im.split(); a=a.point(lambda v:int(v*alpha)); return Image.merge('RGBA',(r,g,b,a))
