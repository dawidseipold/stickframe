import sys; sys.path.insert(0,'/tmp/sfc')
from lib import *
m,ims=load('runJump'); S=3
W0,H0=ims[0].size; top=30
keys=[(1,'run','stance'),(6,'compression','anticipation'),(10,'push','extension'),(12,'takeoff','takeoff'),(20,'apex','apex'),(27,'fall','fall'),(30,'contact','contact'),(33,'slide','absorb'),(40,'stand up','recovery'),(48,'stance','stance')]
ranges=[(0,2,'stance','run'),(3,7,'anticipation','compression'),(8,10,'extension','push'),(11,11,'takeoff',''),(12,18,'rise','rise'),(19,21,'apex','apex'),(22,29,'fall','fall'),(30,30,'contact',''),(31,34,'absorb','slide'),(35,48,'recovery','recovery')]
kj=[k[0] for k in keys]
layer=Image.new('RGBA',(W0,H0-top),(0,0,0,0))
for j in range(0,len(m),2):
    if j not in kj: layer.alpha_composite(tint(ims[j].crop((0,top,W0,H0)),0.18))
for j in kj: layer.alpha_composite(ims[j].crop((0,top,W0,H0)))
pad=30; Wt=1800; Ht=1250
C=Image.new('RGB',(Wt,Ht),BG); D=ImageDraw.Draw(C)
D.text((pad,16),"Jump from a run: Dawid's red (v44 clip `runJump`)",font=font(32,True),fill=FG)
D.text((pad,60),"Top: every 2nd frame in world space (faint) with the key frames solid. Bottom: the key frames one by one.",font=font(19),fill=DIM)
ox=(Wt-W0*S)//2; y0=100
C.paste(up(on_bg(layer),S),(ox,y0))
gy=y0+(H0-top)*S-1; D.line([ox,gy,ox+W0*S,gy],fill=GRID,width=2)
for n,(j,lab,c) in enumerate(keys,1):
    bb=ims[j].split()[3].getbbox(); x=ox+bb[2]*S+4; y=y0+(bb[1]-top)*S
    D.ellipse([x,y,x+26,y+26],fill=PH[c]); D.text((x+(7 if n<10 else 2),y+3),str(n),font=font(16,True),fill=(20,20,20))
# filmstrip
CW=110; cell=CW*2; fy=gy+30
for n,(j,lab,c) in enumerate(keys,1):
    bb=ims[j].split()[3].getbbox(); cx=(bb[0]+bb[2])//2; x0=max(0,min(W0-CW,cx-CW//2))
    crop=ims[j].crop((x0,top,x0+CW,H0)); X=pad+(n-1)*(cell-46)
    im=up(on_bg(crop),2); C.paste(im,(X,fy))
    D.rectangle([X,fy+im.size[1]+4,X+cell-56,fy+im.size[1]+28],fill=PH[c])
    D.text((X+6,fy+im.size[1]+6),f"{n} {lab}",font=font(16,True),fill=(20,20,20))
    D.text((X+6,fy+im.size[1]+32),f"frame {j}",font=font(14),fill=DIM)
by=fy+(H0-top)*2+70
tot=sum(f['ms'] for f in m); bx=pad; bw=Wt-2*pad; t=0
D.text((bx,by),f"Timing of all {len(m)} frames (width = time on screen, total {tot} ms)",font=font(19,True),fill=FG); by+=30
for a,b,c,ph in ranges:
    d=sum(m[k]['ms'] for k in range(a,b+1)); x1=bx+bw*t/tot; x2=bx+bw*(t+d)/tot
    D.rectangle([x1,by,x2-2,by+34],fill=PH[c])
    if ph and x2-x1>80: D.text((x1+4,by+8),f"{ph} {d}ms",font=font(14,True),fill=(20,20,20))
    t+=d
notes=["Starts IN the run, no stance in between. The last step is longer and lower (compression), then the legs straighten while the foot still pushes.",
       "Horizontal speed is kept through the whole flight; the sword trails behind. Landing keeps the momentum: a low slide with shrinking spacing, then he stands up.",
       "Spacing: in the top picture, wide gaps between faint figures = fast, close gaps = slow (rise slows into the apex, fall speeds up)."]
for i,n in enumerate(notes): D.text((pad,by+52+i*28),n,font=font(18),fill=FG)
C=C.crop((0,0,Wt,by+52+3*28+20)); C.save('/tmp/sfc/out/run_jump.png'); print(C.size)
