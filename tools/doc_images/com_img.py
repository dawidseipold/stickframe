import sys,math; sys.path.insert(0,'/tmp/sfc')
from lib import *
L=32.5
def com(f,sword=True):
    p=f['p']; segs=[((0,0),.08),((1,2),.50),((1,3),.03),((1,5),.03),((3,4),.02),((5,6),.02),((2,7),.10),((2,9),.10),((7,8),.06),((9,10),.06)]
    sx=sy=sm=0
    for (a,b),w in segs:
        x=(p[a][0]+p[b][0])/2; y=(p[a][1]+p[b][1])/2; sx+=x*w; sy+=y*w; sm+=w
    if sword:
        a=math.radians(f['a']); w=.07; x=p[6][0]+.45*L*math.cos(a); y=p[6][1]+.45*L*math.sin(a); sx+=x*w; sy+=y*w; sm+=w
    return sx/sm,sy/sm
panels=[('idle',0,'Stance','CoM over the middle of the feet.'),
        ('attack1',4,'Wind-up, sword far back','Hips and chest shift forward over the front\nfoot to carry the heavy sword behind.'),
        ('attack1',7,'Lunge, sword far forward','The back leg stretches behind and the hips\ndrop to counterweight the sword. CoM at the\nfront edge (orange): fine while lunging\nforward, it would tip over as a held pose.')]
S=4; pad=24; cw=110; tops=30
cells=[]
for src,j,t,n in panels:
    m,ims=load(src,'c'); f=m[j]; im=ims[j]; W0,H0=im.size
    cx,cy=com(f); hx=f['p'][2][0]; x0=int(max(0,min(W0-cw,hx-cw/2)))
    bb=im.split()[3].getbbox(); top=max(0,bb[1]-12); crop=im.crop((x0,top,x0+cw,bb[3]+2))
    cells.append((crop,f,(cx-x0,cy-top),bb[3]-1-top,t,n,x0,top))
hmax=max(c[0].size[1] for c in cells)
Wt=len(cells)*(cw*S+40)+2*pad; C=Image.new('RGB',(Wt,hmax*S+300),BG); D=ImageDraw.Draw(C)
D.text((pad,14),"Centre of mass and counterbalance (Dawid's red, heavy slab sword)",font=font(28,True),fill=FG)
for i,(crop,f,(cx,cy),gy,t,n,x0,top) in enumerate(cells):
    X=pad+i*(cw*S+40); Y=70+(hmax-crop.size[1])*S
    C.paste(up(on_bg(crop),S),(X,Y))
    gyp=Y+(gy+1)*S; D.line([X,gyp,X+cw*S,gyp],fill=GRID,width=2)
    fx=[f['p'][8][0]-x0,f['p'][10][0]-x0]; fy=[f['p'][8][1],f['p'][10][1]]
    a,b=min(fx),max(fx); inside=a-3<=cx<=b+3
    D.rectangle([X+(a-3)*S,gyp+4,X+(b+3)*S,gyp+14],fill=(90,200,120) if inside else (255,170,60))
    px,py=X+cx*S,Y+(cy-0)*S
    D.line([px,py,px,gyp],fill=(255,255,255),width=2)
    D.ellipse([px-10,py-10,px+10,py+10],fill=(255,255,255),outline=(20,20,20),width=3)
    D.line([px-10,py,px+10,py],fill=(20,20,20),width=2); D.line([px,py-10,px,py+10],fill=(20,20,20),width=2)
    D.text((X,gyp+24),t,font=font(20,True),fill=FG)
    for k,l in enumerate(n.split('\n')): D.text((X,gyp+52+k*24),l,font=font(17),fill=FG)
yb=70+hmax*S+150
for k,l in enumerate(["White target = centre of mass of body + sword (segment masses as in PHYSICS.md, sword ~7 %). Line = its projection to the ground.",
                      "Green bar = support (between the feet). A held pose is balanced when the line falls inside it."]):
    D.text((pad,yb+k*26),l,font=font(17),fill=DIM)
C=C.crop((0,0,Wt,yb+2*26+20)); C.save('/tmp/sfc/out/centre_of_mass.png'); print(C.size)
