import sys; sys.path.insert(0,'/tmp/sfc')
from lib import *
m,ims=load('jump')
S=3; CW=70  # crop width in source px
picks=[(0,'stance'),(7,'anticipation'),(11,'hold'),(14,'extension'),(17,'extension'),(19,'takeoff'),(23,'rise'),(28,'rise'),(35,'apex'),
       (42,'fall'),(48,'fall'),(51,'contact'),(53,'absorb'),(56,'absorb'),(63,'recovery'),(70,'stance')]
top=20; H=168-top
cell=CW*S; gap=6
W=len(picks)*(cell+gap)+40; Ht=H*S+300
C=Image.new('RGB',(W,Ht),BG); D=ImageDraw.Draw(C)
D.text((20,14),"Standing jump: Dawid's red (v44 clip `jump`), key frames in place, ground fixed",font=font(30,True),fill=FG)
y0=70
for i,(j,ph) in enumerate(picks):
    hipx=int(m[j]['p'][2][0]); x0=max(0,hipx-CW//2)
    crop=ims[j].crop((x0,top,x0+CW,168))
    X=20+i*(cell+gap)
    C.paste(up(on_bg(crop),S),(X,y0))
    D.rectangle([X,y0+H*S-4*S,X+cell,y0+H*S-4*S+2],fill=GRID)  # ground
    D.rectangle([X,y0+H*S+8,X+cell,y0+H*S+30],fill=PH[ph])
    D.text((X+6,y0+H*S+10),ph,font=font(17,True),fill=(20,20,20))
    D.text((X+6,y0+H*S+36),f"frame {j}",font=font(16),fill=DIM)
# timing bar: all frames, width by ms, coloured by phase
ranges=[(0,4,'stance'),(5,8,'anticipation'),(9,12,'hold'),(13,18,'extension'),(19,19,'takeoff'),(20,33,'rise'),(34,37,'apex'),(38,50,'fall'),(51,51,'contact'),(52,57,'absorb'),(58,70,'recovery')]
tot=sum(f['ms'] for f in m); bx=20; bw=W-40; by=y0+H*S+80
D.text((20,by),f"Timing of all {len(m)} frames (width = time on screen, total {tot} ms)",font=font(19,True),fill=FG)
by+=30; t=0
for a,b,ph in ranges:
    d=sum(m[k]['ms'] for k in range(a,b+1)); x1=bx+bw*t/tot; x2=bx+bw*(t+d)/tot
    D.rectangle([x1,by,x2-2,by+34],fill=PH[ph]); 
    if x2-x1>60: D.text((x1+4,by+8),f"{ph} {d}ms",font=font(14,True),fill=(20,20,20))
    t+=d
for k in range(len(m)+1):
    tt=sum(f['ms'] for f in m[:k]); x=bx+bw*tt/tot; D.line([x,by+36,x,by+44],fill=DIM)
notes=["Legs extend like a spring BEFORE the feet leave the ground (frames 13-18): the foot stays planted, the hips rise.",
       "Long hold in the crouch (tame) and a slow-down into the apex; the fall speeds up; contact absorbs over several frames."]
for i,n in enumerate(notes): D.text((20,by+56+i*26),n,font=font(18),fill=FG)
C.save('/tmp/sfc/out/jump_phases.png'); print(C.size)
