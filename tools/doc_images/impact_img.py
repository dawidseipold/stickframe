# Impact frame blocks on real frames of red (v44 attack1). Shapes are seeded, drawn at native
# pixel resolution (no anti-aliasing) and scaled up with nearest neighbour.
import sys,math,random,json; sys.path.insert(0,'/tmp/sfc')
from PIL import Image,ImageDraw,ImageFilter
from lib import BG,FG,DIM,font
L=32.5
BLK=(18,11,26); CRM=(255,252,226); RED=(255,52,29); DRED=(150,20,24)
m=json.load(open('/tmp/sfc/clean/attack1/meta.json'))
def tipof(f):
    a=math.radians(f['a']); return (f['p'][6][0]+L*math.cos(a),f['p'][6][1]+L*math.sin(a))
F=6; fm=m[F]; TIP=tipof(fm); HIP=fm['p'][2]
DIRA=math.atan2(TIP[1]-HIP[1],TIP[0]-HIP[0])
hit=Image.open('/tmp/sfc/clean/attack1/c%03d.png'%F).convert('RGBA')
W,H=hit.size
MASK=hit.split()[3].point(lambda v:255 if v>0 else 0)
EDGE=Image.composite(MASK,Image.new('L',(W,H),0),MASK.filter(ImageFilter.MinFilter(3)).point(lambda v:255-v))
def field(c): return Image.new('RGB',(W,H),c)
def sil(im,col,mask=MASK):
    im.paste(Image.new('RGB',(W,H),col),(0,0),mask); return im
def tri(d,p,ang,length,w0,col):
    x,y=p; ex,ey=x+math.cos(ang)*length,y+math.sin(ang)*length
    nx,ny=-math.sin(ang)*w0/2,math.cos(ang)*w0/2
    d.polygon([(x+nx,y+ny),(x-nx,y-ny),(ex,ey)],fill=col)
def spikes(d,rng,col,n=11,lo=18,hi=120,wlo=3,whi=9,center=TIP,spread=math.pi):
    base=rng.uniform(0,2*math.pi)
    for k in range(n):
        a=base+k*2*math.pi/n+rng.uniform(-0.25,0.25)
        tri(d,center,a,rng.uniform(lo,hi),rng.uniform(wlo,whi),col)
def conc(d,rng,col,n=26,r0=(14,34)):
    cx,cy=TIP
    for k in range(n):
        a=rng.uniform(0,2*math.pi); R=260
        ox,oy=cx+math.cos(a)*R,cy+math.sin(a)*R; r=rng.uniform(*r0)
        ix,iy=cx+math.cos(a)*r,cy+math.sin(a)*r
        w=rng.uniform(2,7); nx,ny=-math.sin(a)*w,math.cos(a)*w
        d.polygon([(ox+nx,oy+ny),(ox-nx,oy-ny),(ix,iy)],fill=col)
def cracks(d,rng,col,n=7):
    base=rng.uniform(0,2*math.pi)
    for k in range(n):
        x,y=TIP; a0=base+k*2*math.pi/n+rng.uniform(-0.3,0.3); a=a0
        pts=[(x,y)]; w=3
        for s in range(rng.randint(4,6)):
            a=a0+rng.uniform(-0.35,0.35); st=rng.uniform(10,22); x+=math.cos(a)*st; y+=math.sin(a)*st; pts.append((x,y))
            if rng.random()<0.35:
                b=a+rng.choice([-1,1])*rng.uniform(0.5,0.9); d.line([(x,y),(x+math.cos(b)*rng.uniform(8,16),y+math.sin(b)*rng.uniform(8,16))],fill=col,width=1)
        for i in range(len(pts)-1): d.line([pts[i],pts[i+1]],fill=col,width=max(1,3-i))
def wedge(d,rng,col,n=12):
    for k in range(n):
        a=DIRA+rng.uniform(-0.45,0.45); s=rng.uniform(0,10)
        p=(TIP[0]-math.cos(a)*s,TIP[1]-math.sin(a)*s)
        tri(d,p,a,rng.uniform(40,150),rng.uniform(2,6),col)
def shards(d,rng,col,n=9):
    for k in range(n):
        a=DIRA+rng.uniform(-0.8,0.8); r=rng.uniform(14,70)
        cx,cy=TIP[0]+math.cos(a)*r,TIP[1]+math.sin(a)*r; s=rng.uniform(2,5)
        b=rng.uniform(0,math.pi)
        d.polygon([(cx+math.cos(b+t)*s*(1.6 if t in (0,math.pi) else 1),cy+math.sin(b+t)*s*(1.6 if t in (0,math.pi) else 1)) for t in (0,math.pi/2,math.pi,3*math.pi/2)],fill=col)
def P(name,seed):
    rng=random.Random(seed)
    if name=='before': return Image.open('/tmp/sfc/clean/attack1/f005.png').convert('RGBA')
    if name=='after': return Image.open('/tmp/sfc/clean/attack1/f007.png').convert('RGBA')
    if name=='black': return field(BLK)
    if name=='white_conc':
        im=field(CRM); d=ImageDraw.Draw(im); conc(d,rng,BLK); return sil(im,BLK)
    if name=='black_spikes':
        im=field(BLK); d=ImageDraw.Draw(im); spikes(d,rng,CRM); spikes(d,rng,RED,n=7,lo=10,hi=60,wlo=2,whi=5); return sil(im,CRM)
    if name=='ink':
        im=field(CRM); d=ImageDraw.Draw(im); cracks(d,rng,BLK); return sil(im,BLK,EDGE)
    if name=='palette':
        im=field(RED); d=ImageDraw.Draw(im); spikes(d,rng,CRM,n=9,lo=30,hi=140,wlo=4,whi=10); spikes(d,rng,BLK,n=6,lo=12,hi=50,wlo=2,whi=5); return sil(im,BLK)
    if name=='cone':
        im=field(BLK); d=ImageDraw.Draw(im); wedge(d,rng,CRM); shards(d,rng,RED); return sil(im,DRED)
    if name=='disc':
        im=field(BLK); d=ImageDraw.Draw(im); x,y=TIP
        d.ellipse([x-24,y-24,x+24,y+24],fill=CRM); d.ellipse([x-20,y-20,x+20,y+20],fill=BLK); d.ellipse([x-16,y-16,x+16,y+16],fill=RED)
        return sil(im,CRM)

def frame_col(i):
    im=Image.open('/tmp/sfc/clean/attack1/f%03d.png'%i).convert('RGBA'); b=Image.new('RGBA',im.size,(36,37,43,255)); b.alpha_composite(im); return b.convert('RGB')
def P2(name,seed):
    rng=random.Random(seed)
    if name=='negative':
        src=Image.open('/tmp/sfc/clean/attack1/f006.png').convert('RGBA'); im=field(CRM); px=im.load(); sp=src.load()
        for yy in range(H):
            for xx in range(W):
                r,g,bb,al=sp[xx,yy]
                if al>0:
                    l=0.299*r+0.587*g+0.114*bb; px[xx,yy]=BLK if l>170 else (RED if l>60 else CRM)
        return im
    if name=='split':
        im=field(CRM); d=ImageDraw.Draw(im); a=DIRA+math.pi/2; x,y=TIP; R=400
        d.polygon([(x+math.cos(a)*R,y+math.sin(a)*R),(x-math.cos(a)*R,y-math.sin(a)*R),(x-math.cos(a)*R+math.cos(DIRA)*R,y-math.sin(a)*R+math.sin(DIRA)*R),(x+math.cos(a)*R+math.cos(DIRA)*R,y+math.sin(a)*R+math.sin(DIRA)*R)],fill=BLK)
        im2=im.copy(); sil(im2,BLK); inv=Image.composite(field(CRM),im2,Image.composite(MASK,Image.new('L',(W,H),0),Image.eval(im.convert('L'),lambda v:255 if v<100 else 0)))
        return inv
    if name=='rings':
        im=field(BLK); d=ImageDraw.Draw(im); x,y=TIP
        for k,r in enumerate([10,22,38,58,82]):
            w=max(2,6-k); d.ellipse([x-r,y-r,x+r,y+r],outline=CRM if k%2==0 else RED,width=w)
        return sil(im,CRM)
    if name=='lightning':
        im=field(BLK); d=ImageDraw.Draw(im)
        for k in range(5):
            x,y=TIP; a=rng.uniform(0,2*math.pi); pts=[(x,y)]
            for s in range(rng.randint(6,9)):
                a+=rng.uniform(-0.9,0.9); st=rng.uniform(8,16); x+=math.cos(a)*st; y+=math.sin(a)*st; pts.append((x,y))
            d.line(pts,fill=RED,width=5); d.line(pts,fill=CRM,width=2)
        return sil(im,RED)
    if name=='hatch':
        im=field(CRM); d=ImageDraw.Draw(im)
        for k in range(-H,W,5):
            d.line([(k,0),(k+H,H)],fill=BLK,width=1)
        x,y=TIP; d.ellipse([x-40,y-40,x+40,y+40],fill=CRM)
        spikes(d,rng,CRM,n=10,lo=40,hi=110,wlo=6,whi=12)
        return sil(im,BLK)
    if name=='tint':
        im=field(RED); d=ImageDraw.Draw(im)
        for k in range(18):
            y=rng.uniform(0,H); x=rng.uniform(-60,W); l=rng.uniform(40,140); t=rng.randint(2,5)
            d.line([(x,y),(x-l,y+math.tan(DIRA)*(-l))],fill=DRED,width=t)
        for k in range(6):
            y=rng.uniform(0,H); x=rng.uniform(0,W); d.line([(x,y),(x-rng.uniform(30,80),y)],fill=CRM,width=1)
        sil(im,BLK); return Image.composite(field(CRM),im,EDGE)
    if name=='ghosts':
        im=field(BLK)
        for k,(i,c) in enumerate([(3,DRED),(4,RED),(5,CRM)]):
            mk=Image.open('/tmp/sfc/clean/attack1/c%03d.png'%i).split()[3].point(lambda v:255 if v>0 else 0); sil(im,c,mk)
        return sil(im,CRM)
    return P(name,seed)
def up(im,S): 
    im=im.convert('RGBA'); b=Image.new('RGBA',im.size,BG+(255,)); b.alpha_composite(im); return b.convert('RGB').resize((im.width*S,im.height*S),Image.NEAREST)
S=3; CROP=(40,10,W,H-4)
def cell(name,seed): return up(P2(name,seed).crop(CROP),S)
blocks=[('black','1 · Black frame','one frame exactly on contact'),('white_conc','3/8 · White field','black silhouette, concentration lines'),
 ('black_spikes','4 · Black field','cream and red star spikes from the tip'),('ink','5 · Ink frame','outline only, cracks from the contact'),
 ('palette','6 · Palette swap','red field, cream spikes, black silhouette'),('cone','9 · Shock cone','streaks in the hit direction, shards'),
 ('disc','· Disc','red disc with a ring on the contact point'),
 ('negative','Negative','v44 hit frame with light and dark swapped'),('split','Split field','half black, half cream, cut across the hit'),
 ('rings','Shock rings','uneven rings from the contact point'),('lightning','Lightning cracks','thick red cracks with cream cores'),
 ('hatch','Hatching','manga hatching, cleared around the hit'),('tint','One-hue shot','red tint, streaks along the swing'),
 ('ghosts','After-images','earlier poses as flat colour layers'),]
cw,ch=(CROP[2]-CROP[0])*S,(CROP[3]-CROP[1])*S; gap=14; cols=4
seqs=[('before','frame 5'),('black','2 ticks'),('white_conc','2 ticks'),('black_spikes','2 ticks'),('palette','2 ticks'),('cone','3 ticks'),('after','frame 7')]
sc=0.56; sw,sh=int(cw*sc),int(ch*sc)
Wt=cols*(cw+gap)+40; rows=4
Ht=80+rows*(ch+70)+60+sh+120
C=Image.new('RGB',(Wt,Ht),BG); D=ImageDraw.Draw(C)
D.text((20,14),"Impact frame building blocks on red (proposal, from the One Piece study)",font=font(28,True),fill=FG)
D.text((20,50),"Real silhouette of red's v44 `attack1` hit frame (6); contact point = sword tip from the clip data. Shapes are seeded and drawn at pixel resolution.",font=font(16),fill=DIM)
for k,(n,t,s) in enumerate(blocks):
    x=20+(k%cols)*(cw+gap); y=90+(k//cols)*(ch+70)
    C.paste(cell(n,k+3),(x,y)); D.text((x,y+ch+6),t,font=font(18,True),fill=FG); D.text((x,y+ch+30),s,font=font(15),fill=DIM)
# legend cell
kk=len(blocks); x=20+(kk%cols)*(cw+gap); y=90+(kk//cols)*(ch+70)
D.text((x,y+10),"Numbers = blocks in IMPACT_FRAMES.md",font=font(16),fill=DIM)
D.text((x,y+36),"Colours: red's flat FX palette only",font=font(16),fill=DIM)
D.text((x,y+62),"(black, cream, red, dark red)",font=font(16),fill=DIM)
D.text((x,y+100),"Every hit gets a new seed:",font=font(16),fill=DIM)
D.text((x,y+124),"no two impacts look the same.",font=font(16),fill=DIM)
y0=90+rows*(ch+70)+10
D.text((20,y0),"Example heavy-hit sequence (on ones, each drawing 2-3 game ticks), then back to colour:",font=font(20,True),fill=FG)
for k,(n,lab) in enumerate(seqs):
    x=20+k*(sw+8); im=cell(n,40+k).resize((sw,sh),Image.NEAREST); C.paste(im,(x,y0+36)); D.text((x,y0+40+sh),lab,font=font(15),fill=DIM)
C.save('/tmp/sfc/out/impact/impact_blocks.png'); print(C.size)

# GIF: the whole attack1 in its v44 timing, with an impact sequence on the hit, twice with different seeds.
def gif(out,S=2):
    ms=[round(f['ms']) for f in m]; fr=[]; du=[]
    def add(im,d): fr.append(up(im.crop(CROP),S).convert('P',palette=Image.ADAPTIVE,colors=64)); du.append(d)
    for rep,seed in enumerate((101,202)):
        for i in range(6): add(frame_col(i),ms[i])
        seq=[('black',30),('white_conc',30),('black_spikes',30),('palette',30),('cone',50)] if rep==0 else [('black',30),('split',30),('rings',30),('lightning',30),('tint',50)]
        for k,(n,d) in enumerate(seq): add(P2(n,seed+k),d)
        for i in range(7,len(m)): add(frame_col(i),ms[i])
        add(frame_col(len(m)-1),600)
    fr[0].save(out,save_all=True,append_images=fr[1:],duration=du,loop=0,disposal=1)
    print('gif',len(fr),sum(du))
gif('/tmp/sfc/out/impact/impact_attack1.gif')
